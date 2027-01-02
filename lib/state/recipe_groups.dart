import '../data/daos/recipe_dao.dart';
import '../domain/category.dart';
import 'settings.dart';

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

/// Whether [n] itself (not its variations) matches [query]: name,
/// description, category label or a tag, ignoring case and outer spaces.
bool nodeMatches(RecipeNode n, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  bool has(String? s) => s != null && s.toLowerCase().contains(q);
  return has(n.recipe.name) ||
      has(n.recipe.description) ||
      has(RecipeCategory.fromKey(n.recipe.category)?.label) ||
      n.tags.any(has);
}

bool _anyBelow(RecipeNode n, String query) =>
    n.children.any((c) => nodeMatches(c, query) || _anyBelow(c, query));

/// Masters that match [query] themselves or through any variation below
/// them. A blank query keeps them all.
List<RecipeNode> searchMasters(List<RecipeNode> masters, String query) {
  if (query.trim().isEmpty) return masters;
  return [
    for (final m in masters)
      if (nodeMatches(m, query) || _anyBelow(m, query)) m,
  ];
}

/// Variations below [n] that match [query] themselves, depth first. Empty
/// for a blank query. The home list shows them under their master.
List<RecipeNode> matchingVariations(RecipeNode n, String query) {
  if (query.trim().isEmpty) return const [];
  return [
    for (final v in n.descendants)
      if (nodeMatches(v, query)) v,
  ];
}

int _byName(RecipeNode a, RecipeNode b) =>
    a.recipe.name.toLowerCase().compareTo(b.recipe.name.toLowerCase());

/// Descending by [key], recipes without a value last, ties by name.
Comparator<RecipeNode> _descBy(int? Function(RecipeNode) key) => (a, b) {
  final x = key(a), y = key(b);
  if (x != y) {
    if (x == null) return 1;
    if (y == null) return -1;
    return y.compareTo(x);
  }
  return _byName(a, b);
};

/// A sorted copy of [list].
List<RecipeNode> sortMasters(List<RecipeNode> list, HomeSort sort) =>
    List.of(list)..sort(switch (sort) {
      HomeSort.az => _byName,
      HomeSort.recent => _descBy((n) => n.lastBakedAt),
      HomeSort.rating => _descBy((n) => n.lastRating),
    });

/// The chip selected on the home screen.
sealed class HomeFilter {
  const HomeFilter();
}

class AllFilter extends HomeFilter {
  const AllFilter();
  @override
  bool operator ==(Object other) => other is AllFilter;
  @override
  int get hashCode => 0;
}

class FavouritesFilter extends HomeFilter {
  const FavouritesFilter();
  @override
  bool operator ==(Object other) => other is FavouritesFilter;
  @override
  int get hashCode => 1;
}

/// One group (a category or tag) by its title.
class GroupFilter extends HomeFilter {
  final String title;
  const GroupFilter(this.title);
  @override
  bool operator ==(Object other) =>
      other is GroupFilter && other.title == title;
  @override
  int get hashCode => title.hashCode;
}

/// Every starred recipe, masters and variations, depth first.
List<RecipeNode> favouriteNodes(List<RecipeNode> masters) => [
  for (final m in masters)
    for (final n in m.selfAndBelow)
      if (n.favourite) n,
];

/// The rows [filter] keeps: all masters, every starred recipe (a starred
/// variation is a row of its own), or one group's masters.
List<RecipeNode> applyFilter(
  List<RecipeGroup> groups,
  List<RecipeNode> masters,
  HomeFilter filter,
) => switch (filter) {
  AllFilter() => masters,
  FavouritesFilter() => favouriteNodes(masters),
  GroupFilter(:final title) =>
    groups.where((g) => g.title == title).firstOrNull?.nodes ?? const [],
};

/// The rows of [nodes] never baked. Used on top of any [HomeFilter].
List<RecipeNode> untriedOnly(List<RecipeNode> nodes) => [
  for (final n in nodes)
    if (!n.tried) n,
];
