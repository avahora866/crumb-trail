# Home search, favourites and recipe detail Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the home card tree with a searchable, filterable compact list with favourites, and re-lay the recipe detail screen.

**Architecture:** A `recipe.favourite` column (schema 7) plus a family-wide last-bake time on `RecipeNode`. Pure-Dart home logic (search, filter chips, sort) lives in `lib/state/recipe_groups.dart` and is unit-tested; `home_screen.dart` and `recipe_detail_screen.dart` are rewritten against it.

**Tech Stack:** Flutter 3.44.9, Riverpod 3, Drift, go_router.

**Spec:** `docs/superpowers/specs/2026-12-16-home-search-favourites-detail-design.md`

## Global Constraints

- Favourites on masters only; star hidden on variation detail.
- Touch targets ≥ 44 px; Material 3, existing brown seed theme; readable in dark theme.
- Search: case-insensitive substring over master name, variation names, description, category label, tags.
- `homeGrouping` stays in `settings.json`; new `homeSort` (`az` | `recent` | `rating`) saved there too.
- Ingredients/Method switch defaults to Ingredients; other screens using `ResolvedRecipeView` unchanged.
- No changes to cooking mode, editor, history, compare, accept update, settings, meal ideas.

## Review Focus

- Search with surrounding spaces or mixed case ("  RICE ") → trims and matches tags. (Task 3 test)
- Favourites chip selected while favourites is empty → friendly empty text, not a blank list. (Task 4 test)
- Recipe never baked under "Recently cooked" sort → sorts after baked ones, by name. (Task 3 test)
- Variation of a variation matching search → its master shows, expanded down to it. (Task 3 test)
- Archived master starred → still hidden unless Show archived; star survives archive. (Task 1 test)

---

### Task 1: Favourite column and family last-bake time

**Files:**
- Modify: `lib/data/tables.dart`, `lib/data/database.dart`, `lib/data/daos/recipe_dao.dart`, `lib/data/daos/bake_dao.dart`, generated `*.g.dart`
- Test: `test/data/dao_test.dart`

