import 'dart:math';

import 'package:drift/drift.dart';

import '../../domain/meal_plan.dart';
import '../database.dart';

part 'plan_dao.g.dart';

class SavedPlan {
  final int id;
  final MealPlan plan;

  const SavedPlan(this.id, this.plan);
}

/// A make on the schedule with the days its food is eaten, in order.
class ScheduledMake {
  final ScheduleMakeRow row;
  final String recipeName;
  final List<ScheduleEatRow> eats;

  const ScheduledMake(this.row, this.recipeName, this.eats);
}

/// What applying a plan would take away.
class ApplyEffect {
  /// Names of the plans cut short or dropped, current first.
  final List<String> replaces;

  /// Food already ticked as made has meals that would go.
  final bool losesMadeFood;

  const ApplyEffect(this.replaces, {required this.losesMadeFood});
}

typedef _MadeMeal = ({int day, String meal, int recipeId});

/// Days a repeating plan is kept laid out, today included.
const _daysAhead = 28;

/// Saved meal plans, and the schedule made by applying them. Applying copies
/// a plan onto dates, so changing the schedule never changes the plan.
@DriftAccessor(
  tables: [
    MealPlans,
    PlanItems,
    PlanItemDays,
    PlanRuns,
    ScheduleMakes,
    ScheduleEats,
    Recipes,
  ],
)
class PlanDao extends DatabaseAccessor<AppDatabase> with _$PlanDaoMixin {
  PlanDao(super.attachedDatabase);

  // ---------------------------------------------------------- saved plans

  /// Every saved plan, A–Z.
  Future<List<SavedPlan>> plans() async {
    final rows = await select(mealPlans).get();
    final out = [for (final r in rows) await _load(r)];
    return out..sort(
      (a, b) => a.plan.name.toLowerCase().compareTo(b.plan.name.toLowerCase()),
    );
  }

  Future<SavedPlan> plan(int id) async => _load(
    await (select(mealPlans)..where((p) => p.id.equals(id))).getSingle(),
  );

  Future<SavedPlan> _load(MealPlanRow row) async {
    final items =
        await (select(planItems)
              ..where((i) => i.planId.equals(row.id))
              ..orderBy([(i) => OrderingTerm.asc(i.id)]))
            .get();
    final days = <int, List<int>>{};
    final dayRows =
        await (select(planItemDays)
              ..where((d) => d.itemId.isIn([for (final i in items) i.id]))
              ..orderBy([(d) => OrderingTerm.asc(d.day)]))
            .get();
    for (final d in dayRows) {
      days.putIfAbsent(d.itemId, () => []).add(d.day);
    }
    return SavedPlan(
      row.id,
      MealPlan(
        name: row.name,
        weeks: row.weeks,
        items: [
          for (final i in items)
            PlanItem(
              recipeId: i.recipeId,
              meal: Meal.values.byName(i.meal),
              days: days[i.id] ?? const [],
              makeDay: i.makeDay,
              everyWeek: i.everyWeek,
              servings: i.servings,
            ),
        ],
      ),
    );
  }

  /// Saves a new plan, or replaces plan [id]. Applied days are not
  /// touched, but show the new name.
  Future<int> savePlan(MealPlan p, {int? id}) => transaction(() async {
    final name = p.name.trim();
    if (name.isEmpty) throw StateError('A meal plan needs a name');
    if (p.weeks < 1 || p.weeks > 4) {
      throw StateError('A meal plan is 1 to 4 weeks long');
    }
    for (final i in p.items) {
      final problem = planItemProblem(i, p.weeks);
      if (problem != null) throw StateError(problem);
    }
    final int planId;
    if (id == null) {
      planId = await into(mealPlans).insert(
        MealPlansCompanion.insert(
          name: name,
          weeks: p.weeks,
          createdAt: attachedDatabase.now(),
        ),
      );
    } else {
      planId = id;
      await (update(mealPlans)..where((m) => m.id.equals(id))).write(
        MealPlansCompanion(name: Value(name), weeks: Value(p.weeks)),
      );
      await (update(planRuns)..where((r) => r.planId.equals(id))).write(
        PlanRunsCompanion(name: Value(name)),
      );
      await _deleteItems(id);
    }
    for (final i in p.items) {
      final itemId = await into(planItems).insert(
        PlanItemsCompanion.insert(
          planId: planId,
          recipeId: i.recipeId,
          meal: i.meal.name,
          makeDay: Value(i.makeDay),
          everyWeek: Value(i.everyWeek),
          servings: i.servings,
        ),
      );
      for (final d in i.days.toSet()) {
        await into(
          planItemDays,
        ).insert(PlanItemDaysCompanion.insert(itemId: itemId, day: d));
      }
    }
    return planId;
  });

