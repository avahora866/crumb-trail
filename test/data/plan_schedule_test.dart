import 'package:crumb_trail/data/daos/plan_dao.dart';
import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/domain/meal_plan.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// Sunday 3 Jan 2027.
final s = dayOf(DateTime(2027, 1, 3));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late PlanDao dao;
  late int oats;
  late int chilli;
  late int eggs;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    dao = db.planDao;
    oats = await db.recipeDao.createMaster(name: 'Oats');
    chilli = await db.recipeDao.createMaster(name: 'Chilli');
    eggs = await db.recipeDao.createMaster(name: 'Eggs');
  });
  tearDown(() => db.close());

  PlanItem prep(int recipe) => PlanItem(
    recipeId: recipe,
    meal: Meal.breakfast,
    days: const [1, 3, 5],
    makeDay: 0,
    servings: 3,
  );
  PlanItem fresh(int recipe, List<int> days) =>
      PlanItem(recipeId: recipe, meal: Meal.dinner, days: days, servings: 1);

  Future<int> save(String name, List<PlanItem> items, {int weeks = 1}) =>
      dao.savePlan(MealPlan(name: name, weeks: weeks, items: items));

  /// Each make as "recipe day xservings: meal days", days counted from [s].
  Future<List<String>> lines() async => [
    for (final m in await dao.schedule())
      '${m.recipeName} ${m.row.day - s} x${m.row.servings}'
          '${m.row.done ? ' done' : ''}: '
          '${[for (final e in m.eats) e.day - s].join(',')}',
  ];

  Future<ScheduledMake> make(String name) async =>
      (await dao.schedule()).firstWhere((m) => m.recipeName == name);

  Future<List<String>> names(int today) async => [
    for (final r in await dao.runs(today)) r.name,
  ];

  group('applying', () {
    test('once copies the plan onto the dates', () async {
      final id = await save('Prep', [
        prep(oats),
        fresh(chilli, [1]),
      ]);
      await dao.apply(id, startDay: s, repeats: false, today: s);
      expect(await lines(), ['Oats 0 x3: 1,3,5', 'Chilli 1 x1: 1']);
      expect(await names(s), ['Prep']);
      expect(await names(s + 6), ['Prep']);
      expect(await names(s + 7), isEmpty);
    });

    test('part-way through a week starts from today', () async {
      final id = await save('Prep', [prep(oats)]);
      await dao.apply(id, startDay: s, repeats: false, today: s + 3);
      expect(await lines(), ['Oats 3 x2: 3,5']);
    });

    test('repeating keeps four weeks laid, however long it was', () async {
      final id = await save('Prep', [prep(oats)]);
      await dao.apply(id, startDay: s, repeats: true, today: s);
      expect(await lines(), hasLength(4));
      await dao.ensureLaid(s + 200);
      final all = await dao.schedule();
      expect(all.last.eats.last.day, greaterThanOrEqualTo(s + 200 + 24));
      final eaten = [for (final m in all) ...m.eats.map((e) => e.day)];
      expect(eaten.toSet(), hasLength(eaten.length));
      await dao.ensureLaid(s + 200);
      expect(await dao.schedule(), hasLength(all.length));
      expect(await names(s + 200), ['Prep']);
    });

    test('only from a Sunday, and not in the past', () async {
      final id = await save('Prep', [prep(oats)]);
      expect(
        () => dao.apply(id, startDay: s + 1, repeats: false, today: s),
        throwsStateError,
      );
      expect(
        () => dao.apply(id, startDay: s - 7, repeats: false, today: s),
        throwsStateError,
      );
    });
  });

  group('one plan at a time', () {
    test('a later plan ends the running one the day before', () async {
      final a = await save('A', [prep(oats)]);
      final b = await save('B', [prep(eggs)]);
      await dao.apply(a, startDay: s, repeats: true, today: s);
      final effect = await dao.applyEffect(s + 7, s);
      expect(effect.replaces, ['A']);
      expect(effect.losesMadeFood, isFalse);
      await dao.apply(b, startDay: s + 7, repeats: false, today: s);
      expect(await lines(), ['Oats 0 x3: 1,3,5', 'Eggs 7 x3: 8,10,12']);
      expect(await names(s), ['A', 'B']);
      await dao.ensureLaid(s + 1);
      expect(await lines(), hasLength(2));
      expect(await names(s + 7), ['B']);
    });

    test('a plan far ahead leaves the running one going until then', () async {
      final a = await save('A', [prep(oats)]);
      final b = await save('B', [prep(eggs)]);
      await dao.apply(a, startDay: s, repeats: true, today: s);
      await dao.apply(b, startDay: s + 42, repeats: false, today: s);
      await dao.ensureLaid(s + 30);
      expect(
        [
          for (final m in await dao.schedule())
            if (m.recipeName == 'Oats') m.row.day - s,
        ],
        [0, 7, 14, 21, 28, 35],
      );
    });

    test('nothing is replaced when the running plan is over by then', () async {
      final a = await save('A', [prep(oats)]);
      await dao.apply(a, startDay: s, repeats: false, today: s);
      expect((await dao.applyEffect(s + 7, s)).replaces, isEmpty);
    });

    test('applying again replaces the plan lined up', () async {
      final a = await save('A', [prep(oats)]);
      final b = await save('B', [prep(eggs)]);
      final c = await save('C', [prep(chilli)]);
      await dao.apply(a, startDay: s, repeats: true, today: s);
      await dao.apply(b, startDay: s + 7, repeats: false, today: s);
      expect((await dao.applyEffect(s + 14, s)).replaces, ['B']);
      await dao.apply(c, startDay: s + 14, repeats: false, today: s);
      expect(await names(s), ['A', 'C']);
      expect(await lines(), [
        'Oats 0 x3: 1,3,5',
        'Oats 7 x3: 8,10,12',
        'Chilli 14 x3: 15,17,19',
      ]);
    });

    test('switching today keeps the past and what was made', () async {
      final a = await save('A', [prep(oats)]);
      final b = await save('B', [
        fresh(chilli, [4]),
      ]);
      await dao.apply(a, startDay: s, repeats: false, today: s);
      await dao.setDone((await make('Oats')).row.id, true);
      final effect = await dao.applyEffect(s, s + 2);
      expect(effect.replaces, ['A']);
      expect(effect.losesMadeFood, isTrue);
      await dao.apply(b, startDay: s, repeats: false, today: s + 2);
      expect(await lines(), ['Oats 0 x3 done: 1', 'Chilli 4 x1: 4']);
      expect(await names(s + 2), ['B']);
    });
  });

  group('stopping', () {
    test('the plan lined up gives the running one its days back', () async {
      final a = await save('A', [prep(oats)]);
      final b = await save('B', [prep(eggs)]);
      await dao.apply(a, startDay: s, repeats: true, today: s);
      await dao.apply(b, startDay: s + 7, repeats: false, today: s);
      await dao.stop((await dao.runs(s)).last.id, s);
      expect(await names(s), ['A']);
      expect(await lines(), [
        'Oats 0 x3: 1,3,5',
        'Oats 7 x3: 8,10,12',
        'Oats 14 x3: 15,17,19',
        'Oats 21 x3: 22,24,26',
      ]);
    });

    test('the running plan loses today and later', () async {
      final a = await save('A', [
        prep(oats),
        fresh(chilli, [2, 4]),
      ]);
      await dao.apply(a, startDay: s, repeats: true, today: s);
      await dao.stop((await dao.runs(s)).single.id, s + 2);
      expect(await lines(), ['Oats 0 x1: 1']);
      expect(await names(s + 2), isEmpty);
      await dao.ensureLaid(s + 2);
      expect(await lines(), hasLength(1));
    });

    test('the running plan leaves the one lined up alone', () async {
      final a = await save('A', [prep(oats)]);
      final b = await save('B', [prep(eggs)]);
      await dao.apply(a, startDay: s, repeats: true, today: s);
      await dao.apply(b, startDay: s + 7, repeats: false, today: s);
      await dao.stop((await dao.runs(s)).first.id, s);
      expect(await names(s), ['B']);
      expect(await lines(), ['Eggs 7 x3: 8,10,12']);
    });
  });

  group('updating the days ahead', () {
    Future<int> running({int today = 0}) async {
      final id = await save('A', [prep(oats)]);
      await dao.apply(id, startDay: s, repeats: false, today: s + today);
      return id;
    }

    Future<void> swapToEggs(int id) => dao.savePlan(
      MealPlan(name: 'A', weeks: 1, items: [prep(eggs)]),
      id: id,
    );

    test('saving alone changes nothing on the schedule', () async {
      await swapToEggs(await running());
      expect(await lines(), ['Oats 0 x3: 1,3,5']);
    });

    test('a make not done yet today stays today', () async {
      final id = await running();
      await swapToEggs(id);
      await dao.updateAhead(id, s);
      expect(await lines(), ['Eggs 0 x3: 1,3,5']);
    });

    test('food already made is kept and not doubled', () async {
      final id = await running();
      await dao.setDone((await make('Oats')).row.id, true);
      await swapToEggs(id);
      await dao.updateAhead(id, s);
      expect(await lines(), ['Oats 0 x3 done: 1,3,5']);
    });

    test('past days stay as they were', () async {
      final id = await running();
      await swapToEggs(id);
      await dao.updateAhead(id, s + 2);
      expect(await lines(), ['Oats 0 x1: 1', 'Eggs 2 x2: 3,5']);
    });

    test('an unchanged make today stays one make', () async {
      final item = PlanItem(
        recipeId: oats,
        meal: Meal.dinner,
        days: const [0, 1, 2],
        makeDay: 0,
        servings: 3,
      );
      final id = await save('A', [item]);
      await dao.apply(id, startDay: s, repeats: false, today: s);
      await dao.updateAhead(id, s);
      expect(await lines(), ['Oats 0 x3: 0,1,2']);
    });

    test('a plan made longer or shorter follows', () async {
      final id = await running();
      final item = prep(oats).copyWith(everyWeek: true);
      await dao.savePlan(
        MealPlan(name: 'A', weeks: 2, items: [item]),
        id: id,
      );
      await dao.updateAhead(id, s);
      expect(await lines(), ['Oats 0 x3: 1,3,5', 'Oats 7 x3: 8,10,12']);
      await dao.savePlan(
        MealPlan(name: 'A', weeks: 1, items: [item]),
        id: id,
      );
      await dao.updateAhead(id, s);
      expect(await lines(), ['Oats 0 x3: 1,3,5']);
    });

    test('a plan lined up is updated from its first day', () async {
      final id = await save('A', [prep(oats)]);
      await dao.apply(id, startDay: s + 7, repeats: false, today: s);
      await swapToEggs(id);
      await dao.updateAhead(id, s);
      expect(await lines(), ['Eggs 7 x3: 8,10,12']);
    });
  });

  group('changing the length of a plan already applied', () {
    PlanItem weekly() => prep(oats).copyWith(everyWeek: true);
    Future<void> resize(int id, int weeks) => dao.savePlan(
      MealPlan(name: 'A', weeks: weeks, items: [weekly()]),
      id: id,
    );
    Future<int> running(int weeks) async {
      final id = await save('A', [weekly()], weeks: weeks);
      await dao.apply(id, startDay: s, repeats: false, today: s);
      return id;
    }

    test('a finished one does not come back', () async {
      final a = await running(1);
      final b = await save('B', [prep(eggs)]);
      await dao.apply(b, startDay: s + 7, repeats: false, today: s + 7);
      await resize(a, 2);
      expect(await names(s + 7), ['B']);
      await dao.updateAhead(a, s + 7);
      await dao.ensureLaid(s + 7);
      expect(await lines(), ['Oats 0 x3: 1,3,5', 'Eggs 7 x3: 8,10,12']);
    });

    test('longer adds nothing until the days ahead are updated', () async {
      final a = await running(1);
      await resize(a, 2);
      await dao.ensureLaid(s);
      expect(await lines(), ['Oats 0 x3: 1,3,5']);
      await dao.updateAhead(a, s);
      expect(await lines(), ['Oats 0 x3: 1,3,5', 'Oats 7 x3: 8,10,12']);
      expect(await names(s + 13), ['A']);
    });

    test('shorter still counts as running until its old end', () async {
      final a = await running(2);
      final b = await save('B', [prep(eggs)]);
      await resize(a, 1);
      expect(await names(s + 7), ['A']);
      expect((await dao.applyEffect(s + 7, s + 7)).replaces, ['A']);
      await dao.apply(b, startDay: s + 7, repeats: false, today: s + 7);
      expect(await lines(), ['Oats 0 x3: 1,3,5', 'Eggs 7 x3: 8,10,12']);
    });

    test('shorter than the days gone clears what is ahead', () async {
      final a = await running(2);
      await resize(a, 1);
      await dao.updateAhead(a, s + 8);
      expect(await lines(), ['Oats 0 x3: 1,3,5', 'Oats 7 x1: 8']);
      expect(await names(s + 8), ['A']);
      expect(await names(s + 9), isEmpty);
    });
  });

  test('updating keeps a second recipe for a meal already made', () async {
    final eggsToo = PlanItem(
      recipeId: eggs,
      meal: Meal.breakfast,
      days: const [1, 3, 5],
      servings: 1,
    );
    final id = await save('A', [prep(oats), eggsToo]);
    await dao.apply(id, startDay: s, repeats: false, today: s);
    await dao.setDone((await make('Oats')).row.id, true);
    final before = await lines();
    await dao.updateAhead(id, s);
    expect(await lines(), before);
    // Swapping the prepped recipe still doubles nothing.
    await dao.savePlan(
      MealPlan(name: 'A', weeks: 1, items: [prep(chilli), eggsToo]),
      id: id,
    );
    await dao.updateAhead(id, s);
    expect(await lines(), before);
  });

  test('renaming a plan renames it on the schedule', () async {
    final id = await save('A', [prep(oats)]);
    await dao.apply(id, startDay: s, repeats: false, today: s);
    await dao.savePlan(
      MealPlan(name: ' Bulk ', weeks: 1, items: [prep(oats)]),
      id: id,
    );
    expect(await names(s), ['Bulk']);
    expect((await dao.applyEffect(s, s)).replaces, ['Bulk']);
  });

  test('updating does not add back a made meal that was moved', () async {
    final id = await save('A', [prep(oats)]);
    await dao.apply(id, startDay: s, repeats: false, today: s);
    final m = await make('Oats');
    await dao.setDone(m.row.id, true);
    await dao.moveEat(m.eats[1].id, s + 4);
    await dao.updateAhead(id, s);
    expect(await lines(), ['Oats 0 x3 done: 1,4,5']);
  });

  test('made food keeps its meals when the plan gets shorter', () async {
    final batch = PlanItem(
      recipeId: oats,
      meal: Meal.breakfast,
      days: const [1, 9],
      makeDay: 0,
      servings: 2,
    );
    final id = await save('A', [batch], weeks: 2);
    await dao.apply(id, startDay: s, repeats: false, today: s);
    await dao.setDone((await make('Oats')).row.id, true);
    await dao.savePlan(
      trimToWeeks(MealPlan(name: 'A', weeks: 2, items: [batch]), 1),
      id: id,
    );
    await dao.updateAhead(id, s);
    expect(await lines(), ['Oats 0 x2 done: 1,9']);
    final run = (await dao.runs(s + 8)).single;
    expect(run.laidUntil, s + 9);
  });

  test('deleting a running plan keeps its schedule', () async {
    final id = await save('A', [prep(oats)]);
    await dao.apply(id, startDay: s, repeats: true, today: s);
    final before = await lines();
    await dao.deletePlan(id);
    await dao.ensureLaid(s + 14);
    expect(await lines(), before);
    expect(await names(s + 14), ['A']);
    expect(await names(s + 28), isEmpty);
    expect(
      await db.recipeDao.deleteBlocker(oats),
      'It is in a meal plan. Archive it instead.',
    );
  });

  group('one-off changes', () {
    late int id;
    setUp(() async {
      id = await save('A', [
        prep(oats),
        fresh(chilli, [2]),
      ]);
      await dao.apply(id, startDay: s, repeats: false, today: s);
    });

    /// The saved plan never changes.
    tearDown(() async {
      final p = (await dao.plan(id)).plan;
      expect([for (final i in p.items) i.recipeId], [oats, chilli]);
      expect([for (final i in p.items) i.servings], [3, 1]);
      expect([for (final i in p.items) i.makeDay], [0, null]);
      expect(
        [for (final i in p.items) i.days],
        [
          [1, 3, 5],
          [2],
        ],
      );
    });

    Future<int> eat(String name, int day) async =>
        (await make(name)).eats.firstWhere((e) => e.day == s + day).id;

    test('skipping takes a serving off, then the make', () async {
      await dao.skipEat(await eat('Oats', 3));
      await dao.skipEat(await eat('Chilli', 2));
      expect(await lines(), ['Oats 0 x2: 1,5']);
    });

    test('skipping food already made keeps its servings', () async {
      await dao.setDone((await make('Oats')).row.id, true);
      await dao.skipEat(await eat('Oats', 3));
      expect(await lines(), contains('Oats 0 x3 done: 1,5'));
    });

    test('ticking can be undone', () async {
      final m = (await make('Oats')).row.id;
      await dao.setDone(m, true);
      await dao.setDone(m, false);
      expect((await make('Oats')).row.done, isFalse);
    });

    test('servings can be changed, to at least one', () async {
      final m = (await make('Oats')).row.id;
      await dao.setServings(m, 6);
      expect((await make('Oats')).row.servings, 6);
      expect(() => dao.setServings(m, 0), throwsStateError);
    });

    test('swapping one meal gives it its own make that day', () async {
      await dao.swapEat(await eat('Oats', 3), eggs);
      expect(await lines(), [
        'Oats 0 x2: 1,5',
        'Chilli 2 x1: 2',
        'Eggs 3 x1: 3',
      ]);
      expect((await make('Eggs')).row.meal, 'breakfast');
    });

    test('unticking a make with no meals left removes it', () async {
      final m = (await make('Chilli')).row.id;
      await dao.setDone(m, true);
      await dao.skipEat(await eat('Chilli', 2));
      expect(await lines(), contains('Chilli 2 x1 done: '));
      await dao.setDone(m, false);
      expect(await lines(), ['Oats 0 x3: 1,3,5']);
    });

    test('swapping a fresh meal keeps its servings', () async {
      await dao.setServings((await make('Chilli')).row.id, 4);
      await dao.swapEat(await eat('Chilli', 2), eggs);
      expect(await lines(), ['Oats 0 x3: 1,3,5', 'Eggs 2 x4: 2']);
    });

    test('swapping a make changes all its meals', () async {
      await dao.swapMake((await make('Oats')).row.id, eggs);
      expect(await lines(), ['Eggs 0 x3: 1,3,5', 'Chilli 2 x1: 2']);
    });

    test('a make moves up to its first meal and no later', () async {
      final m = (await make('Oats')).row.id;
      await dao.moveMake(m, s + 1);
      expect((await make('Oats')).row.day, s + 1);
      expect(() => dao.moveMake(m, s + 2), throwsStateError);
    });

    test('a meal moves within the plan, not before its make', () async {
      await dao.moveEat(await eat('Oats', 1), s + 2);
      expect(await lines(), contains('Oats 0 x3: 2,3,5'));
      await dao.moveMake((await make('Oats')).row.id, s + 1);
      final e = await eat('Oats', 5);
      expect(() => dao.moveEat(e, s), throwsStateError);
      expect(() => dao.moveEat(e, s + 3), throwsStateError);
      expect(() => dao.moveEat(e, s + 7), throwsStateError);
      expect(() => dao.moveEat(e, s - 1), throwsStateError);
    });

    test('a fresh meal and its make move together', () async {
      await dao.moveEat(await eat('Chilli', 2), s + 1);
      expect(await lines(), contains('Chilli 1 x1: 1'));
      await dao.moveMake((await make('Chilli')).row.id, s + 4);
      expect(await lines(), contains('Chilli 4 x1: 4'));
    });
  });

  group('one-off meals', () {
    Future<void> add(
      int recipe,
      List<int> days, {
      int? makeDay,
      int servings = 1,
      int today = 0,
    }) => dao.addMeal(
      PlanItem(
        recipeId: recipe,
        meal: Meal.dinner,
        days: [for (final d in days) s + d],
        makeDay: makeDay == null ? null : s + makeDay,
        servings: servings,
      ),
      today: s + today,
    );

    test('can be added with no plan, fresh or ahead', () async {
      await add(chilli, [1, 2]);
      await add(eggs, [5, 3], makeDay: 2, servings: 2);
      expect(await lines(), [
        'Chilli 1 x1: 1',
        'Chilli 2 x1: 2',
        'Eggs 2 x2: 3,5',
      ]);
      expect(await names(s), isEmpty);
      expect(
        await db.recipeDao.deleteBlocker(chilli),
        'It is in a meal plan. Archive it instead.',
      );
    });

    test('need a day from today on, and a make in time', () async {
      expect(() => add(chilli, []), throwsStateError);
      expect(() => add(chilli, [1], today: 2), throwsStateError);
      expect(() => add(chilli, [3], makeDay: 1, today: 2), throwsStateError);
      expect(() => add(chilli, [1], makeDay: 2), throwsStateError);
      expect(() => add(chilli, [1], servings: 0), throwsStateError);
    });

    test('outlast updating, switching and stopping plans', () async {
      final a = await save('A', [prep(oats)]);
      final b = await save('B', [prep(oats)]);
      await dao.apply(a, startDay: s, repeats: true, today: s);
      await add(chilli, [3, 8]);
      await dao.updateAhead(a, s);
      await dao.apply(b, startDay: s, repeats: false, today: s);
      await dao.stop((await dao.runs(s)).single.id, s);
      expect(await lines(), ['Chilli 3 x1: 3', 'Chilli 8 x1: 8']);
      expect((await dao.plan(a)).plan.items, hasLength(1));
    });

    test('do not come back when the plan repeats', () async {
      final a = await save('A', [prep(oats)]);
      await dao.apply(a, startDay: s, repeats: true, today: s);
      await add(chilli, [3]);
      await dao.ensureLaid(s + 30);
      expect(
        (await dao.schedule()).where((m) => m.recipeName == 'Chilli'),
        hasLength(1),
      );
    });

    test('move, swap and skip like any other', () async {
      await add(chilli, [3]);
      var m = (await dao.schedule()).single;
      await dao.moveEat(m.eats.single.id, s + 40);
      expect(await lines(), ['Chilli 40 x1: 40']);
      await dao.swapEat(m.eats.single.id, eggs);
      m = (await dao.schedule()).single;
      expect((m.recipeName, m.row.runId), ('Eggs', null));
      await dao.skipEat(m.eats.single.id);
      expect(await lines(), isEmpty);
    });
  });
}