**Interfaces:**
- Produces: `RecipeRow.favourite: bool`; `RecipeDao.setFavourite(int id, bool value) → Future<void>`; `BakeDao.lastBakedAtByRecipe() → Future<Map<int,int>>` (recipe id → latest `bakedAt` ms); `RecipeNode.favourite: bool` (= `recipe.favourite`), `RecipeNode.lastBakedAt: int?` (latest bake in the node's subtree, set on every node).

- [ ] Step 1: Tests in `dao_test.dart`: `setFavourite stores the flag and survives archive` (star master, archive, `tree(includeArchived: true)` node has `favourite == true`); `tree carries the latest bake of the whole family` (bake on variation at t=200, master at t=100 → master node `lastBakedAt == 200`, variation node 200; unbaked master → null).
- [ ] Step 2: Run `flutter test test/data/dao_test.dart` → fails to compile.
- [ ] Step 3: Add `BoolColumn get favourite => boolean().withDefault(const Constant(false))();` (doc: "Added in schema 7"), bump `currentSchemaVersion` to 7, migration `if (from < 7) await m.addColumn(recipes, recipes.favourite);`. Implement the DAO methods and node fields (default `favourite = false`, `lastBakedAt = null` in the constructor so existing callers compile). Run `dart run build_runner build --delete-conflicting-outputs`.
- [ ] Step 4: `flutter test test/data test/backup` → pass.
- [ ] Step 5: Commit.

### Task 2: Home sort setting

**Files:** Modify `lib/state/settings.dart`; Test `test/state/settings_test.dart`

**Interfaces:** Produces `enum HomeSort { az, recent, rating }`, `AppSettings.homeSort` (default `az`, JSON key `homeSort`, unknown → `az`).

- [ ] Step 1: Test `homeSort round-trips and defaults to az` (copyWith(homeSort: recent) → toJson → fromJson equals recent; `{}` → az).
- [ ] Step 2: Run, see it fail. Step 3: implement. Step 4: pass. Step 5: commit.

### Task 3: Home list logic

**Files:** Modify `lib/state/recipe_groups.dart`; Test `test/state/recipe_groups_test.dart`

**Interfaces:**
- Consumes: Task 1 node fields, Task 2 `HomeSort`, existing `groupByCategory` / `groupByTag`.
- Produces:
  - `bool nodeMatches(RecipeNode n, String query)` — this node only (name, description, category label, tags).
  - `List<RecipeNode> searchMasters(List<RecipeNode> masters, String query)` — masters where the master or any descendant matches; empty/blank query → all.
  - `Set<int> autoExpanded(List<RecipeNode> masters, String query)` — recipe ids whose children should show because a descendant matches (blank → empty).
  - `List<RecipeNode> sortMasters(List<RecipeNode> list, HomeSort sort)` — az: name case-insensitive; recent: `lastBakedAt` desc, nulls last, then name; rating: `lastRating` desc, nulls last, then name.
  - `sealed class HomeFilter` with `AllFilter`, `FavouritesFilter`, `GroupFilter(String title)`; `List<RecipeNode> applyFilter(List<RecipeGroup> groups, List<RecipeNode> masters, HomeFilter f)` (group filter = that group's nodes; favourites = `favourite` masters).
- [ ] Step 1: Tests: `search trims and ignores case` ("  RICE " finds tag "Rice"); `search matches description and category label`; `search finds a master through a grand-child variation` (and `autoExpanded` contains master and child ids); `recent sort puts unbaked last by name`; `rating sort`; `favourites filter`; `group filter picks the group's nodes`.
- [ ] Step 2: fail. Step 3: implement. Step 4: pass. Step 5: commit.

### Task 4: Home screen rewrite

**Files:** Modify `lib/ui/home_screen.dart`, `lib/state/providers.dart` (session state); Test `test/ui/labels_flow_test.dart`, `test/ui/app_flow_test.dart`, new `test/ui/home_flow_test.dart`

**Interfaces:**
- Consumes: Tasks 1–3.
- Produces: providers `homeQueryProvider` (String), `homeFilterProvider` (HomeFilter, default All), `expandedRecipesProvider` (Set<int>), all session-only.

Layout per spec "Home screen" 1–7. Copy fixed by the spec/prototype: search hint `Search recipes, tags, variations`; chips `Favourites` (star icon) / `All` / group titles, each with count; summary `N recipes` / `1 recipe`; View menu items `Group by category`, `Group by tag`, `Sort A–Z`, `Recently cooked`, `Top rated` (checked item marked); fold button `1 variation` / `N variations` + `N behind`; empty texts `No recipes match "<query>".` and `Tap the star on a recipe to add it here.`; star tooltips `Add to favourites` / `Remove from favourites`; ⋮ items `Paste recipe`, `Show archived` / `Hide archived`; meta with recent sort prefixed `Cooked today` / `Cooked yesterday` / `Cooked N days ago`. Category colours: one container/on-container pair per `RecipeCategory`, derived via `ColorScheme.fromSeed` of a fixed hue per category with the current brightness; uncategorised uses `surfaceContainerHighest`.
- [ ] Step 1: `home_flow_test.dart`: seed Brownie (dessert, tag Chocolate) with variation Mint brownie and its variation Mint choc chip, Latte (beverage), Toast. Assert: sections Dessert/Beverage/Uncategorised; `Mint brownie` hidden until `2 variations`… tap fold → visible; type "choc chip" → only Brownie, `Mint choc chip` visible; clear; tap star on Latte → DB `favourite` true; tap `Favourites` chip → only Latte; unstar → empty text; View → `Recently cooked` saves `homeSort.recent`.
- [ ] Step 2: run, fail.
- [ ] Step 3: implement.
- [ ] Step 4: update `labels_flow_test.dart` (group toggle via View menu; `#Chocolate` badge replaced by tag chips when grouped by tag — assert chip `Chocolate` instead) and `app_flow_test.dart` (expand variations before tapping `Biscoff brownie`; rating text as rendered). Run `flutter test` → all pass; `flutter analyze` clean.
- [ ] Step 5: commit.

### Task 5: Recipe detail rewrite

**Files:** Modify `lib/ui/recipe_detail_screen.dart`, `lib/ui/widgets.dart` (`ResolvedRecipeView`); Test `test/ui/app_flow_test.dart`

**Interfaces:** Consumes `RecipeDao.setFavourite`, `RecipeView` (existing; add `children: List<RecipeNode-like>` only if not derivable — use `recipeDao.childrenOf` + `versionDao.mainHead/behindInfo` via a new `variationsProvider(int recipeId)` returning name, id, head number, last rating, behind label). Produces `ResolvedRecipeView(part: RecipePart.both|ingredients|method)` with `enum RecipePart` in `widgets.dart`, default `both`.

Layout per spec "Recipe detail screen" 1–9. Copy: actions `I made this`, `Edit`, `Variation`, `Bake log`, `History`; menu gains `Preview with…` (variations only); branch chip `<branch> · v<n>` opening a bottom sheet titled `Branch`; segmented `Ingredients` / `Method`; section heading `Variations`; star tooltips as in Task 4. Chain line, test-branch note, Archived badge, Behind card unchanged.
- [ ] Step 1: extend `app_flow_test.dart`: on Brownie detail tap star → DB favourite true; star absent on Biscoff brownie detail; `Variations` chip `Biscoff brownie` opens it; `Method` segment shows steps and hides ingredient amounts; replace `Branches & history` taps with `History`.
- [ ] Step 2: fail. Step 3: implement. Step 4: `flutter test`, `flutter analyze` pass. Step 5: commit.

### Task 6: Docs and visual check

**Files:** `README.md`
- [ ] Update Features (recipe list, search, favourites, detail layout), schema version note (7 adds `recipe.favourite`).
- [ ] Run the flow tests with `SCREENSHOT_DIR` and look at home and detail PNGs in light theme; fix overflow.
- [ ] Commit and push.