  Future<void> _deleteItems(int planId) async {
    final ids = await (select(
      planItems,
    )..where((i) => i.planId.equals(planId))).map((i) => i.id).get();
    await (delete(planItemDays)..where((d) => d.itemId.isIn(ids))).go();
    await (delete(planItems)..where((i) => i.id.isIn(ids))).go();
  }

  Future<int> duplicatePlan(int id) async {
    final p = (await plan(id)).plan;
    return savePlan(
      MealPlan(name: '${p.name} copy', weeks: p.weeks, items: p.items),
    );
  }

  /// Deletes a saved plan. Days it was already applied to stay.
  Future<void> deletePlan(int id) => transaction(() async {
    await (update(planRuns)..where((r) => r.planId.equals(id))).write(
      const PlanRunsCompanion(planId: Value(null)),
    );
    await _deleteItems(id);
    await (delete(mealPlans)..where((p) => p.id.equals(id))).go();
  });

  /// Whether a saved plan or the schedule (past days too) has this recipe.
  Future<bool> usesRecipe(int recipeId) async {
    final inPlan =
        await (select(planItems)
              ..where((i) => i.recipeId.equals(recipeId))
              ..limit(1))
            .get();
    final scheduled =
        await (select(scheduleMakes)
              ..where((m) => m.recipeId.equals(recipeId))
              ..limit(1))
            .get();
    return inPlan.isNotEmpty || scheduled.isNotEmpty;
  }

  // ------------------------------------------------------------- schedule

  /// Everything on the calendar, by day and then meal.
  Future<List<ScheduledMake>> schedule() async {
    final eats = <int, List<ScheduleEatRow>>{};
    final eatRows =
        await (select(scheduleEats)..orderBy([
              (e) => OrderingTerm.asc(e.day),
              (e) => OrderingTerm.asc(e.id),
            ]))
            .get();
    for (final e in eatRows) {
      eats.putIfAbsent(e.makeId, () => []).add(e);
    }
    final rows = await select(scheduleMakes).join([
      innerJoin(recipes, recipes.id.equalsExp(scheduleMakes.recipeId)),
    ]).get();
    int order(ScheduledMake a, ScheduledMake b) {
      if (a.row.day != b.row.day) return a.row.day.compareTo(b.row.day);
      final meal = Meal.values.byName(a.row.meal).index;
      final other = Meal.values.byName(b.row.meal).index;
      return meal != other
          ? meal.compareTo(other)
          : a.row.id.compareTo(b.row.id);
    }

    return [
      for (final r in rows)
        ScheduledMake(
          r.readTable(scheduleMakes),
          r.readTable(recipes).name,
          eats[r.readTable(scheduleMakes).id] ?? const [],
        ),
    ]..sort(order);
  }

  /// The plan running on [today], then the one lined up. Finished ones are
  /// left out.
  Future<List<PlanRunRow>> runs(int today) async {
    final rows = await (select(
      planRuns,
    )..orderBy([(r) => OrderingTerm.asc(r.startDay)])).get();
    return [
      for (final r in rows)
        if ((lastDay(r) ?? today) >= today) r,
    ];
  }

