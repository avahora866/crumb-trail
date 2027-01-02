import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/domain/meal_plan.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late int oats;
  late int chilli;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    oats = await db.recipeDao.createMaster(name: 'Oats');
    chilli = await db.recipeDao.createMaster(name: 'Chilli');
  });
  tearDown(() => db.close());

  PlanItem breakfast({List<int> days = const [1, 3, 5], int? recipe}) =>
      PlanItem(
        recipeId: recipe ?? oats,
        meal: Meal.breakfast,
        days: days,
        makeDay: 0,
        servings: 3,
      );
  MealPlan plan(String name, List<PlanItem> items, {int weeks = 1}) =>
      MealPlan(name: name, weeks: weeks, items: items);

  test('a plan is saved and read back', () async {
    final id = await db.planDao.savePlan(
      plan(' Prep ', [
        breakfast(days: [5, 1, 3]),
        PlanItem(
          recipeId: chilli,
          meal: Meal.dinner,
          days: const [2],
          everyWeek: true,
          servings: 2,
        ),
      ], weeks: 2),
    );
    final p = (await db.planDao.plan(id)).plan;
    expect((p.name, p.weeks), ('Prep', 2));
    final [a, b] = p.items;
    expect(
      (a.recipeId, a.meal, a.makeDay, a.everyWeek, a.servings),
      (oats, Meal.breakfast, 0, false, 3),
    );
    expect(a.days, [1, 3, 5]);
    expect(
      (b.recipeId, b.meal, b.makeDay, b.everyWeek, b.servings),
      (chilli, Meal.dinner, null, true, 2),
    );
  });

  test('plans are listed A–Z', () async {
    await db.planDao.savePlan(plan('light', []));
    await db.planDao.savePlan(plan('Bulk', []));
    expect(
      [for (final p in await db.planDao.plans()) p.plan.name],
      ['Bulk', 'light'],
    );
  });

  test('saving over a plan replaces its meals', () async {
    final id = await db.planDao.savePlan(plan('A', [breakfast()]));
    await db.planDao.savePlan(
      plan('B', [breakfast(recipe: chilli), breakfast()], weeks: 3),
      id: id,
    );
    final saved = (await db.planDao.plans()).single;
    expect((saved.id, saved.plan.name, saved.plan.weeks), (id, 'B', 3));
    expect([for (final i in saved.plan.items) i.recipeId], [chilli, oats]);
  });

  test('a plan needs a name and valid meals', () async {
    expect(() => db.planDao.savePlan(plan('  ', [])), throwsStateError);
    expect(
      () => db.planDao.savePlan(plan('A', [breakfast(days: [])])),
      throwsStateError,
    );
    expect(
      () => db.planDao.savePlan(plan('A', [], weeks: 5)),
      throwsStateError,
    );
  });

  test('a duplicate is independent of the original', () async {
    final id = await db.planDao.savePlan(plan('Prep', [breakfast()]));
    final copy = await db.planDao.duplicatePlan(id);
    expect((await db.planDao.plan(copy)).plan.name, 'Prep copy');
    await db.planDao.savePlan(plan('Other', []), id: copy);
    expect((await db.planDao.plan(id)).plan.items.single.days, [1, 3, 5]);
  });

  test('a recipe in a plan can only be archived', () async {
    final id = await db.planDao.savePlan(plan('Prep', [breakfast()]));
    expect(
      await db.recipeDao.deleteBlocker(oats),
      'It is in a meal plan. Archive it instead.',
    );
    expect(await db.recipeDao.deleteBlocker(chilli), isNull);
    await db.planDao.deletePlan(id);
    expect(await db.planDao.plans(), isEmpty);
    expect(await db.recipeDao.deleteBlocker(oats), isNull);
    await db.recipeDao.deleteRecipe(oats);
  });
}
