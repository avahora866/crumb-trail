# Meal planning Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Saved meal plans of 1–4 weeks, applied to the calendar one at a time, showing what to eat and what to make each day.

**Architecture:** A saved plan is a list of items (recipe, meal, days eaten, day made). A pure function lays a plan onto dates; `PlanDao` stores the result as separate schedule rows, so one-off changes never reach the saved plan. Two new screens sit on Riverpod providers.

**Tech Stack:** Flutter 3.44.9, Riverpod 3, Drift, go_router. No new packages.

**Spec:** `docs/superpowers/specs/2026-12-31-meal-planning-design.md`

## Global Constraints

- Plans are 1, 2, 3 or 4 weeks, Sunday to Saturday. Meals: Breakfast, Lunch, Dinner, Snack.
- One plan runs at a time, with at most one lined up behind it.
- A make is never later than its first meal.
- Dates are stored as whole days since 1970-01-01 (`int`), never as timestamps.
- Schema 9 only adds tables. Generated files are committed.
- Touch targets at least 44 px; readable in dark theme; usable at 412 px wide.
- Out of scope: shopping lists, reminders, calorie totals, recipe scaling, meals that are not recipes.

## Review Focus

- App unopened for months with a repeating plan → today and the next 4 weeks are filled. (Task 3)
- Plan applied on Wednesday whose Sunday prep still feeds Friday → make shows today, with fewer servings. (Tasks 1, 3)
- Running plan edited on prep day before the prep is ticked → the make stays today, not tomorrow. (Task 3)
- Clock change or New Year inside a plan → no day skipped or doubled. (Task 1)
- Long recipe names at 412 px with large text → no overflow. (Task 6)

## Files

| File | Responsibility |
|---|---|
| `lib/domain/meal_plan.dart` (new) | Day arithmetic, plan types, laying out |
| `lib/data/tables.dart`, `database.dart` | Six tables, schema 9 |
| `lib/data/daos/plan_dao.dart` (new) | Saved plans, runs, schedule changes |
| `lib/data/daos/recipe_dao.dart` | Delete refusal |
| `lib/state/providers.dart` | Plan and schedule providers, today |
| `lib/ui/meal_plan_screen.dart` (new) | Schedule and Plans tabs, apply |
| `lib/ui/plan_editor_screen.dart` (new) | Plan editor and its meal sheet |
| `lib/ui/recipe_picker.dart` (new) | Searchable recipe and variation picker |

---

### Task 1: Days and laying out a plan

**Files:** Create `lib/domain/meal_plan.dart`; Test `test/domain/meal_plan_test.dart`

**Interfaces, produces:**

```dart
int dayOf(DateTime local);        // calendar day → days since 1970-01-01, via DateTime.utc(y, m, d)
DateTime dateOf(int day);         // UTC midnight, for formatting only
int weekStart(int day);           // the Sunday on or before: day - (day + 4) % 7

enum Meal { breakfast('Breakfast'), lunch('Lunch'), dinner('Dinner'), snack('Snack'); final String label; }

class PlanItem {
  final int recipeId; final Meal meal;
  final List<int> days;    // 0-based plan days, sorted; 0–6 when everyWeek
  final int? makeDay;      // null = fresh each day
  final bool everyWeek; final int servings;   // per make
}
class MealPlan { final String name; final int weeks; final List<PlanItem> items; int get length; } // weeks * 7
String? planItemProblem(PlanItem i, int weeks);   // null when valid
MealPlan trimToWeeks(MealPlan p, int weeks);      // drops days past the end, then empty items

class LaidMake { final int recipeId; final Meal meal; final int day; final int servings; final List<int> eatDays; }
List<LaidMake> layOut(MealPlan p, {required int start, required bool repeats,
    required int from, required int last, int? earliestMake});
```

`layOut` rules: cycle *k* starts at `start + k * p.length` (only *k* = 0 unless `repeats`). Keep meals within `[from, last]`. A make with no meals kept is dropped. Each meal dropped takes one off `servings`, minimum 1. A make day before `earliestMake ?? from` becomes that day. Result sorted by day, then meal.