  /// The day [run] ends; null while it repeats.
  int? lastDay(PlanRunRow run) {
    // A repeating run whose saved plan is gone has only what was laid out.
    final natural = run.repeats
        ? (run.planId == null ? run.laidUntil : null)
        : run.plannedEnd;
    final cut = run.endDay;
    if (natural == null || cut == null) return natural ?? cut;
    return min(natural, cut);
  }

  /// The day [run] should be laid out to, seen from [today].
  int _layTo(PlanRunRow run, MealPlan p, int today) {
    final end = lastDay(run);
    if (!run.repeats) return end!;
    final wanted = max(today, run.startDay) + _daysAhead - 1;
    final cycles = (wanted - run.startDay) ~/ p.length + 1;
    final cycleEnd = run.startDay + cycles * p.length - 1;
    return end == null ? cycleEnd : min(end, cycleEnd);
  }

  /// What [apply] with the same days would replace. Writes nothing.
  Future<ApplyEffect> applyEffect(int startDay, int today) async {
    final from = max(startDay, today);
    final replaces = <String>[];
    var losesMade = false;
    for (final r in await runs(today)) {
      final end = lastDay(r);
      if (r.startDay <= today && end != null && end < from) continue;
      replaces.add(r.name);
      for (final (make, eats) in await _makesOf(r.id)) {
        if (make.done && eats.any((e) => e.day >= from)) losesMade = true;
      }
    }
    return ApplyEffect(replaces, losesMadeFood: losesMade);
  }

  /// Copies a saved plan onto the calendar from the week of [startDay], or
  /// from [today] when that week has begun. The running plan ends the day
  /// before, and a plan already lined up is dropped.
  Future<void> apply(
    int planId, {
    required int startDay,
    required bool repeats,
    required int today,
  }) => transaction(() async {
    if (weekStart(startDay) != startDay || startDay < weekStart(today)) {
      throw StateError('A plan starts on the Sunday of this week or later');
    }
    final p = (await plan(planId)).plan;
    final from = max(startDay, today);
    for (final r in await runs(today)) {
      if (r.startDay > today) {
        await _deleteRun(r.id);
      } else {
        await _endRun(r, from - 1);
      }
    }
    await into(planRuns).insert(
      PlanRunsCompanion.insert(
        planId: Value(planId),
        name: p.name,
        startDay: startDay,
        repeats: repeats,
        plannedEnd: Value(repeats ? null : startDay + p.length - 1),
        laidUntil: from - 1,
      ),
    );
    await ensureLaid(today);
  });

  /// Ends the running plan before [today], or drops one lined up and gives
  /// its days back to the running plan.
  Future<void> stop(int runId, int today) => transaction(() async {
    final run = await _run(runId);
    if (run.startDay <= today) {
      await _endRun(run, today - 1);
      return;
    }
    await _deleteRun(runId);
    for (final r in await runs(today)) {
      await (update(planRuns)..where((x) => x.id.equals(r.id))).write(
        const PlanRunsCompanion(endDay: Value(null)),
      );
    }
    await ensureLaid(today);
  });

  /// Lays out any days a plan still owes, so a repeating plan always shows
  /// the next four weeks.
  Future<void> ensureLaid(int today) => transaction(() async {
    for (final r in await runs(today)) {
      final planId = r.planId;
      if (planId == null) continue;
      final p = (await plan(planId)).plan;
      final last = _layTo(r, p, today);
      if (r.laidUntil >= last) continue;
      final laid = layOut(
        p,
        start: r.startDay,
        repeats: r.repeats,
        from: r.laidUntil + 1,
        last: last,
      );
      for (final m in laid) {
        await _insertMake(r.id, m);
      }
      await _setLaidUntil(r.id, last);
    }
  });

