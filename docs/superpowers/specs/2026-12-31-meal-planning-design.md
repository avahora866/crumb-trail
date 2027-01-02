# Meal planning: design

Status: approved 2026-12-31.

## Intent
Plan what to eat on which day **and** what to make on which day, because one
cook can cover several days: prep breakfast on Sunday, eat it Monday,
Wednesday and Friday. Plans are saved, last from a week to a month, and are
applied to the calendar when wanted.

Assumed why (stated to the user, not contradicted): open the app on any day
and know what to cook and what is already made.

## Goals
- Each day shows what to eat and what to make.
- One make can feed several days.
- Several saved plans of 1, 2, 3 or 4 weeks, reusable.
- One plan runs at a time.
- One-off changes to the calendar leave the saved plan alone.

## Non-goals
Shopping lists, reminders, daily calorie totals, scaling recipes to the number
of servings (recipes do not record how many they make), meals that are not
recipes in the app.

## Anti-goals
- Having to enter the make list separately from the meals.
- A one-off swap silently changing a saved plan.

## Approaches
1. **Separate copy (picked by the user).** Applying a plan copies its meals
   onto dates. One-off changes are simple; improving the saved plan needs an
   explicit "Also update the days ahead?".
2. Linked. The calendar is worked out from the saved plan. Edits show at once,
   but each one-off change is an exception that later edits can clash with.

Also decided by the user: one plan at a time, not several layered.

## What the user sees

A calendar button on the home bar opens **Meal plan**, with two tabs.

    SCHEDULE                          PLANS
    Prep + dinners · until 16 Jan     Prep + dinners · 2 weeks  Running
    Sun 3 Jan                         Light week · 1 week       [Apply]
      MAKE  [ ] Biscoff oats ×3       + New plan
            for Mon, Wed, Fri
    Mon 4 Jan
      MAKE  [ ] Chilli ×1
      EAT   Breakfast  Biscoff oats (made Sun)
            Dinner     Chilli

### Plans tab
- Create, rename, edit, **Duplicate**, delete. Deleting a running plan leaves
  its schedule in place.
- A plan has a name and 1–4 weeks. A month is 4 weeks so weekdays line up.
  Weeks run Sunday to Saturday.
- Shortening a plan that has meals in the removed weeks asks first.

### Adding a meal to a plan
- **Recipe:** any recipe or variation, with search.
- **Meal:** breakfast, lunch, dinner or snack.
- **Eat on:** one or more days of the plan. In plans over one week, "Repeat
  every week" fills the same weekdays in each week.
- **Make:** *ahead*, on a chosen day no later than the first day eaten, or
  *fresh each day*, which gives one make per day. With "Repeat every week",
  each week gets its own make.
- **Servings:** starts at the number of days eaten; can be changed.
- A day may hold several recipes for one meal.

### Applying
- Pick a start week (this week or later) and **Once** or **Repeat until I
  stop**.
- Starting this week part-way through: days already gone are left out, and a
  make whose day has passed moves to today if meals from it remain.
- If another plan is running, the app names it and asks. That plan ends the
  day before the new one starts; past days stay. With a future start, the
  current plan runs until then. Only one plan can be lined up; applying
  another replaces it, after asking.
- Meals after the switch are removed even if their food was already made; the
  confirmation says so when that happens.

### Schedule tab
- Opens at today and scrolls back through past days and forward to the end of
  the plan. A repeating plan shows at least the next 4 weeks.
- Tap a make or a meal to open its recipe. Tick a make when done; meals from
  it then read "made Sun", and before that "make Sun". Ticking does not write
  to the bake log; "I made this" still does that.
- Meal menu: **Move** to another day, **Swap recipe**, **Skip**. Make menu:
  **Move**, **Change servings**, **Swap recipe** (changes all its meals).
- Skipping a meal takes one serving off an unticked make. An unticked make with no meals
  left is removed.
- Swapping one meal of a shared make gives that meal its own make, that day.
- A make cannot land after its first meal: the app refuses and says why.
- **Stop plan** removes today's and later days, after asking.

### Editing the running plan
Saving asks **"Also update the days ahead?"**. Yes rebuilds the schedule from
tomorrow and replaces one-off changes there; makes already ticked are kept. No
changes only the saved plan, though a repeating schedule uses the edited plan
for weeks not laid out yet.

### Recipes
- The schedule opens the recipe's current main version.
- A recipe used in a saved plan or on the schedule cannot be deleted, only
  archived, as already happens for recipes with bakes.

## Constraints
- Offline, in the existing database: a new schema version whose migration only
  adds tables. Existing data is untouched. Backups include plans because they
  copy the whole database; older backups still import and migrate.
- Dates are calendar days with no time or time zone, so clock changes cannot
  shift a meal.
- Laying a plan onto dates is pure logic without UI or database, so it can be
  tested directly.

## Tests that must exist
- Sunday make feeding Mon/Wed/Fri lands on the right dates.
- 1- and 4-week plans; once and repeating, including across a year end.
- Applying mid-week; switching plans; lining one up; stopping.
- Move, swap and skip leave the saved plan unchanged and fix the servings.
- "Update the days ahead", both answers, with a ticked make.
- Migration from schema 8; backup round trip; recipe delete refusal.
- UI flow: create a plan, apply it, tick a make.

## Left to the builder
Table layout, file split, exact wording and spacing, following the existing
Drift, Riverpod and go_router patterns. README gets a Meal plan section.

## Addition, 2027-01-02: one-off meals (approved)
**Add meal** on the Schedule puts a recipe on real dates, fresh or made ahead, with
or without a plan running. It never changes a saved plan, does not repeat, and is
left alone by stopping, switching and updating plans; skipping it removes it. It is
labelled "One-off" on both its make and meals (planned ones are unmarked) and otherwise behaves like a planned meal, notification included.
If the plan already has that meal, both show. Stored as a make with no run
(`run_id` NULL). Merged with main as schema 11.