- [ ] **Step 1: Tests.** `s = dayOf(DateTime(2027, 1, 3))` is a Sunday. "Oats" = breakfast, days `[1, 3, 5]`, makeDay 0, servings 3.
  - `weekStart` of 3 Jan and of 9 Jan 2027 is `s`; `dateOf(dayOf(d))` keeps y/m/d for every day of 2026 and 2027, and consecutive dates differ by exactly 1.
  - Oats, 1 week, once → one make on `s`, servings 3, eatDays `[s+1, s+3, s+5]`.
  - Fresh dinner on `[1, 2]` → makes on `s+1` and `s+2`, one meal each.
  - Oats `everyWeek`, 4 weeks → makes on `s`, `s+7`, `s+14`, `s+21`.
  - Oats repeating, 1 week, start 27 Dec 2026, last = start + 13 → makes on 27 Dec and 3 Jan, meals on the right dates.
  - Oats, `from: s+3` → make on `s+3`, servings 2, eatDays `[s+3, s+5]`.
  - Oats, `from: s+1, earliestMake: s` → make stays on `s`.
  - Oats, `last: s+3` → servings 2.
  - `planItemProblem`: no days → 'Pick at least one day to eat it'; makeDay 2 with days `[1]` → 'Make it on or before the first day you eat it'; servings 0 → 'Servings must be at least 1'; a day outside the plan is a problem too.
  - `trimToWeeks` from 2 to 1 with days `[1, 8]` → `[1]`; with days `[8]` → item gone; an `everyWeek` item is unchanged.
- [ ] **Step 2:** `flutter test test/domain/meal_plan_test.dart` → does not compile.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Same command → all pass.
- [ ] **Step 5:** Commit "Add meal plan layout logic".

### Task 2: Tables and saved plans

**Files:** Modify `lib/data/tables.dart`, `lib/data/database.dart`, `lib/data/daos/recipe_dao.dart`; Create `lib/data/daos/plan_dao.dart`; Test `test/data/plan_dao_test.dart`, `test/data/import_test.dart`, `test/backup/backup_test.dart`

**Tables:**

| Table | Columns |
|---|---|
| `meal_plan` | id, name, weeks, created_at |
| `plan_item` | id, plan_id → meal_plan, recipe_id → recipe, meal (enum name), make_day null, every_week, servings |
| `plan_item_day` | item_id → plan_item, day; key (item_id, day) |
| `plan_run` | id, plan_id null → meal_plan, name, start_day, repeats, laid_until, end_day null |
| `schedule_make` | id, run_id → plan_run, recipe_id → recipe, meal, day, servings, done |
| `schedule_eat` | id, make_id → schedule_make, day |

`end_day` is the last day allowed when another plan cuts a run short. `laid_until` is the last day already laid out.

**Interfaces, produces:**

```dart
class SavedPlan { final int id; final MealPlan plan; }
// PlanDao
Future<List<SavedPlan>> plans();           // A–Z
Future<SavedPlan> plan(int id);
Future<int> savePlan(MealPlan p, {int? id});  // replaces items; StateError on blank name or planItemProblem
Future<int> duplicatePlan(int id);         // name "<name> copy"
Future<void> deletePlan(int id);           // plan_run.plan_id → null, schedule kept
```

`deleteBlocker` also returns `'It is in a meal plan. Archive it instead.'` when the recipe is in `plan_item` or `schedule_make`.

- [ ] **Step 1: Tests.** Save and reload gives equal items with sorted days; saving over an id replaces items; blank name throws; duplicate has its own items (editing it leaves the original); delete removes items and days; delete refusal for a recipe in a plan, and none once the plan is gone; a schema 8 file (drop the six tables, `user_version = 8`, as the schema 7 test does) opens with its recipes intact and can save a plan; an exported and reinstalled backup still has the plan.
- [ ] **Step 2:** `flutter test test/data test/backup` → new tests fail to compile.
- [ ] **Step 3:** Implement: `currentSchemaVersion = 9`, `if (from < 9)` creates the six tables; `dart run build_runner build`.
- [ ] **Step 4:** Same command → all pass.
- [ ] **Step 5:** Commit "Store meal plans".

### Task 3: Applying, repeating, switching and stopping

**Files:** Modify `lib/data/daos/plan_dao.dart`; Test `test/data/plan_schedule_test.dart`

**Interfaces, produces** (every `today` is a day number):

```dart
class ScheduledMake { final ScheduleMakeRow row; final String recipeName; final List<ScheduleEatRow> eats; } // eats by day
Future<List<ScheduledMake>> schedule();
Future<List<PlanRunRow>> runs(int today);   // current first, then lined up; finished ones left out
class ApplyEffect { final List<String> replaces; final bool losesMadeFood; }
Future<ApplyEffect> applyEffect(int startDay, int today);   // for the confirmation; writes nothing
Future<void> apply(int planId, {required int startDay, required bool repeats, required int today});
Future<void> stop(int runId, int today);
Future<void> ensureLaid(int today);
Future<void> updateAhead(int planId, int today);
```