  /// Rebuilds the days after [today] from the saved plan, dropping one-off
  /// changes there. Food already made keeps its meals.
  Future<void> updateAhead(int planId, int today) => transaction(() async {
    final p = (await plan(planId)).plan;
    for (var r in await runs(today)) {
      if (r.planId != planId) continue;
      final from = max(today + 1, r.startDay);
      final made = await _madeMeals(r.id, from);
      if (!r.repeats) {
        // Follow the plan's new length, but today and the meals of food
        // already made stay part of the run.
        final end = [
          r.startDay + p.length - 1,
          today,
          for (final m in made) m.day,
        ].reduce(max);
        await (update(planRuns)..where((x) => x.id.equals(r.id))).write(
          PlanRunsCompanion(plannedEnd: Value(end)),
        );
        r = await _run(r.id);
      }
      await _cut(r.id, from, keepMade: true);
      final last = _layTo(r, p, today);
      final laid = layOut(
        p,
        start: r.startDay,
        repeats: r.repeats,
        from: from,
        last: last,
        earliestMake: max(today, r.startDay),
      );
      final covered = _coveredByMade(laid, made);
      for (final m in laid) {
        final open = [
          for (final d in m.eatDays)
            if (!covered.contains((m, d))) d,
        ];
        if (open.isEmpty) continue;
        await _insertMake(
          r.id,
          LaidMake(
            recipeId: m.recipeId,
            meal: m.meal,
            day: m.day,
            servings: max(1, m.servings - (m.eatDays.length - open.length)),
            eatDays: open,
          ),
          join: true,
        );
      }
      await _setLaidUntil(r.id, max(from - 1, last));
    }
  });

  /// The meals from day [from] on whose food is made.
  Future<List<_MadeMeal>> _madeMeals(int runId, int from) async => [
    for (final (make, eats) in await _makesOf(runId))
      if (make.done)
        for (final e in eats)
          if (e.day >= from)
            (day: e.day, meal: make.meal, recipeId: make.recipeId),
  ];

  /// The planned meals that food already made takes the place of. Each made
  /// meal covers one: the same recipe that day, else that recipe in the same
  /// week (the meal was moved), else whatever is planned for that day and
  /// meal (the plan has another recipe now).
  static Set<(LaidMake, int)> _coveredByMade(
    List<LaidMake> laid,
    List<_MadeMeal> made,
  ) {
    final covered = <(LaidMake, int)>{};
    final left = [...made];
    void match(bool Function(_MadeMeal made, LaidMake m, int day) fits) {
      for (final m in laid) {
        for (final d in m.eatDays) {
          if (covered.contains((m, d))) continue;
          final i = left.indexWhere(
            (x) => x.meal == m.meal.name && fits(x, m, d),
          );
          if (i < 0) continue;
          left.removeAt(i);
          covered.add((m, d));
        }
      }
    }

    match((x, m, d) => x.recipeId == m.recipeId && x.day == d);
    match(
      (x, m, d) => x.recipeId == m.recipeId && weekStart(x.day) == weekStart(d),
    );
    match((x, m, d) => x.day == d);
    return covered;
  }

  Future<PlanRunRow> _run(int id) =>
      (select(planRuns)..where((r) => r.id.equals(id))).getSingle();

  Future<List<(ScheduleMakeRow, List<ScheduleEatRow>)>> _makesOf(
    int runId,
  ) async {
    final makes = await (select(
      scheduleMakes,
    )..where((m) => m.runId.equals(runId))).get();
    return [for (final m in makes) (m, await _eatsOf(m.id))];
  }

  Future<List<ScheduleEatRow>> _eatsOf(int makeId) =>
      (select(scheduleEats)
            ..where((e) => e.makeId.equals(makeId))
            ..orderBy([(e) => OrderingTerm.asc(e.day)]))
          .get();

