# Not tried: label and filter

**Why:** see at a glance which recipes have never been made, and narrow the list
to them when deciding what to cook.

**Approved behaviour**
- A recipe is *tried* once it or any variation below it has a logged bake
  (archived variations count). The bake log is the only source.
- Untried rows show a "Not tried" label: home list, variations sheet, search
  matches and Favourites.
- A "Not tried" chip, first in the chip row, toggles independently of the other
  chips and combines with them, search, sorting and grouping. Its count is the
  untried masters. Off at each app start.
- The filter works on rows: under All, untried variations of a tried master are
  not listed separately.
- The label replaces "Not cooked yet" in the Recently cooked sort.

**Approaches**
- *Independent toggle on the bake log* (picked): allows "untried desserts"; no
  new data.
- *Another single-choice chip*: simpler, but can't combine with a category.
- *Separate "Mark as tried" flag*: only needed if many bakes were never logged;
  they weren't.

**Non-goals:** schema changes, a manual tried flag, changes to the recipe page.
