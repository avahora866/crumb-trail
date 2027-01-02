# Recipe source link — design

Approved in conversation, 2027-01-02.

## Intent
A main recipe remembers where the idea came from (e.g. an Instagram post), so
the original can be opened again. Today a meal idea's link is deleted with the
idea when its recipe is saved.

## Design
- **Schema 9:** `recipe.source_link`, nullable text, set on masters only.
  Backups carry it (whole-DB export); older databases migrate.
- Starting a recipe from a meal idea copies the idea's link when it is saved.
- The recipe page shows the link under the description (site name, tap to
  open). Nothing is shown without a link, or on a variation.
- ⋮ → **Edit source link** on a master adds, changes or (left empty) clears it.
  Variations don't have the item.
- Links are cleaned as on meal ideas: trimmed, `https://` added if missing.
- Editing the link does not create a version.

## Non-goals
- Changing what sharing a post into the app does (it opens the paste screen).
- Reading the recipe from the linked page.

## Approaches
1. **A field on the recipe (picked).** Tappable, and separate from the text.
2. In the description: no schema change, but not tappable and clutters it.
3. Keep the idea and point to it: leaves finished ideas in the data.