  /// With [join], adds to an unticked make of the same recipe, meal and day
  /// instead of making a second one.
  Future<void> _insertMake(int? runId, LaidMake m, {bool join = false}) async {
    ScheduleMakeRow? same;
    if (join) {
      final found =
          await (select(scheduleMakes)
                ..where(
                  (x) =>
                      x.runId.equalsNullable(runId) &
                      x.recipeId.equals(m.recipeId) &
                      x.meal.equals(m.meal.name) &
                      x.day.equals(m.day) &
                      x.done.equals(false),
                )
                ..limit(1))
              .get();
      same = found.firstOrNull;
    }
    final int makeId;
    if (same == null) {
      makeId = await into(scheduleMakes).insert(
        ScheduleMakesCompanion.insert(
          runId: Value(runId),
          recipeId: m.recipeId,
          meal: m.meal.name,
          day: m.day,
          servings: m.servings,
        ),
      );
    } else {
      makeId = same.id;
      await _writeMake(
        makeId,
        ScheduleMakesCompanion(servings: Value(same.servings + m.servings)),
      );
    }
    for (final d in m.eatDays) {
      await into(
        scheduleEats,
      ).insert(ScheduleEatsCompanion.insert(makeId: makeId, day: d));
    }
  }

  Future<void> _setLaidUntil(int runId, int day) =>
      (update(planRuns)..where((r) => r.id.equals(runId))).write(
        PlanRunsCompanion(laidUntil: Value(day)),
      );

  Future<void> _endRun(PlanRunRow run, int lastDay) async {
    await _cut(run.id, lastDay + 1);
    await (update(planRuns)..where((r) => r.id.equals(run.id))).write(
      PlanRunsCompanion(
        endDay: Value(lastDay),
        laidUntil: Value(min(run.laidUntil, lastDay)),
      ),
    );
  }

  /// Removes a run's meals from day [from] on, except those of ticked makes
  /// when [keepMade].
  Future<void> _cut(int runId, int from, {bool keepMade = false}) async {
    for (final (make, eats) in await _makesOf(runId)) {
      if (keepMade && make.done) continue;
      for (final e in eats) {
        if (e.day >= from) await _removeEat(e);
      }
    }
  }

  Future<void> _deleteRun(int id) async {
    final makes = await (select(
      scheduleMakes,
    )..where((m) => m.runId.equals(id))).map((m) => m.id).get();
    await (delete(scheduleEats)..where((e) => e.makeId.isIn(makes))).go();
    await (delete(scheduleMakes)..where((m) => m.runId.equals(id))).go();
    await (delete(planRuns)..where((r) => r.id.equals(id))).go();
  }

  // ------------------------------------------------------ one-off changes

  /// Adds a recipe to the calendar without a plan. [item]'s days are real
  /// dates. No plan change touches it afterwards.
  Future<void> addMeal(PlanItem item, {required int today}) =>
      transaction(() async {
        final problem = mealProblem(item);
        if (problem != null) throw StateError(problem);
        if ([...item.days, ?item.makeDay].any((d) => d < today)) {
          throw StateError('Pick today or a later day');
        }
        final days = item.days.toSet().toList()..sort();
        final make = item.makeDay;
        final batches = make == null
            ? [
                for (final d in days) (d, [d]),
              ]
            : [(make, days)];
        for (final (day, eatDays) in batches) {
          await _insertMake(
            null,
            LaidMake(
              recipeId: item.recipeId,
              meal: item.meal,
              day: day,
              servings: item.servings,
              eatDays: eatDays,
            ),
          );
        }
      });

  Future<ScheduleMakeRow> _make(int id) =>
      (select(scheduleMakes)..where((m) => m.id.equals(id))).getSingle();

  Future<ScheduleEatRow> _eat(int id) =>
      (select(scheduleEats)..where((e) => e.id.equals(id))).getSingle();

  Future<void> _writeMake(int id, ScheduleMakesCompanion change) =>
      (update(scheduleMakes)..where((m) => m.id.equals(id))).write(change);

  Future<void> _writeEatDay(int id, int day) =>
      (update(scheduleEats)..where((e) => e.id.equals(id))).write(
        ScheduleEatsCompanion(day: Value(day)),
      );

