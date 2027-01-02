import 'package:drift/drift.dart';

import 'daos/bake_dao.dart';
import 'daos/idea_dao.dart';
import 'daos/plan_dao.dart';
import 'daos/recipe_dao.dart';
import 'daos/tag_dao.dart';
import 'daos/version_dao.dart';
import 'tables.dart';

export 'tables.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Ingredients,
    Recipes,
    Branches,
    RecipeVersions,
    VersionLines,
    VersionSteps,
    Bakes,
    BakeChains,
    Ideas,
    IdeaTags,
    RecipeTagNames,
    RecipeTags,
    MealPlans,
    PlanItems,
    PlanItemDays,
    PlanRuns,
    ScheduleMakes,
    ScheduleEats,
  ],
  daos: [RecipeDao, VersionDao, BakeDao, IdeaDao, TagDao, PlanDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e, {int Function()? clock})
    : _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch);

  /// Bumped with every migration; also written to SQLite's user_version, which
  /// backup import checks before replacing the database.
  static const currentSchemaVersion = 11;

  final int Function() _clock;

  /// Milliseconds since epoch; injectable for tests.
  int now() => _clock();

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(recipes, recipes.description);
      }
      if (from < 3) {
        await m.addColumn(recipes, recipes.calories);
        await m.addColumn(recipes, recipes.protein);
      }
      if (from < 4) {
        await m.createTable(ideas);
        await m.createTable(ideaTags);
      }
      if (from < 5) {
        await m.addColumn(recipes, recipes.category);
        await m.createTable(recipeTagNames);
        await m.createTable(recipeTags);
      }
      // Below 4 the idea table was just created with the link column.
      if (from >= 4 && from < 6) {
        await m.addColumn(ideas, ideas.link);
      }
      if (from < 7) {
        await m.addColumn(recipes, recipes.favourite);
      }
      if (from < 8) {
        await m.addColumn(recipes, recipes.rejectedParentVersionId);
      }
      // 9 was used for both source links and meal plans, and 10 for a later
      // form of the plans, so look at what the database has.
      if (from < 11) {
        if (!(await _columns('recipe')).containsKey('source_link')) {
          await m.addColumn(recipes, recipes.sourceLink);
        }
        final makes = await _columns('schedule_make');
        if (makes.isEmpty) {
          await m.createTable(mealPlans);
          await m.createTable(planItems);
          await m.createTable(planItemDays);
          await m.createTable(planRuns);
          await m.createTable(scheduleMakes);
          await m.createTable(scheduleEats);
          await m.createIndex(idxScheduleMakeRun);
          await m.createIndex(idxScheduleEatMake);
        } else if (makes['run_id']!) {
          // One-off meals have no run.
          await m.alterTable(TableMigration(scheduleMakes));
        }
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// The columns of [table] and whether each is NOT NULL; empty when there is
  /// no such table.
  Future<Map<String, bool>> _columns(String table) async => {
    for (final r in await customSelect('PRAGMA table_info($table)').get())
      r.read<String>('name'): r.read<bool>('notnull'),
  };
}
