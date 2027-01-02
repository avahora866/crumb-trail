# Recipe Source Link Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Main recipes keep and show a link to where the idea came from.

**Architecture:** A nullable column on `recipe`, written through `RecipeDao`.
The idea link's clean-up rule and tappable widget are shared with recipes.

**Tech Stack:** Flutter, Drift, Riverpod, url_launcher (all already used)

**Spec:** docs/superpowers/specs/2027-01-02-recipe-source-link-design.md

## Review Focus
- Databases from every older schema still open (migration tests).
- Saving a recipe whose idea was deleted meanwhile still works.
- A variation never shows or stores a link.
- A bare address ("instagram.com/p/x") still opens; blank clears.

### Task 1: Store the link
**Files:** `lib/data/link.dart` (new), `tables.dart`, `database.dart`,
`daos/recipe_dao.dart`, `daos/idea_dao.dart`; tests `test/data/`.

**Produces:** `String? cleanLink(String?)`;
`createMaster(..., String? sourceLink)`;
`Future<void> setSourceLink(int id, String? link)` (StateError on a variation);
`RecipeRow.sourceLink`.

- [x] Failing DAO and schema 8 → 9 migration tests
- [x] Implement, regenerate Drift code, tests pass

### Task 2: Carry it over, show it, edit it
**Files:** `lib/ui/widgets.dart` (`IdeaLink` moves here as `WebLink`),
`ideas_screen.dart`, `editor_screen.dart`, `recipe_detail_screen.dart`,
`README.md`; test `test/ui/source_link_flow_test.dart`.

- [x] Failing flow tests: idea → recipe keeps the link; add and clear from the
  menu; nothing on a variation
- [x] Implement, full suite and analyzer pass
