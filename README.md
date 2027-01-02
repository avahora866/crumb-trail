# Crumb Trail

An offline-first Android app (Flutter + SQLite) for developing recipes over time. Every
change is a new version, experiments live on branches, and variations inherit from a parent
recipe. When the parent moves on, a variation is flagged **Behind**, and you choose when to
take the change.

It is for home cooks and bakers who tweak the same recipes again and again and want to
know exactly what they changed, what they made, and how it turned out. Everything stays
on the phone: there is no account and no server.

## Features

- **Recipe list.** The home screen shows one compact row per master recipe: its
  initial in its category's colour, version, last rating, calories and protein, and a
  star. A recipe with variations has a small pill on its row with how many (and a
  red dot if any are Behind); tapping it opens a sheet listing every variation
  (variations of variations indented) with what it changes from its parent
  (`Sugar −20%, +Walnuts, 1 step changed`, or `Same as Brownie`), version, rating,
  nutrition, a Behind badge and its own star. Recipes can be archived (hidden unless you
  choose ⋮ → **Show archived**) or deleted, but only if they have no variations and
  no bakes.
- **Search and favourites.** The search bar finds recipes by name, variation name,
  description, category or tag; a match on a variation shows its master with the
  matching variations listed under it. Star a recipe or a variation (on its row or its page) to add
  it to **Favourites**; the Favourites chip at the top shows only those, with each
  starred variation as a row of its own ("Variation of Brownie: …"). Other chips show
  one category or tag. A recipe with no logged bake (of it or any variation) has a
  **Not tried** label; the **Not tried** chip shows only those and combines with the
  other chips and search. **View** groups the list by category or tag and sorts it A–Z,
  by recently cooked (latest bake of the recipe or any variation) or by top rating;
  the choice is remembered.
- **Recipe page.** Category and tags, name, description, then chips for the branch
  (tap to switch), last rating, calories and protein. **Start cooking** is the main
  button; I made this, Edit, Variation, Bake log and History sit in a row below it.
  An **Ingredients | Method | Variations (n)** switch shows one part at a time; the
  Variations tab lists every variation below the recipe, nested, with what each
  changes, and a button for a new one. A variation's page links back to its parent
  ("Variation of Brownie ›"). **Preview with…** is in the ⋮ menu of a variation.
- **Versions.** Saving an edit never changes old data: it writes a new version (v1, v2…)
  with an optional message. The editor suggests one from the changes, e.g.
  `Sugar 200 g → 250 g, +Vanilla`.
- **Variations that inherit.** A variation stores only its differences from the parent:
  *adjust* by a percentage (follows the parent), *set* a fixed amount (stops following),
  *replace* an ingredient, *remove* it, or *add* a new one. Method steps can be reworded,
  removed or inserted. The editor shows inherited lines in grey and tags each line
  (`inherited`, `adjusted −20%`, `fixed`, `added`, `replaced`).
- **Ingredient sections.** The same ingredient can be in several sections (e.g. sugar in
  the batter and in the topping); they are separate lines.
- **Linked amounts in steps.** Writing `{Butter}` in a step links it to that ingredient
  line, so the step always shows the current amount, including in variations that adjust
  or replace it.
- **Branches.** Start a test branch from any version, save versions on it, then
  **promote** it to main or **abandon** it. Test branches never affect variations until
  promoted. Any old version can be **restored** onto a branch as a new version.
- **Behind and accept update.** When a parent's main branch moves on, its variations show
  `Behind Brownie v7 → v9`. The review screen shows the result side by side and lists
  overrides that need a decision: orphaned ones (the parent no longer has what they
  target), fixed amounts the parent changed, and steps both sides reworded.
- **Reject an update.** **Reject** (on the Behind card or the review screen) keeps the
  variation on the parent version it's built on and stops showing it as Behind. Nothing
  is written to its history. When the parent's main changes again it is Behind again
  (`Behind Brownie v7 → v10`). The Behind card goes away at once and a message offers
  **Undo** for a few seconds. Until the parent changes again, the variation's ⋮ menu
  has **Review rejected update**, where it can still be accepted.
- **Preview with a parent branch.** See what a variation would become if a parent's test
  branch were on main, without saving anything.
- **Bake log.** "I made this" records a rating (1–10, optional) and notes against the
  version you're viewing, and freezes the fully resolved recipe, so later changes never
  rewrite what a past rating refers to.
