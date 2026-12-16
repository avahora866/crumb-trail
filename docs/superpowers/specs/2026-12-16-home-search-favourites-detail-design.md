# Home redesign (search, favourites) and recipe detail — design

Prototypes: Crumb Trail home redesign prototypes canvas (option A and
"Recipe detail, proposed"), reviewed 2026-12-16.

## Intent
The home screen works for ~10 recipes but gets hard to scan as the collection
grows: each master is a tall card with every variation expanded under it, so
only ~4 recipes fit on screen. The user wants to see more at once, search, and
favourite recipes with a fast way back to them. The recipe detail screen gets
a tidier layout at the same time.

## Goals
- Home shows ~9 recipes per screen as compact one-line rows.
- Search across recipes from the top of home.
- Favourite a recipe from home or its detail screen; one tap to show only
  favourites.
- Recipe detail: one obvious primary action (Start cooking), the rest as a
  compact row; favourite star; variations reachable from the recipe.

## Non-goals
- Ingredient search (would need every recipe resolved; can follow later).
- Bottom navigation tabs or shelves (options B and C, not picked).
- Changes to cooking mode, editor, history, compare, accept update, settings
  or meal ideas.
- Bake-log "Compare" button (suggested, not requested).

## Approaches
1. **Search + compact list (picked, prototype A).** Search bar, filter chips,
   one row per master, variations folded. Closest to today; scales best;
   keeps variations visible on home.
2. Shelves (B). Favourites and "Cooked recently" rows, a sideways row per
   category. Good for browsing, poor for scanning everything; variations
   only inside a recipe.
3. Bottom tabs + grid (C). Favourites as a tab. Biggest navigation change;
   variations only inside a recipe.

## Design

### Favourites (data)
- **Schema 7:** `recipe.favourite` boolean, default false. Migration adds the
  column; backups carry it (whole-DB export); older backups import as before
  and migrate.
- Favourites are set on **masters only** (my call, to keep the list short and
  match how category and tags work). The star is shown on master rows and on
  a master's detail screen; on a variation's detail screen the star is hidden.
- `RecipeDao.setFavourite(id, bool)`; `RecipeNode` gains `favourite` and
  `lastBakedAt` (most recent bake of any recipe in the family, for sorting).

### Home screen
Top to bottom:
1. **App bar:** "Crumb Trail", Meal ideas, Settings, and a ⋮ menu holding
   Paste recipe and Show/Hide archived (moved out of the bar).
2. **Backup reminder** card, unchanged, when overdue.
3. **Search field** (pill, 16 px text, clear button). Matches, case-insensitive
   substring: master name, variation names, description, category label, tags.
   A master shows if it or any of its variations matches; a match on a
   variation opens that master's variations.
4. **Filter chips**, one row, scrolls sideways: **★ Favourites (n)**, **All (n)**,
   then one chip per non-empty group with its count. Groups are categories
   (plus Uncategorised) or tags (plus Untagged), following the grouping setting.
   Selection is remembered for the session only; search applies on top.
5. **Summary line:** "36 recipes" and a **View** button opening a menu:
   Group by Category / Tag (replaces today's segmented toggle; still saved in
   `settings.json` as `homeGrouping`) and Sort A–Z / Recently cooked / Top rated
   (saved in `settings.json` as a new `homeSort`).
6. **List.** With All selected, no search and A–Z sort: section headers per
   group with counts, as today. Otherwise one flat list in the chosen order.
   A master with two tags appears under both in tag grouping, as today.
   - **Row:** circle with the recipe's initial in its category colour (neutral
     when uncategorised), name (one line, ellipsis), meta line
     `v9 · ★ 9 · 610 kcal · 45 g protein` (parts left out when missing; with
     Recently cooked sort the meta starts with "Cooked 3 days ago"), archived
     rows say "(archived)", star button (44 px target). Tap opens the recipe.
   - **Variations** fold under a small "3 variations" button below the meta,
     with an "n behind" badge when any are Behind. Expanded: indented rows
     with name, version, rating, Behind badge; variations of variations are
     indented further. Expanded state is kept while the app runs.
   - **Empty states:** no recipes (unchanged), no search match ("No recipes
     match …"), no favourites ("Tap the star on a recipe to add it here").
7. **FAB** "New recipe", unchanged.

### Recipe detail screen
Top to bottom (as the prototype):
1. **App bar:** back, star (masters only), ⋮ menu (existing items plus
   **Preview with…** for variations).
2. **Labels chip:** category and #tags of the family, when set.
3. **Name** (large), description.
4. **Info chips:** branch chip `main · v9 ▾` (opens a sheet of selectable
   branches, replacing the dropdown), `★ 9` last rating, kcal, protein (each
   when present). Version message shown under the chips when present.
5. Variation chain line, test-branch note, Archived badge and Behind card:
   kept, same rules as today.
6. **Start cooking:** full-width filled button (disabled when nothing to cook).
7. **Action row:** I made this, Edit, Variation (new variation), Bake log,
   History — icon in a tonal circle with a label, five equal columns.
8. **Variations:** the recipe's direct variations as sideways chips (name,
   version and rating, Behind badge); tap opens it. Hidden when none.
9. **Ingredients | Method** segmented switch above the resolved recipe;
   warnings card stays above it. The switch defaults to Ingredients each time
   the screen opens. `ResolvedRecipeView` gains an option to show one part;
   other screens keep showing both.

## Constraints
- Flutter Material 3 widgets, existing brown seed theme; works in dark theme.
- Touch targets ≥ 44 px.
- Existing tests updated; new tests for favourite toggle, search, filters,
  sort, migration 6 → 7.

## Left to the builder
Widget structure, provider names, exact category colours (derived from the
theme, distinguishable in light and dark), DAO query shape for last bake
time, README updates.
