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
  static const currentSchemaVersion = 10;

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
      if (from < 9) {
        await m.createTable(mealPlans);
        await m.createTable(planItems);
        await m.createTable(planItemDays);
        await m.createTable(planRuns);
        await m.createTable(scheduleMakes);
        await m.createTable(scheduleEats);
        await m.createIndex(idxScheduleMakeRun);
        await m.createIndex(idxScheduleEatMake);
      }
      // Below 9 the table was just created with a nullable run.
      if (from == 9) {
        await m.alterTable(TableMigration(scheduleMakes));
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
