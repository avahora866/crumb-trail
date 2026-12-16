import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/daos/recipe_dao.dart';
import '../domain/category.dart';
import '../state/providers.dart';
import '../state/recipe_groups.dart';
import '../state/settings.dart';
import 'format.dart';
import 'widgets.dart';

/// Recipe list: search, filter chips (favourites, groups), one compact row
/// per master with its variations folded underneath.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: ref.read(homeQueryProvider));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setQuery(String q) {
    ref.read(expandedRecipesProvider.notifier).forgetFolds();
    ref.read(homeQueryProvider.notifier).set(q);
  }

  @override
  Widget build(BuildContext context) {
    final tree = ref.watch(treeProvider);
    final showArchived = ref.watch(showArchivedProvider);
    final settings = ref.watch(settingsProvider).value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crumb Trail'),
        actions: [
          IconButton(
            tooltip: 'Meal ideas',
            icon: const Icon(Icons.lightbulb_outline),
            onPressed: () => context.push('/ideas'),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
          PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (v) {
              if (v == 'paste') context.push('/import');
              if (v == 'archived') {
                ref.read(showArchivedProvider.notifier).toggle();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'paste', child: Text('Paste recipe')),
              PopupMenuItem(
                value: 'archived',
                child: Text(showArchived ? 'Hide archived' : 'Show archived'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _newMaster(context),
        icon: const Icon(Icons.add),
        label: const Text('New recipe'),
      ),
      body: AsyncBody(
        value: tree,
        builder: (nodes) {
          if (nodes.isEmpty && !showArchived) return const _NoRecipes();
          return _RecipeList(
            nodes: nodes,
            settings: settings ?? const AppSettings(),
            search: _search,
            onQuery: _setQuery,
          );
        },
      ),
    );
  }

  Future<void> _newMaster(BuildContext context) async {
    final name = await promptText(
      context,
      title: 'New master recipe',
      label: 'Name',
      action: 'Create',
    );
    if (name == null || !context.mounted) return;
    context.push(Uri(path: '/new', queryParameters: {'name': name}).toString());
  }
}

class _NoRecipes extends StatelessWidget {
  const _NoRecipes();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'No recipes yet.\nCreate a master recipe, then build variations on it.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => context.push('/import'),
              icon: const Icon(Icons.content_paste),
              label: const Text('Paste a recipe'),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipeList extends ConsumerWidget {
  const _RecipeList({
    required this.nodes,
    required this.settings,
    required this.search,
    required this.onQuery,
  });

  final List<RecipeNode> nodes;
  final AppSettings settings;
  final TextEditingController search;
  final ValueChanged<String> onQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final query = ref.watch(homeQueryProvider);
    final choices = ref.watch(expandedRecipesProvider);
    final grouping = settings.homeGrouping;
    final sort = settings.homeSort;
    final groups = grouping == HomeGrouping.category
        ? groupByCategory(nodes)
        : groupByTag(nodes);
    final chosen = ref.watch(homeFilterProvider);
    final filter =
        chosen is GroupFilter && !groups.any((g) => g.title == chosen.title)
        ? const AllFilter()
        : chosen;
    final kept = searchMasters(applyFilter(groups, nodes, filter), query);
    final auto = autoExpanded(kept, query);
    bool isExpanded(int id) => choices[id] ?? auto.contains(id);
    final sectioned =
        filter is AllFilter && query.trim().isEmpty && sort == HomeSort.az;
    final favourites = nodes.where((n) => n.favourite).length;

    Widget row(RecipeNode n) =>
        _MasterRow(node: n, sort: sort, expanded: isExpanded(n.recipe.id));

    final overdue = settings.exportOverdue(DateTime.now());
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        if (overdue)
          Card(
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: ListTile(
              leading: const Icon(Icons.backup_outlined),
              title: Text(
                settings.lastExportAt == null
                    ? 'You have never exported a backup'
                    : 'Last backup is over 30 days old',
              ),
              subtitle: const Text(
                'Photos and recipes live only on this phone.',
              ),
              trailing: TextButton(
                onPressed: () => context.push('/settings'),
                child: const Text('Back up'),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SearchBar(
            controller: search,
            hintText: 'Search recipes, tags, variations',
            elevation: const WidgetStatePropertyAll(0),
            leading: const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Icon(Icons.search),
            ),
            trailing: [
              if (query.isNotEmpty)
                IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    search.clear();
                    onQuery('');
                  },
                ),
            ],
            onChanged: onQuery,
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _Chip(
                label: 'Favourites',
                count: favourites,
                icon: Icons.star,
                filter: const FavouritesFilter(),
                selected: filter,
              ),
              _Chip(
                label: 'All',
                count: nodes.length,
                filter: const AllFilter(),
                selected: filter,
              ),
              for (final g in groups)
                _Chip(
                  label: g.title,
                  count: g.nodes.length,
                  filter: GroupFilter(g.title),
                  selected: filter,
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  kept.length == 1 ? '1 recipe' : '${kept.length} recipes',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              _ViewMenu(grouping: grouping, sort: sort),
            ],
          ),
        ),
        if (kept.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 40, 32, 0),
            child: Text(
              query.trim().isNotEmpty
                  ? 'No recipes match "${query.trim()}".'
                  : filter is FavouritesFilter
                  ? 'Tap the star on a recipe to add it here.'
                  : 'No recipes here.',
              textAlign: TextAlign.center,
            ),
          )
        else if (sectioned)
          for (final g in groups) ...[
            _SectionHeader(title: g.title, count: g.nodes.length),
            for (final n in sortMasters(g.nodes, HomeSort.az)) row(n),
          ]
        else
          for (final n in sortMasters(kept, sort)) row(n),
      ],
    );
  }
}