- **Compare.** Any two versions, two bakes, or a version and a preview, side by side with
  added, removed and changed lines highlighted. In the bake log, **Compare** shows a
  checkbox on each bake: tick two and tap **Compare these 2** (a long-press on a bake
  also starts it; **Cancel** leaves).
- **Cooking mode.** "Start cooking" opens a full-screen, step-by-step view that keeps
  the screen on: an ingredient checklist with scaling (½× to 3×), then one large step per
  page with the amounts it uses. Times in a step ("bake 25–30 minutes") get a one-tap
  timer; the next one up stays at the top and can be paused, with any others behind
  "+N more". Each timer is also started
  in the phone's Clock app (without leaving cooking mode), and Clock rings when it's
  up, with the app in the background or the screen locked. Android doesn't let other
  apps pause or stop a Clock timer, so cooking mode reminds you to do that in Clock.
  If no Clock app takes the timer, the app rings instead: it buzzes when the timer is
  up and shows a notification that rings until it's opened or swiped away (Android
  asks for notification permission the first time). The last page offers
  "I made this" to log the bake.
- **Calories and protein.** Each recipe can store calories (kcal) and protein (g) for
  one serving: recipe menu → **Edit calories & protein**. They show on the home row,
  at the top of the recipe page, and on the first page of cooking mode. Leave a field empty to
  clear it. Variations have their own values.
- **Source link.** A main recipe can keep a link to where the idea came from, such as
  an Instagram post: recipe menu → **Edit source link** (leave it empty to clear it).
  It shows under the description; tap it to open it. A recipe started from a meal idea
  gets the idea's link. Variations don't show it.
- **Categories and tags.** Each recipe family has one category (Breakfast,
  Lunch/Dinner, Meal prep breakfast, Meal prep lunch, Dessert, Snack, Beverage) and any
  number of tags you choose (Coffee, Pasta, Rice…): recipe menu → **Category & tags**.
  They are set on the master and shared by its variations; editing from a variation
  changes the master's. Add, rename and delete tags in Settings → **Manage tags**
  (deleting a tag takes it off every recipe). The home screen groups recipes by
  **Category** or **Tag** (View menu; a recipe with two tags shows under both, then
  *Uncategorised* / *Untagged*) and remembers your choice.
  Recipe tags are separate from meal idea tags.
- **Meal ideas.** Keep a list of dishes you want to try: the lightbulb on the home
  screen opens it. Each idea has a name, an optional link (tap it on the card
  to open it in the browser), optional notes (where you saw it, what to change) and tags. **Meal**, **Dessert**, **Meal prep breakfast** and **Meal prep lunch** are always
  offered, and you can add your own; a tag typed in another case joins the existing one.
  Tap a tag at the top to filter the list. **Start recipe** opens the editor with the
  idea's name; once that recipe is saved it keeps the idea's link and the idea leaves
  the list. Ideas are
  included in backups.
- **Meal plan.** The calendar on the home screen opens it. A **plan** is 1 to 4 weeks
  (Sunday to Saturday) of recipes, each with the days you eat it and when you make it:
  fresh each day, or ahead, e.g. made on Sunday for Monday, Wednesday and Friday.
  **Apply** copies a plan onto the calendar from a week you pick, once or repeating until
  you stop it. One plan runs at a time, and one more can be lined up to follow it. The
  **Schedule** lists what to make and what to eat each day; tick a make when it's done.
  **Add meal** on the Schedule puts a recipe on any dates, with or without a plan running;
  these are labelled **One-off** and stay until you skip them, whatever happens to the plan.
  Moving, swapping or skipping something there never changes the saved plan. Saving a
  change to the running plan asks whether to update the days ahead too. A recipe in a
  plan or on the schedule can be archived but not deleted. Plans are included in backups.
- **Daily meal plan notification.** Each morning with something planned, a notification
  says what to make and eat that day; tapping it opens the Schedule. Settings →
  **Daily meal plan** turns it off or changes the time (8:00 to start with). Android asks
  for notification permission the first time a plan is applied. The app hands the phone
  the days already on the schedule, so with a repeating plan open the app at least every
  four weeks to keep them coming.
