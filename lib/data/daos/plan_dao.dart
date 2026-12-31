import 'package:drift/drift.dart';

import '../../domain/meal_plan.dart';
import '../database.dart';

part 'plan_dao.g.dart';

class SavedPlan {
  final int id;
  final MealPlan plan;

  const SavedPlan(this.id, this.plan);
}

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

  /// Saves a new plan, or replaces plan [id]. Applied days are not touched.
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
}
