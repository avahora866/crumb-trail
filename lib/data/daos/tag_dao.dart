import 'package:drift/drift.dart';

import '../../domain/category.dart';
import '../database.dart';

part 'tag_dao.g.dart';

/// Recipe categories and the user's recipe tags. Both live on the master and
/// its variations share them, so every method that takes a recipe id works
/// on that recipe's master.
@DriftAccessor(tables: [Recipes, RecipeTagNames, RecipeTags])
class TagDao extends DatabaseAccessor<AppDatabase> with _$TagDaoMixin {
  TagDao(super.attachedDatabase);

  /// Every tag, A–Z ignoring case.
  Future<List<RecipeTagNameRow>> allTags() async =>
      (await select(recipeTagNames).get())
        ..sort((a, b) => _byLower(a.name, b.name));

  /// Adds a tag, or returns the id of one with the same name ignoring case.
  Future<int> addTag(String name) => transaction(() async {
    final clean = _clean(name);
    final existing = await _byName(clean);
    if (existing != null) return existing.id;
    return into(
      recipeTagNames,
    ).insert(RecipeTagNamesCompanion.insert(name: clean));
  });

  /// Renames a tag. Refused if another tag already has [name] (ignoring case).
  Future<void> renameTag(int id, String name) => transaction(() async {
    final clean = _clean(name);
    final other = await _byName(clean);
    if (other != null && other.id != id) {
      throw StateError('There is already a tag called ${other.name}');
    }
    await (update(recipeTagNames)..where((t) => t.id.equals(id))).write(
      RecipeTagNamesCompanion(name: Value(clean)),
    );
  });

  /// Deletes a tag and takes it off every recipe.
  Future<void> deleteTag(int id) => transaction(() async {
    await (delete(recipeTags)..where((t) => t.tagId.equals(id))).go();
    await (delete(recipeTagNames)..where((t) => t.id.equals(id))).go();
  });

  /// The master at the top of [recipeId]'s family.
  Future<int> masterOf(int recipeId) async {
    var r = await attachedDatabase.recipeDao.recipe(recipeId);
    final seen = <int>{};
    while (r.parentRecipeId != null && seen.add(r.id)) {
      r = await attachedDatabase.recipeDao.recipe(r.parentRecipeId!);
    }
    return r.id;
  }

  /// The category and tags [recipeId] shares with its master.
  Future<(RecipeCategory?, List<RecipeTagNameRow>)> labelsFor(
    int recipeId,
  ) async {
    final master = await attachedDatabase.recipeDao.recipe(
      await masterOf(recipeId),
    );
    final q = select(recipeTagNames).join([
      innerJoin(recipeTags, recipeTags.tagId.equalsExp(recipeTagNames.id)),
    ])..where(recipeTags.recipeId.equals(master.id));
    final tags = await q.map((r) => r.readTable(recipeTagNames)).get()
      ..sort((a, b) => _byLower(a.name, b.name));
    return (RecipeCategory.fromKey(master.category), tags);
  }

  /// Sets the category and tags of [recipeId]'s master.
  Future<void> setLabels(
    int recipeId, {
    RecipeCategory? category,
    required List<int> tagIds,
  }) => transaction(() async {
    final master = await masterOf(recipeId);
    await (update(recipes)..where((r) => r.id.equals(master))).write(
      RecipesCompanion(category: Value(category?.name)),
    );
    await (delete(recipeTags)..where((t) => t.recipeId.equals(master))).go();
    await batch((b) {
      for (final id in tagIds.toSet()) {
        b.insert(
          recipeTags,
          RecipeTagsCompanion.insert(recipeId: master, tagId: id),
        );
      }
    });
  });

  /// Tag names per master recipe id, each list A–Z. Recipes with no tags are
  /// left out.
  Future<Map<int, List<String>>> tagNamesByRecipe() async {
    final q = select(recipeTags).join([
      innerJoin(recipeTagNames, recipeTagNames.id.equalsExp(recipeTags.tagId)),
    ]);
    final out = <int, List<String>>{};
    for (final row in await q.get()) {
      out
          .putIfAbsent(row.readTable(recipeTags).recipeId, () => [])
          .add(row.readTable(recipeTagNames).name);
    }
    for (final l in out.values) {
      l.sort(_byLower);
    }
    return out;
  }

  Future<RecipeTagNameRow?> _byName(String clean) =>
      (select(recipeTagNames)
            ..where((t) => t.name.lower().equals(clean.toLowerCase())))
          .getSingleOrNull();

  static String _clean(String name) {
    final c = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (c.isEmpty) throw ArgumentError('A tag needs a name');
    return c;
  }

  static int _byLower(String a, String b) =>
      a.toLowerCase().compareTo(b.toLowerCase());
}