- **Share to meal ideas.** Share a post from Instagram, TikTok or any other app and pick
  Crumb Trail: a new meal idea opens with the link filled in, and you give it a name.
  Any other shared text goes in the notes. The app doesn't open the link or read the post.
- **Paste a recipe.** Paste text from another app to create a recipe, or paste a
  new version of an existing one (see below).
- **Units.** Amounts are stored in grams, millilitres, pieces, teaspoons, tablespoons or
  pinches. Settings can show grams and millilitres as oz and fl oz.
- **Backup.** Export everything to one zip and share it; import a zip to replace all data.
  The home screen reminds you if you haven't exported for 30 days. Android Auto Backup
  also saves the database.

## Tech stack and structure

Flutter 3.44.9 (Dart 3.12.2), Android only. State is managed with Riverpod 3, storage is
SQLite through Drift, navigation uses go_router. Backups use `archive`, `file_picker` and
`share_plus`; timer notifications use `flutter_local_notifications`.

| Layer  | Where | What |
|--------|-------|------|
| Domain | `lib/domain/` | Pure Dart, no Flutter: `models.dart`, `resolver.dart` (`ChainBuilder`, `Resolver`), `version_diff.dart`, `recipe_parser.dart`, `step_timers.dart`, `import_builder.dart`, `step_text.dart`, `shared_idea.dart`, `meal_plan.dart` (lays a plan onto dates) |
| Data   | `lib/data/` | Drift tables (the eight tables of the design, plus `idea`, `idea_tag`, `recipe_tag_name`, `recipe_tag`, and six for meal plans: `meal_plan`, `plan_item`, `plan_item_day`, `plan_run`, `schedule_make`, `schedule_eat`), DAOs (`RecipeDao`, `VersionDao`, `BakeDao`, `IdeaDao`, `TagDao`, `PlanDao`) and `recipe_import.dart`, which saves a pasted recipe |
| State  | `lib/state/` | Riverpod providers. Each write bumps `dbRevisionProvider`, so read providers refetch. App settings are in `settings.dart`. |
| UI     | `lib/ui/` | Recipe list (search, favourites), detail, editor, branches & history, compare, bake log, accept update, paste, meal ideas, meal plan, settings |
| Backup | `lib/backup/` | Zip export (`VACUUM INTO` + photos + manifest), validated import |

Android code (`android/`) adds the share-to-app intent (`MainActivity.kt`) and the Auto
Backup rules. `tool/generate_icon.py` renders the launcher icon PNGs (needs Pillow).

## Running

Requires Flutter 3.44.9 (Dart 3.12.2) or later on the 3.x line, and the Android SDK to
build or run the app.

```sh
flutter pub get
flutter run            # on an Android device or emulator
dart run build_runner build   # after changing tables or DAOs (generated files are committed)
```

There is nothing to configure for debug builds. The app keeps its database
(`crumb_trail.sqlite`) and `settings.json` in the app's documents folder.

## Tests

```sh
flutter analyze
flutter test           # resolver, parser, DAO, import, backup, settings, ideas, tags, meal plan, home and UI flow tests
```

Widget tests run headless. Set `SCREENSHOT_DIR` to a folder to have `app_flow_test.dart`,
`import_flow_test.dart`, `labels_flow_test.dart`, `home_flow_test.dart`,
`meal_plan_flow_test.dart` and `detail_flow_test.dart` save a PNG of each screen; they load the Material fonts from
`$FLUTTER_ROOT/bin/cache/artifacts/material_fonts`.

## Signing

Release APKs must be signed with the app's permanent key, or Android refuses to
install them over the copy on the phone. The key is **not in git**. Keep
`crumb-trail.jks` somewhere safe: if it's lost, the next APK can only be installed
after uninstalling, which deletes the app's data unless you exported a backup first.

To build a release (`flutter build apk --release`), put the keystore at
`android/crumb-trail.jks` and create `android/key.properties` (also ignored by git):

```
storeFile=crumb-trail.jks
storePassword=<keystore password>
keyAlias=<key alias>
keyPassword=<key password>
```

Or set these environment variables instead:

| Variable | Meaning |
|----------|---------|
| `CRUMB_KEYSTORE` | Keystore path, relative to `android/` |
| `CRUMB_KEYSTORE_PASSWORD` | Keystore password |
| `CRUMB_KEY_ALIAS` | Key alias |
| `CRUMB_KEY_PASSWORD` | Key password |