class _Chip extends ConsumerWidget {
  const _Chip({
    required this.label,
    required this.count,
    required this.filter,
    required this.selected,
    this.icon,
  });

  final String label;
  final int count;
  final HomeFilter filter;
  final HomeFilter selected;
  final IconData? icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = filter == selected;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: on,
        showCheckmark: false,
        avatar: icon == null ? null : Icon(icon, size: 18),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label),
            const SizedBox(width: 6),
            Opacity(opacity: 0.75, child: Text('$count')),
          ],
        ),
        onSelected: (_) => ref.read(homeFilterProvider.notifier).select(filter),
      ),
    );
  }
}

class _ViewMenu extends ConsumerWidget {
  const _ViewMenu({required this.grouping, required this.sort});
  final HomeGrouping grouping;
  final HomeSort sort;

  static const _sortLabels = {
    HomeSort.az: 'Sort A–Z',
    HomeSort.recent: 'Recently cooked',
    HomeSort.rating: 'Top rated',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    void change(AppSettings Function(AppSettings) f) =>
        ref.read(settingsProvider.notifier).change(f);
    return PopupMenuButton<Object>(
      tooltip: 'View',
      onSelected: (v) => switch (v) {
        HomeGrouping g => change((s) => s.copyWith(homeGrouping: g)),
        HomeSort s => change((x) => x.copyWith(homeSort: s)),
        _ => null,
      },
      itemBuilder: (_) => [
        CheckedPopupMenuItem(
          value: HomeGrouping.category,
          checked: grouping == HomeGrouping.category,
          child: const Text('Group by category'),
        ),
        CheckedPopupMenuItem(
          value: HomeGrouping.tag,
          checked: grouping == HomeGrouping.tag,
          child: const Text('Group by tag'),
        ),
        const PopupMenuDivider(),
        for (final s in HomeSort.values)
          CheckedPopupMenuItem(
            value: s,
            checked: sort == s,
            child: Text(_sortLabels[s]!),
          ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sort, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 6),
              Text(
                sort == HomeSort.az ? 'A–Z' : _sortLabels[sort]!,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          Text(
            '$count',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// "v3 · ★ 8" plus kcal/protein for masters.
String _meta(RecipeNode n, {bool nutrition = true, String? lead}) => [
  ?lead,
  if (n.headNumber != null) 'v${n.headNumber}',
  if (n.lastRating != null) '★ ${n.lastRating}',
  if (nutrition) ?formatNutrition(n.recipe.calories, n.recipe.protein),
].join(' · ');

/// "Cooked 3 days ago" for the Recently cooked sort.
String cookedLabel(int? bakedAt, DateTime now) {
  if (bakedAt == null) return 'Not cooked yet';
  final then = DateTime.fromMillisecondsSinceEpoch(bakedAt);
  final days = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(then.year, then.month, then.day)).inDays;
  if (days <= 0) return 'Cooked today';
  if (days == 1) return 'Cooked yesterday';
  return 'Cooked $days days ago';
}

/// Container colours for a category's initial circle.
(Color, Color) _categoryColors(BuildContext context, String? key) {
  final scheme = Theme.of(context).colorScheme;
  final seed = switch (RecipeCategory.fromKey(key)) {
    RecipeCategory.breakfast => const Color(0xFFF2B705),
    RecipeCategory.lunchDinner => const Color(0xFFE8743B),
    RecipeCategory.mealPrepBreakfast => const Color(0xFFA4B23A),
    RecipeCategory.mealPrepLunch => const Color(0xFF4CAF50),
    RecipeCategory.dessert => const Color(0xFFE05A8A),
    RecipeCategory.snack => const Color(0xFF7E62D6),
    RecipeCategory.beverage => const Color(0xFF2E8BC0),
    null => null,
  };
  if (seed == null) {
    return (scheme.surfaceContainerHighest, scheme.onSurfaceVariant);
  }
  final s = _schemes.putIfAbsent(
    (seed, scheme.brightness),
    () => ColorScheme.fromSeed(seedColor: seed, brightness: scheme.brightness),
  );
  return (s.primaryContainer, s.onPrimaryContainer);
}

final _schemes = <(Color, Brightness), ColorScheme>{};

List<RecipeNode> _descendants(RecipeNode n) => [
  for (final c in n.children) ...[c, ..._descendants(c)],
];

class _MasterRow extends ConsumerWidget {
  const _MasterRow({
    required this.node,
    required this.sort,
    required this.expanded,
  });

  final RecipeNode node;
  final HomeSort sort;
  final bool expanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final r = node.recipe;
    final (bg, fg) = _categoryColors(context, r.category);
    final variations = _descendants(node);
    final behind = variations.where((v) => v.behindLabel != null).length;
    final fav = node.favourite;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => context.push('/recipe/${r.id}'),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: bg,
                    foregroundColor: fg,
                    child: Text(
                      r.name.isEmpty ? '?' : r.name.characters.first,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.name + (r.archived ? ' (archived)' : ''),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge,
                        ),
                        Text(
                          _meta(
                            node,
                            lead: sort == HomeSort.recent
                                ? cookedLabel(node.lastBakedAt, DateTime.now())
                                : null,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: fav
                        ? 'Remove from favourites'
                        : 'Add to favourites',
                    icon: Icon(fav ? Icons.star : Icons.star_border),
                    color: fav ? theme.colorScheme.primary : null,
                    onPressed: () => guarded(
                      context,
                      () => ref
                          .read(databaseProvider)
                          .recipeDao
                          .setFavourite(r.id, !fav),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (variations.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(62, 0, 16, 6),
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: theme.colorScheme.onSurfaceVariant,
                ),
                onPressed: () => ref
                    .read(expandedRecipesProvider.notifier)
                    .toggle(r.id, shown: expanded),
                icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      variations.length == 1
                          ? '1 variation'
                          : '${variations.length} variations',
                    ),
                    if (behind > 0) ...[
                      const SizedBox(width: 8),
                      Badge2('$behind behind', warning: true),
                    ],
                  ],
                ),
              ),
            ),
          if (expanded && variations.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (final v in variations) _VariationRow(node: v)],
              ),
            ),
        ],
      ),
    );
  }
}

class _VariationRow extends StatelessWidget {
  const _VariationRow({required this.node});
  final RecipeNode node;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = node.recipe;
    return InkWell(
      onTap: () => context.push('/recipe/${r.id}'),
      child: Container(
        margin: EdgeInsets.only(left: 62.0 + (node.depth - 1) * 16),
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.fromLTRB(12, 6, 16, 6),
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: theme.colorScheme.outlineVariant, width: 2),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.name + (r.archived ? ' (archived)' : ''),
                    style: theme.textTheme.bodyMedium,
                  ),
                  Text(
                    _meta(node, nutrition: false),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (node.behindLabel != null)
              Badge2(node.behindLabel!, warning: true),
          ],
        ),
      ),
    );
  }
}
