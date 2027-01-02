import 'package:drift/drift.dart';

/// Shared ingredient catalogue so overrides target an ingredient by id, not
/// by name.
@DataClassName('IngredientRow')
class Ingredients extends Table {
  @override
  String get tableName => 'ingredient';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();

  /// 'g' | 'ml' | 'pcs'
  TextColumn get defaultUnit =>
      text().named('default_unit').withDefault(const Constant('g'))();
}

/// Node in the inheritance tree.
@DataClassName('RecipeRow')
@TableIndex(name: 'idx_recipe_parent', columns: {#parentRecipeId})
class Recipes extends Table {
  @override
  String get tableName => 'recipe';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();

  /// NULL = master.
  IntColumn get parentRecipeId =>
      integer().named('parent_recipe_id').nullable().references(Recipes, #id)();
  IntColumn get mainBranchId =>
      integer().named('main_branch_id').nullable().references(Branches, #id)();
  IntColumn get createdAt => integer().named('created_at')();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  /// One-line summary shown under the name. Added in schema 2.
  TextColumn get description => text().nullable()();

  /// Calories (kcal) in one serving. Added in schema 3.
  IntColumn get calories => integer().nullable()();

  /// Protein in grams in one serving. Added in schema 3.
  RealColumn get protein => real().nullable()();

  /// [RecipeCategory] name; set on masters only. Added in schema 5.
  TextColumn get category => text().nullable()();

  /// Starred on the home screen (masters and variations). Added in schema 7.
  BoolColumn get favourite => boolean().withDefault(const Constant(false))();

  /// The parent's main version whose update the user rejected: while the
  /// parent's main head is this version, the recipe is not Behind. Plain
  /// integer (no foreign key) so it can be dropped in migration tests. Added
  /// in schema 8.
  IntColumn get rejectedParentVersionId =>
      integer().named('rejected_parent_version_id').nullable()();

  /// Web address the idea came from, e.g. an Instagram post; set on masters
  /// only. Added in schema 9 (see the note on 9 to 11 in `database.dart`).
  TextColumn get sourceLink => text().named('source_link').nullable()();
}

/// Named line of versions within one recipe.
@DataClassName('BranchRow')
class Branches extends Table {
  @override
  String get tableName => 'branch';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get recipeId =>
      integer().named('recipe_id').references(Recipes, #id)();
  TextColumn get name => text()();
  IntColumn get headVersionId => integer()
      .named('head_version_id')
      .nullable()
      .references(RecipeVersions, #id)();

  /// 'active' | 'promoted' | 'abandoned'
  TextColumn get status => text().withDefault(const Constant('active'))();
  IntColumn get createdAt => integer().named('created_at')();

  @override
  List<Set<Column>> get uniqueKeys => [
    {recipeId, name},
  ];
}

/// Immutable snapshot of one recipe's own lines and steps.
@DataClassName('VersionRow')
@TableIndex(name: 'idx_version_recipe_branch', columns: {#recipeId, #branchId})
class RecipeVersions extends Table {
  @override
  String get tableName => 'recipe_version';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get recipeId =>
      integer().named('recipe_id').references(Recipes, #id)();
  IntColumn get branchId =>
      integer().named('branch_id').references(Branches, #id)();

  /// Previous version (history).
  IntColumn get parentVersionId => integer()
      .named('parent_version_id')
      .nullable()
      .references(RecipeVersions, #id)();

  /// Parent recipe's version this is built on; NULL for a master.
  IntColumn get basedOnVersionId => integer()
      .named('based_on_version_id')
      .nullable()
      .references(RecipeVersions, #id)();

  /// v1, v2... per recipe.
  IntColumn get number => integer()();
  TextColumn get message => text().nullable()();
  IntColumn get createdAt => integer().named('created_at')();

  @override
  List<Set<Column>> get uniqueKeys => [
    {recipeId, number},
  ];
}

/// Ingredient lines of a version: base (master) or overrides (variation).
@DataClassName('LineRow')
@TableIndex(name: 'idx_line_version', columns: {#versionId})
class VersionLines extends Table {
  @override
  String get tableName => 'version_line';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get versionId =>
      integer().named('version_id').references(RecipeVersions, #id)();
  IntColumn get position => integer()();
  TextColumn get section => text().withDefault(const Constant('main'))();
  IntColumn get ingredientId =>
      integer().named('ingredient_id').references(Ingredients, #id)();

  /// 'base' | 'add' | 'remove' | 'replace' | 'set' | 'adjust'
  TextColumn get op => text()();
  RealColumn get amount => real().nullable()();
  TextColumn get unit => text().nullable()();
  RealColumn get relativePct => real().named('relative_pct').nullable()();
  IntColumn get replacesIngredientId => integer()
      .named('replaces_ingredient_id')
      .nullable()
      .references(Ingredients, #id)();
  TextColumn get note => text().nullable()();
}

/// Method steps of a version: base (master) or per-step overrides.
@DataClassName('StepRow')
@TableIndex(name: 'idx_step_version', columns: {#versionId})
class VersionSteps extends Table {
  @override
  String get tableName => 'version_step';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get versionId =>
      integer().named('version_id').references(RecipeVersions, #id)();

  /// Stable id across versions and levels, e.g. 'melt-butter'.
  TextColumn get stepKey => text().named('step_key')();

  /// 'base' | 'replace' | 'remove' | 'insert'
  TextColumn get op => text()();
  TextColumn get body => text().named('text').nullable()();
  TextColumn get afterStepKey => text().named('after_step_key').nullable()();
  IntColumn get position => integer()();
}

/// One time you made it.
@DataClassName('BakeRow')
@TableIndex(name: 'idx_bake_leaf', columns: {#leafVersionId})
class Bakes extends Table {
  @override
  String get tableName => 'bake';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get leafVersionId =>
      integer().named('leaf_version_id').references(RecipeVersions, #id)();
  IntColumn get bakedAt => integer().named('baked_at')();

  /// 1-10
  IntColumn get rating => integer().nullable()();
  TextColumn get notes => text().nullable()();

  /// JSON of the resolved ingredients and steps at bake time.
  TextColumn get resolvedSnapshot => text().named('resolved_snapshot')();
}

/// Exact chain of versions a bake used, master first.
@DataClassName('BakeChainRow')
@TableIndex(name: 'idx_bake_chain_version', columns: {#versionId})
class BakeChains extends Table {
  @override
  String get tableName => 'bake_chain';

  IntColumn get bakeId => integer().named('bake_id').references(Bakes, #id)();

  /// 0 = master
  IntColumn get depth => integer()();
  IntColumn get versionId =>
      integer().named('version_id').references(RecipeVersions, #id)();

  @override
  Set<Column> get primaryKey => {bakeId, depth};
}

/// A dish you want to try some day, before it becomes a recipe. Added in
/// schema 4.
@DataClassName('IdeaRow')
class Ideas extends Table {
  @override
  String get tableName => 'idea';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();

  /// Free text: where you saw it, what to change.
  TextColumn get notes => text().nullable()();

  /// Web address of the recipe or video. Added in schema 6.
  TextColumn get link => text().nullable()();
  IntColumn get createdAt => integer().named('created_at')();
}

/// Tags on an idea, e.g. 'Meal' or 'Dessert'. Added in schema 4.
@DataClassName('IdeaTagRow')
class IdeaTags extends Table {
  @override
  String get tableName => 'idea_tag';

  IntColumn get ideaId => integer().named('idea_id').references(Ideas, #id)();
  TextColumn get tag => text()();

  @override
  Set<Column> get primaryKey => {ideaId, tag};
}

/// The user's list of recipe tags, e.g. 'Coffee' or 'Pasta'. Separate from
/// idea tags. Added in schema 5.
@DataClassName('RecipeTagNameRow')
class RecipeTagNames extends Table {
  @override
  String get tableName => 'recipe_tag_name';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
}

/// Tags on a master recipe; its variations share them. Added in schema 5.
@DataClassName('RecipeTagRow')
class RecipeTags extends Table {
  @override
  String get tableName => 'recipe_tag';

  IntColumn get recipeId =>
      integer().named('recipe_id').references(Recipes, #id)();
  IntColumn get tagId =>
      integer().named('tag_id').references(RecipeTagNames, #id)();

  @override
  Set<Column> get primaryKey => {recipeId, tagId};
}

/// A saved meal plan of 1–4 weeks. Added by schema 11, like the tables
/// below.
@DataClassName('MealPlanRow')
class MealPlans extends Table {
  @override
  String get tableName => 'meal_plan';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get weeks => integer()();
  IntColumn get createdAt => integer().named('created_at')();
}

/// One recipe in a saved plan, made once for all its days or fresh each day.
@DataClassName('PlanItemRow')
class PlanItems extends Table {
  @override
  String get tableName => 'plan_item';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get planId =>
      integer().named('plan_id').references(MealPlans, #id)();
  IntColumn get recipeId =>
      integer().named('recipe_id').references(Recipes, #id)();

  /// [Meal] name.
  TextColumn get meal => text()();

  /// Plan day (0 = first Sunday) it is made; NULL = fresh each day.
  IntColumn get makeDay => integer().named('make_day').nullable()();
  BoolColumn get everyWeek =>
      boolean().named('every_week').withDefault(const Constant(false))();
  IntColumn get servings => integer()();
}

/// The plan days an item is eaten on.
@DataClassName('PlanItemDayRow')
class PlanItemDays extends Table {
  @override
  String get tableName => 'plan_item_day';

  IntColumn get itemId =>
      integer().named('item_id').references(PlanItems, #id)();
  IntColumn get day => integer()();

  @override
  Set<Column> get primaryKey => {itemId, day};
}

/// A plan applied to the calendar. Dates here and in the schedule are whole
/// days since 1970-01-01.
@DataClassName('PlanRunRow')
class PlanRuns extends Table {
  @override
  String get tableName => 'plan_run';

  IntColumn get id => integer().autoIncrement()();

  /// NULL once the saved plan is deleted; the schedule stays.
  IntColumn get planId =>
      integer().named('plan_id').nullable().references(MealPlans, #id)();
  TextColumn get name => text()();
  IntColumn get startDay => integer().named('start_day')();
  BoolColumn get repeats => boolean()();

  /// The last day of a plan applied once, fixed when it is laid out so later
  /// edits to the saved plan cannot move it; NULL when [repeats].
  IntColumn get plannedEnd => integer().named('planned_end').nullable()();

  /// The last day already copied onto the schedule.
  IntColumn get laidUntil => integer().named('laid_until')();

  /// The last day allowed, when another plan or Stop cut the run short.
  IntColumn get endDay => integer().named('end_day').nullable()();
}

/// Something to make on a date.
@DataClassName('ScheduleMakeRow')
@TableIndex(name: 'idx_schedule_make_run', columns: {#runId})
class ScheduleMakes extends Table {
  @override
  String get tableName => 'schedule_make';

  IntColumn get id => integer().autoIncrement()();

  /// NULL = added to the calendar by hand, not from a plan.
  IntColumn get runId =>
      integer().named('run_id').nullable().references(PlanRuns, #id)();
  IntColumn get recipeId =>
      integer().named('recipe_id').references(Recipes, #id)();

  /// [Meal] name.
  TextColumn get meal => text()();
  IntColumn get day => integer()();
  IntColumn get servings => integer()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
}

/// A date the food of a make is eaten.
@DataClassName('ScheduleEatRow')
@TableIndex(name: 'idx_schedule_eat_make', columns: {#makeId})
class ScheduleEats extends Table {
  @override
  String get tableName => 'schedule_eat';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get makeId =>
      integer().named('make_id').references(ScheduleMakes, #id)();
  IntColumn get day => integer()();
}