A release build without a key stops with an error instead of signing with a different
one; debug builds don't need it.

The key is the one the first APKs were signed with (SHA-256
`12:E8:44:03:…:3A:D2:10`), kept so updates install over them. Its certificate is
named "Android Debug", which is fine for installing it yourself but not accepted
by the Play Store.

## Design decisions made while implementing

- **Promote and restore keep the main branch's parent link.** If a variation's test branch
  was forked before main accepted a parent update, copying the branch's `based_on_version_id`
  would quietly undo that accept. The new main version copies the branch's lines and steps
  but stays built on the parent version main already uses.
- **Replace keeps the line's position.** The pseudocode removes and re-inserts the map
  entry, which would move a replaced ingredient to the end of the list.
- **An `add` whose ingredient the parent now also has** wins in place and raises a
  `shadowedAdd` warning. Without the warning the overlap would go unnoticed.
- **A new master is created on its first save**, so it never starts with an empty v1.
- **Settings** (units shown, last export date) live in `settings.json` next to the
  database, so they stay out of the schema and an import doesn't overwrite them.
- **`sqlite3_flutter_libs` is replaced by `drift_flutter`.** With `sqlite3` 3.x the old
  package is a no-op.
- **Android Auto Backup** includes only the database and settings (`res/xml/*backup*`).
  Photos are covered by the zip export.
- **Import replaces the database atomically.** The backup is copied next to the live file
  and renamed over it, so a failed copy leaves the current data in place.

## Pasting a recipe

Home → **Paste recipe** (or a recipe's menu → **Paste new
version…**). `RecipeParser` (`lib/domain/recipe_parser.dart`) reads it offline:

- **Layout:** first line is the name, the next paragraph the description; `INGREDIENTS`,
  `STEPS`/`METHOD` and `NOTES` headers. Without headers, lines starting with an amount are
  ingredients and numbered lines are steps.
- **Amounts:** fractions (`½`, `1 1/2`), decimals, ranges (low end, with a warning). A
  comma before a group of three digits separates thousands (`1,000` is 1000); any other
  comma is a decimal point (`1,5` is 1.5).
  `kg`/`l`/`oz`/`lb`/cups convert to g or ml; `tsp`, `tbsp` and `pinch` are stored as
  written. Any other word stays in the name and the unit is `pcs`.
- **Sections:** a label in brackets that two or more lines share, e.g. `(oat base)`,
  becomes a section, as does a `For the topping:` line. Other bracketed text is a note.
- **Linked amounts:** where a step mentions an ingredient line, the step stores a link
  (`{{line:section|id|name}}`) instead of the number, so it always shows the current
  amount, including in variations. In the editor links show as `{Name}`.
- **Nutrition:** calories and protein anywhere in the description or notes
  (`Per serving: 420 kcal, 32 g protein`, `Calories: 420`, `Protein: 32g`) fill the
  recipe's calories and protein. A line with nothing else is dropped from the text.
  Pasting a new version changes only the values the text states.
- **NOTES** become the version message.

Everything is shown for review before saving. Pasting into an existing recipe saves the
next version; on a variation it's saved as overrides of the parent, as percentages or
fixed amounts. Schema version 2 adds `recipe.description`; version 3 adds `recipe.calories` and
`recipe.protein`; version 4 adds the `idea` and `idea_tag` tables; version 5 adds
`recipe.category` and the `recipe_tag_name` and `recipe_tag` tables; version 6 adds `idea.link`; version 7 adds `recipe.favourite`; version 8 adds
`recipe.rejected_parent_version_id`.

## Known limitations

- **Not yet built** (per the design's milestone 8): bake photos (`bake_photo` table,
  `image_picker`) and batch-relative amounts. The backup already includes a `photos/`
  folder if one exists.
- **Android only.** There is no iOS, web or desktop project.
- **Archiving a recipe hides its variations too** in the tree, even ones that are not
  archived, until you show archived recipes.
- **Pasting a new version of a variation** stores changed ingredients as overrides keyed
  by ingredient and section, so a reordered ingredient list keeps the parent's order.
- **Ingredients cannot be renamed or merged** from the app, and unused ones stay in the
  catalogue.
- The release key's certificate is a debug certificate, so the APK can't go on the Play
  Store (see Signing).