Rules, each method in one transaction:
- **Last day of a run:** once → `start + length - 1`; repeating → the end of the cycle containing `today + 27`; never past `end_day`.
- **`ensureLaid`:** for each run with a plan where `laid_until` is before its last day, `layOut` from `laid_until + 1`, then set `laid_until`. Runs whose plan was deleted get no more days.
- **Cut from day d:** delete meals on or after d; each takes one serving off an unticked make (minimum 1); delete unticked makes left with no meals.
- **`apply`:** `startDay` must be a Sunday and not before `weekStart(today)`. `from = max(startDay, today)`. Delete any run that has not started. Cut the current run from `from`, set its `end_day` to `from - 1` and lower `laid_until` to match. Insert the new run with `laid_until = from - 1`, then `ensureLaid`.
- **`stop`:** a current run is cut from today and gets `end_day = today - 1`. A lined-up run is deleted, and the current run's `end_day` is cleared so it fills back in.
- **`updateAhead`:** for the plan's unfinished runs, `from = max(today + 1, start_day)`. Delete meals from `from` on except those of ticked makes, and unticked makes left empty. `layOut` from `from` with `earliestMake: max(today, start_day)`, skipping any day and meal a ticked make still fills. Set `laid_until`.
- `losesMadeFood`: a ticked make has meals on or after `from`.

- [ ] **Step 1: Tests.** Using `s` and Oats from Task 1.
  - Apply once on `s` → schedule as laid out; `runs` has one entry.
  - Applied on `s+3` for week `s` → make on `s+3`, servings 2.
  - Repeating → laid to at least `today + 27`; `ensureLaid(today + 200)` → laid to at least `today + 227`, with no duplicate meals; calling it twice changes nothing.
  - Second plan starting `s+7` over a repeating one → first has nothing from `s+7` on, second has nothing before it; `runs(s)` lists both in order.
  - Third plan applied → the lined-up one is gone.
  - Switch today with a ticked make feeding later days → those meals gone, ticked make kept, past meals kept; `applyEffect` beforehand reports `losesMadeFood` and the old plan's name.
  - Stop the lined-up run → the first run's days return. Stop the current → nothing on or after today except ticked makes.
  - `updateAhead` with oats swapped for another recipe: today `s`, unticked → the new make is on `s`, not `s+1`; ticked → the oats meals stay and no breakfast is doubled; past days unchanged.
  - Delete a running plan → schedule unchanged, `ensureLaid` adds nothing.
  - `apply` on a Monday → `StateError`.
- [ ] **Step 2:** `flutter test test/data/plan_schedule_test.dart` → does not compile.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Same command → all pass.
- [ ] **Step 5:** Commit "Apply meal plans to the calendar".

### Task 4: One-off changes to the schedule

**Files:** Modify `lib/data/daos/plan_dao.dart`; Test `test/data/plan_schedule_test.dart`

**Interfaces, produces:**

```dart
Future<void> setDone(int makeId, bool done);
Future<void> setServings(int makeId, int servings);
Future<void> swapMake(int makeId, int recipeId);      // all its meals
Future<void> moveMake(int makeId, int day);
Future<void> skipEat(int eatId);
Future<void> swapEat(int eatId, int recipeId);        // new make that day, servings 1
Future<void> moveEat(int eatId, int day);
```

- An unticked make with a single meal on the same day (fresh) moves together with that meal, either way round.
- Otherwise a make after its first meal, or a meal before its make, throws `StateError('Make it on or before the first day you eat it')`.
- Skip and swap take one serving off an unticked make (minimum 1) and delete it if no meals are left.
- A move outside the run's dates throws `StateError('That day is outside this plan')`.

- [ ] **Step 1: Tests.** One per rule above, plus: after every kind of change the saved plan reloads equal to before; a ticked make keeps its servings when a meal is skipped; moving a meal onto a day the same make already feeds is refused.
- [ ] **Step 2:** `flutter test test/data/plan_schedule_test.dart` → fails. **Step 3:** Implement. **Step 4:** Passes.
- [ ] **Step 5:** Commit "Allow one-off schedule changes".

### Task 5: Plans tab and plan editor

**Files:** Modify `lib/state/providers.dart`, `lib/ui/router.dart`, `lib/ui/home_screen.dart`; Create `lib/ui/meal_plan_screen.dart`, `lib/ui/plan_editor_screen.dart`, `lib/ui/recipe_picker.dart`; Test `test/ui/meal_plan_flow_test.dart`

**Interfaces, produces:**