  /// Removes one meal. An unticked make gives up a serving, and goes when it
  /// has no meals left; a ticked one stays as it was made.
  Future<void> _removeEat(ScheduleEatRow e) async {
    await (delete(scheduleEats)..where((x) => x.id.equals(e.id))).go();
    final make = await _make(e.makeId);
    if (make.done) return;
    if ((await _eatsOf(make.id)).isEmpty) {
      await (delete(scheduleMakes)..where((m) => m.id.equals(make.id))).go();
    } else {
      await _writeMake(
        make.id,
        ScheduleMakesCompanion(servings: Value(max(1, make.servings - 1))),
      );
    }
  }

  /// Ticks or unticks a make. Unticking one with no meals left removes it.
  Future<void> setDone(int makeId, bool done) => transaction(() async {
    if (!done && (await _eatsOf(makeId)).isEmpty) {
      await (delete(scheduleMakes)..where((m) => m.id.equals(makeId))).go();
    } else {
      await _writeMake(makeId, ScheduleMakesCompanion(done: Value(done)));
    }
  });

  Future<void> setServings(int makeId, int servings) async {
    if (servings < 1) throw StateError('Servings must be at least 1');
    await _writeMake(makeId, ScheduleMakesCompanion(servings: Value(servings)));
  }

  /// Another recipe for a make and every meal from it.
  Future<void> swapMake(int makeId, int recipeId) =>
      _writeMake(makeId, ScheduleMakesCompanion(recipeId: Value(recipeId)));

  Future<void> skipEat(int eatId) =>
      transaction(() async => _removeEat(await _eat(eatId)));

  /// Another recipe for one meal, made fresh that day. A meal that was fresh
  /// already keeps its servings.
  Future<void> swapEat(int eatId, int recipeId) => transaction(() async {
    final e = await _eat(eatId);
    final make = await _make(e.makeId);
    final wasFresh = make.day == e.day && (await _eatsOf(make.id)).length == 1;
    await _removeEat(e);
    await _insertMake(
      make.runId,
      LaidMake(
        recipeId: recipeId,
        meal: Meal.values.byName(make.meal),
        day: e.day,
        servings: wasFresh ? make.servings : 1,
        eatDays: [e.day],
      ),
    );
  });

  /// Moves a make. One cooked fresh for a single meal takes it along.
  Future<void> moveMake(int makeId, int day) => transaction(() async {
    final make = await _make(makeId);
    await _checkInRun(make.runId, day);
    final eats = await _eatsOf(makeId);
    if (_isFresh(make, eats)) {
      await _writeEatDay(eats.single.id, day);
    } else if (eats.isNotEmpty && day > eats.first.day) {
      throw StateError(makeTooLate);
    }
    await _writeMake(makeId, ScheduleMakesCompanion(day: Value(day)));
  });

  /// Moves a meal. One cooked fresh takes its make along.
  Future<void> moveEat(int eatId, int day) => transaction(() async {
    final e = await _eat(eatId);
    final make = await _make(e.makeId);
    await _checkInRun(make.runId, day);
    final eats = await _eatsOf(make.id);
    if (_isFresh(make, eats)) {
      await _writeMake(make.id, ScheduleMakesCompanion(day: Value(day)));
    } else if (day < make.day) {
      throw StateError(makeTooLate);
    } else if (eats.any((o) => o.id != eatId && o.day == day)) {
      throw StateError('It is already on that day');
    }
    await _writeEatDay(eatId, day);
  });

  static bool _isFresh(ScheduleMakeRow make, List<ScheduleEatRow> eats) =>
      !make.done && eats.length == 1 && eats.single.day == make.day;

  /// A one-off ([runId] null) can go on any day.
  Future<void> _checkInRun(int? runId, int day) async {
    if (runId == null) return;
    final run = await _run(runId);
    if (day < run.startDay || day > run.laidUntil) {
      throw StateError('That day is outside this plan');
    }
  }
}
