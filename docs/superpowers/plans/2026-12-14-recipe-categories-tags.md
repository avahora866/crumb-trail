# Recipe Categories and Tags Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Masters get one category and user-managed tags; the home screen groups recipe cards by category or by tag.

**Architecture:** Schema 5 adds `recipe.category`, a `recipe_tag_name` list and a `recipe_tag` join. A new `TagDao` owns tag CRUD and assignment; `RecipeDao.tree()` attaches the master's category/tags to each `RecipeNode`. Pure grouping functions turn nodes into sections; the home screen renders them with a remembered Category | Tag toggle.

**Tech Stack:** Flutter, Drift (SQLite), Riverpod 3, go_router.

**Spec:** `docs/superpowers/specs/2026-12-14-recipe-categories-tags-design.md`

## Global Constraints
- Category keys/labels, in this order: `breakfast` Breakfast, `lunchDinner` Lunch/Dinner, `dessert` Dessert, `snack` Snack, `beverage` Beverage. Fallback section labels: "Uncategorised", "Untagged".
- Category and tags are stored on the master only; variations show/edit their master's.
- Recipe tags are separate from idea tags.
- `AppDatabase.currentSchemaVersion` = 5. Run `dart run build_runner build` after table/DAO changes; commit generated files.

## Review Focus
1. Deleting a recipe that has tags must not fail on the foreign key → `deleteRecipe` removes its `recipe_tag` rows (test in Task 1).
2. Adding/renaming a tag to a name that differs only by case → reuse on add, refuse on rename (Task 1 tests).
3. Upgrading a schema-4 database keeps recipes and they appear under "Uncategorised"/"Untagged" (Task 1 migration test, Task 2 grouping test).
4. Opening Category & tags from a variation edits the master, not the variation (Task 4 widget test).
5. Unknown category string in the DB (e.g. from a future version) → treated as uncategorised, no crash (Task 2 test).

---

### Task 1: Schema 5 and TagDao

**Files:** Modify `lib/data/tables.dart`, `lib/data/database.dart`, `lib/data/daos/recipe_dao.dart`; Create `lib/domain/category.dart`, `lib/data/daos/tag_dao.dart`; Test `test/data/tag_dao_test.dart`.

**Interfaces – Produces:**
- `enum RecipeCategory { breakfast, lunchDinner, dessert, snack, beverage }` with `String get label` and `static RecipeCategory? fromKey(String? key)` (unknown → null).
- Tables `RecipeTagNames` (`recipe_tag_name`: id, name unique) → `RecipeTagNameRow`; `RecipeTags` (`recipe_tag`: recipeId, tagId, PK both) → `RecipeTagRow`; `Recipes.category` nullable text.
- `TagDao`: `Future<List<RecipeTagNameRow>> allTags()` (A–Z, case-insensitive); `Future<int> addTag(String name)` (trim/collapse spaces, reuse case-insensitive match, blank throws ArgumentError); `Future<void> renameTag(int id, String name)` (throws StateError if another tag has that name ignoring case); `Future<void> deleteTag(int id)` (removes from recipes too); `Future<int> masterOf(int recipeId)`; `Future<(RecipeCategory?, List<RecipeTagNameRow>)> labelsFor(int recipeId)` (reads the master's); `Future<void> setLabels(int recipeId, {RecipeCategory? category, required List<int> tagIds})` (writes on the master); `Future<Map<int, List<String>>> tagNamesByRecipe()`.

- [ ] Step 1: Tests: add/reuse case-insensitively; rename conflict throws; delete removes assignments; `setLabels` on a variation writes the master and `labelsFor(variation)` returns it; `deleteRecipe` of a tagged leaf succeeds; migration from a schema-4 file (create via `PRAGMA user_version=4` DB built with old DDL is heavy — instead open a v5 DB, verify `recipe.category` column and both tables exist).
- [ ] Step 2: Run `flutter test test/data/tag_dao_test.dart` → fails (missing).
- [ ] Step 3: Implement; migration `if (from < 5) { addColumn(recipes, recipes.category); createTable(recipeTagNames); createTable(recipeTags); }`; register tables and `TagDao`; build_runner.
- [ ] Step 4: Run tests → pass; `flutter test test/data test/backup` → pass.
- [ ] Step 5: Commit.

### Task 2: Grouping

**Files:** Modify `lib/data/daos/recipe_dao.dart` (`RecipeNode` gains `List<String> tags`, filled for masters in `tree()`); Create `lib/state/recipe_groups.dart`; Test `test/state/recipe_groups_test.dart`.

**Interfaces – Produces:** `class RecipeGroup { final String title; final List<RecipeNode> nodes; }`; `List<RecipeGroup> groupByCategory(List<RecipeNode> masters)`; `List<RecipeGroup> groupByTag(List<RecipeNode> masters)`.

- [ ] Step 1: Tests: category order fixed, uncategorised last, empty groups dropped, unknown key → Uncategorised; tag view A–Z (case-insensitive), node with two tags in both, Untagged last.
- [ ] Step 2: Fail → Step 3: implement → Step 4: pass → Step 5: commit.

### Task 3: Remembered view setting

**Files:** Modify `lib/state/settings.dart`; Test `test/state/settings_test.dart`.

**Interfaces – Produces:** `enum HomeGrouping { category, tag }`; `AppSettings.homeGrouping` (default `category`, JSON key `homeGrouping`, unknown → category), in `copyWith`.

- [ ] Steps: test round-trip + default → fail → implement → pass → commit.

### Task 4: UI

**Files:** Modify `lib/ui/home_screen.dart`, `lib/ui/recipe_detail_screen.dart`, `lib/ui/settings_screen.dart`, `lib/ui/router.dart`, `lib/state/providers.dart`; Create `lib/ui/tags_screen.dart` (Manage tags screen + `showLabelsDialog`); Test `test/ui/labels_flow_test.dart`.

**Interfaces – Consumes:** Tasks 1–3. **Produces:** route `/settings/tags`; provider `recipeTagsProvider` (all tags).

- Home: `SegmentedButton<HomeGrouping>` (Category | Tag) above the cards, saved via `settingsProvider.change`; section header text per group; master tile shows category label and tags as `Badge2`.
- Recipe menu item `labels` → "Category & tags"; dialog with `ChoiceChip`s (None + 5 categories), `FilterChip`s per tag, "New tag" `ActionChip`; on a variation shows "Shared with <master name>".
- Settings: ListTile "Manage tags" → screen listing tags with rename/delete (confirm) and an add FAB.

- [ ] Step 1: Widget test: create master Brownie + variation; open variation → Category & tags → pick Dessert, add tag "Chocolate" → save; home shows section "Dessert" with Brownie card and a "Chocolate" badge; switch to Tag → section "Chocolate"; Settings → Manage tags → rename to "Choc" → home shows "Choc".
- [ ] Step 2: fail → Step 3: implement → Step 4: `flutter analyze` clean and full `flutter test` pass → Step 5: update README (feature bullet, schema 5 note), commit.
