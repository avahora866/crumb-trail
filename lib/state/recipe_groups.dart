import '../data/daos/recipe_dao.dart';
import '../domain/category.dart';

/// One headed section of the home screen.
class RecipeGroup {
  final String title;
  final List<RecipeNode> nodes;
  const RecipeGroup(this.title, this.nodes);
}

/// Masters by category in [RecipeCategory] order, then 'Uncategorised'.
/// Empty groups are left out.
List<RecipeGroup> groupByCategory(List<RecipeNode> masters) {
  final by = <RecipeCategory?, List<RecipeNode>>{};
  for (final n in masters) {
    by.putIfAbsent(RecipeCategory.fromKey(n.recipe.category), () => []).add(n);
  }
  return [
    for (final c in RecipeCategory.values)
      if (by[c] != null) RecipeGroup(c.label, by[c]!),
    if (by[null] != null) RecipeGroup('Uncategorised', by[null]!),
  ];
}

/// Masters by tag, tags A–Z, then 'Untagged'. A master with several tags is
/// in each of their groups.
List<RecipeGroup> groupByTag(List<RecipeNode> masters) {
  final by = <String, List<RecipeNode>>{};
  final untagged = <RecipeNode>[];
  for (final n in masters) {
    if (n.tags.isEmpty) untagged.add(n);
    for (final t in n.tags) {
      by.putIfAbsent(t, () => []).add(n);
    }
  }
  final tags = by.keys.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return [
    for (final t in tags) RecipeGroup(t, by[t]!),
    if (untagged.isNotEmpty) RecipeGroup('Untagged', untagged),
  ];
}
