# Recipe categories and tags — design

## Intent
Find recipes faster as the collection grows ("what breakfasts do I have?",
"everything with rice") by giving each recipe family a category and tags, and
letting the home screen group by either.

## Goals
- Each master recipe has one category: Breakfast, Lunch/Dinner, Dessert, Snack,
  Beverage (or none).
- Each master has any number of tags from a user-managed list (coffee, pasta, rice…).
- Home screen toggle **Category | Tag** groups the existing master cards.
- Category and tags show as badges on the card.

## Non-goals
- Per-variation category/tags. Variations share their master's (user's choice).
- Sharing tags with meal ideas: idea tags stay a separate list.
- Filtering/search beyond grouping.

## Approaches
1. **Shared on the master (picked).** Set once on the master; whole cards stay
   together in a group. Trade-off: a variation can't carry a tag its master lacks.
2. Per recipe. More precise, but variations land in groups without their master,
   so grouping turns into a flat list.

## Design
- **Schema 5:** `recipe.category` (nullable text, one of the five keys);
  `recipe_tag_name` (id, unique name) for the managed tag list; `recipe_tag`
  (recipe_id, tag_id) join, primary key both. Existing recipes start with none.
  Backups carry it (whole DB export) and import accepts schema 5.
- **Edit:** recipe menu → **Category & tags** (on a variation, it edits the
  master's, with a note saying so). Dialog: category choice chips (incl. "None"),
  tag filter chips, **New tag** chip. New tag matching an existing one
  case-insensitively reuses it.
- **Manage tags:** Settings → **Manage tags**: add, rename, delete. Delete
  removes the tag from all recipes (confirm first). Rename to an existing name
  is refused.
- **Home:** segmented toggle under the backup banner: Category | Tag.
  Category view: sections in the fixed order, then "Uncategorised". Tag view:
  one section per tag A–Z, then "Untagged"; a master with two tags appears in
  both. Empty sections hidden. Last view is remembered in `settings.json`.
- **Card badges:** category and tags as small badges on the master tile.

## Left to the builder
Widget layout details, DAO method names, test coverage shape.