```dart
final todayProvider = Provider<int Function()>((ref) => () => dayOf(DateTime.now()));  // overridden in tests
final plansProvider;      // FutureProvider<List<SavedPlan>>
final scheduleProvider;   // FutureProvider<List<ScheduledMake>>
final planRunsProvider;   // FutureProvider<List<PlanRunRow>>
Future<int?> pickRecipe(BuildContext context);   // recipe id; archived ones left out
// routes: /plan, /plan/new, /plan/edit/:id
```

- Home bar: calendar icon, tooltip 'Meal plan', before Meal ideas.
- Plans tab: a row per plan (`2 weeks · 5 meals`, 'Running' or 'Next' badge), **Apply**, a menu with Edit, Duplicate, Delete; 'New plan' button; empty text 'No meal plans yet.\nPlan a week, then apply it whenever you like.'
- Editor: Name field; weeks 1–4; one section per week, days Sun–Sat, each with its MAKE and EAT lines; 'Add meal'. Tapping a line edits the item. Leaving with unsaved changes asks. Fewer weeks with meals in the removed ones asks.
- Meal sheet: Recipe, Meal, 'Eat on' day chips per week, 'Repeat every week' (plans over 1 week), 'Make ahead' with a day or 'Fresh each day', Servings. Servings follow the number of days (ahead) or 1 (fresh) until changed by hand. The `planItemProblem` text shows in the sheet and blocks Add.
- Saving a plan with an unfinished run asks 'Also update the days ahead?' (**Update** / **Only the plan**) → `updateAhead`.
- Apply sheet: start week (this week and the next 8), Once / 'Repeat until I stop'. When `applyEffect` is not empty it asks first, naming the plan replaced and, if so, 'Meals you have already made food for will be removed.'

- [ ] **Step 1: Widget test** at 412×915 with today overridden to Sunday 3 Jan 2027 and a recipe 'Biscoff oats': open from home, New plan, name it, add oats for breakfast eaten Mon, Wed, Fri and made Sun, see servings 3, save, see it listed as '1 week · 1 meal', apply once; the DAO's schedule has one make on 3 Jan with three meals. A second test edits the running plan and checks both answers to the question.
- [ ] **Step 2:** `flutter test test/ui/meal_plan_flow_test.dart` → fails. **Step 3:** Implement. **Step 4:** Passes.
- [ ] **Step 5:** Commit "Add meal plan editor and apply".

### Task 6: Schedule tab

**Files:** Modify `lib/ui/meal_plan_screen.dart`, `lib/domain/meal_plan.dart`; Test `test/ui/meal_plan_flow_test.dart`

- The first tab, and the one opened by default. Opening it calls `ensureLaid(today)`.
- Header per run: name and 'until 9 Jan' or 'repeats', or 'starts 10 Jan' when lined up, with **Stop** (asks first).
- Starts at today, scrolls up into past days that have entries and down to the last laid day (`CustomScrollView` with a `center` key). Empty days read 'Nothing planned'. Today is marked.
- MAKE line: checkbox, recipe, `×3`, 'for Mon, Wed, Fri', and a menu: Move, Change servings, Swap recipe. EAT line: meal, recipe, 'make Sun' or 'made Sun' (nothing when made the same day), and a menu: Move, Swap recipe, Skip. Dates more than 6 days away show as '12 Jan' instead of a weekday.
- Tapping a line opens `/recipe/:id`. Refusals show through `guarded`.
- With no plan applied: 'No plan running.' and a button to the Plans tab.

- [ ] **Step 1: Widget tests.** After applying: today shows 'Biscoff oats', '×3', 'for Mon, Wed, Fri'; Monday shows 'make Sun'; ticking changes it to 'made Sun'; skipping Wednesday on an unticked make gives '×2' and 'for Mon, Fri'; tapping opens the recipe; Stop returns the empty text. A 60-character recipe name at 412 px and text scale 1.5 raises no overflow.
- [ ] **Step 2:** `flutter test test/ui/meal_plan_flow_test.dart` → fails. **Step 3:** Implement. **Step 4:** Passes.
- [ ] **Step 5:** Commit "Add meal schedule".

### Task 7: README and final check

- [ ] **Step 1:** README: a **Meal plan** entry under Features, the new tables and `PlanDao` in the structure table.
- [ ] **Step 2:** `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze` and `flutter test` → clean, all pass.
- [ ] **Step 3:** Save screenshots with `SCREENSHOT_DIR` (light and dark) of both tabs and the editor, look at them and fix what is off.
- [ ] **Step 4:** Commit "Document meal planning", push, update the pull request description.
