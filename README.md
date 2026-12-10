# Crumb Trail

An offline-first Android app (Flutter + SQLite) for developing recipes over time. Every
change is a new version, experiments live on branches, and variations inherit from a parent
recipe. When the parent moves on, a variation is flagged **Behind**, and you choose when to
take the change.

## Running

Requires Flutter 3.44.9 (Dart 3.12.2) or later on the 3.x line.

```sh
flutter pub get
flutter run            # on an Android device or emulator
flutter test           # resolver, DAO, backup and UI flow tests
dart run build_runner build   # after changing tables or DAOs (generated files are committed)
```

## Signing

Release APKs must be signed with the app's permanent key, or Android refuses to
install them over the copy on the phone. The key is **not in git**. Keep
`crumb-trail.jks` somewhere safe: if it's lost, the next APK can only be installed
after uninstalling, which deletes the app's data unless you exported a backup first.

To build a release, put the keystore at `android/crumb-trail.jks` and create
`android/key.properties` (also ignored by git):

```
storeFile=crumb-trail.jks
storePassword=android
keyAlias=androiddebugkey
keyPassword=android
```

Or set `CRUMB_KEYSTORE` (path relative to `android/`), `CRUMB_KEYSTORE_PASSWORD`,
`CRUMB_KEY_ALIAS` and `CRUMB_KEY_PASSWORD`. A release build without a key stops
with an error instead of signing with a different one; debug builds don't need it.

The key is the one the first APKs were signed with (SHA-256
`12:E8:44:03:…:3A:D2:10`), kept so updates install over them. Its certificate is
named "Android Debug", which is fine for installing it yourself but not accepted
by the Play Store.

## Layout

| Layer  | Where | What |
|--------|-------|------|
| Domain | `lib/domain/` | Pure Dart, no Flutter: `models.dart`, `resolver.dart` (`ChainBuilder`, `Resolver`), `version_diff.dart`, `recipe_parser.dart`, `import_builder.dart`, `step_text.dart` |
| Data   | `lib/data/` | Drift tables (the eight tables of the design) and DAOs: `RecipeDao`, `VersionDao`, `BakeDao` |
| State  | `lib/state/` | Riverpod providers. Each write bumps `dbRevisionProvider`, so read providers refetch. |
| UI     | `lib/ui/` | Recipe tree, detail, editor, branches & history, compare, bake log, accept update, settings |
| Backup | `lib/backup/` | Zip export (`VACUUM INTO` + photos + manifest), validated import |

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
  database, so the schema stays at eight tables and an import doesn't overwrite them.
- **`sqlite3_flutter_libs` is replaced by `drift_flutter`.** With `sqlite3` 3.x the old
  package is a no-op.
- **Android Auto Backup** includes only the database and settings (`res/xml/*backup*`).
  Photos are covered by the zip export.

## Pasting a recipe

Home → **Paste recipe** (or share text to the app, or a recipe's menu → **Paste new
version…**). `RecipeParser` (`lib/domain/recipe_parser.dart`) reads it offline:

- **Layout:** first line is the name, the next paragraph the description; `INGREDIENTS`,
  `STEPS`/`METHOD` and `NOTES` headers. Without headers, lines starting with an amount are
  ingredients and numbered lines are steps.
- **Amounts:** fractions (`½`, `1 1/2`), decimals, ranges (low end, with a warning).
  `kg`/`l`/`oz`/`lb`/cups convert to g or ml; `tsp`, `tbsp` and `pinch` are stored as
  written. Any other word stays in the name and the unit is `pcs`.
- **Sections:** a label in brackets that two or more lines share, e.g. `(oat base)`,
  becomes a section. Other bracketed text is a note.
- **Linked amounts:** where a step mentions an ingredient line, the step stores a link
  (`{{line:section|id|name}}`) instead of the number, so it always shows the current
  amount, including in variations. In the editor links show as `{Name}`.
- **NOTES** become the version message.

Everything is shown for review before saving. Pasting into an existing recipe saves the
next version; on a variation it's saved as overrides of the parent, as percentages or
fixed amounts. Schema version 2 adds `recipe.description`.

## Not yet built (per the design's milestone 8)

Bake photos (`bake_photo` table, `image_picker`) and batch-relative amounts. The backup
already includes a `photos/` folder if one exists.
