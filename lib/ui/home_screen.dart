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
            tooltip: 'Meal plan',
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: () => context.push('/plan'),
          ),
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
    final onlyUntried = ref.watch(untriedOnlyProvider);
    List<RecipeNode> narrow(List<RecipeNode> ns) =>
        onlyUntried ? untriedOnly(ns) : ns;
    final inFilter = applyFilter(groups, nodes, filter);
    final kept = searchMasters(narrow(inFilter), query);
    final sectioned =
        filter is AllFilter && query.trim().isEmpty && sort == HomeSort.az;
    final shownGroups = [
      for (final g in groups)
        if (narrow(g.nodes) case final shown when shown.isNotEmpty)
          RecipeGroup(g.title, shown),
    ];
    final favourites = favouriteNodes(nodes).length;

    Widget row(RecipeNode n) =>
        _MasterRow(node: n, sort: sort, matches: matchingVariations(n, query));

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
              _ChipBase(
                label: 'Not tried',
                count: untriedOnly(nodes).length,
                selected: onlyUntried,
                onSelected: ref.read(untriedOnlyProvider.notifier).toggle,
              ),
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
                  : onlyUntried && inFilter.isNotEmpty
                  ? "You've tried everything here."
                  : filter is FavouritesFilter
                  ? 'Tap the star on a recipe or variation to add it here.'
                  : 'No recipes here.',
              textAlign: TextAlign.center,
            ),
          )
        else if (sectioned)
          for (final g in shownGroups) ...[
            _SectionHeader(title: g.title, count: g.nodes.length),
            for (final n in sortMasters(g.nodes, HomeSort.az)) row(n),
          ]
        else
          for (final n in sortMasters(kept, sort)) row(n),
      ],
    );
  }
}

/// A chip that selects one [HomeFilter].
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
  Widget build(BuildContext context, WidgetRef ref) => _ChipBase(
    label: label,
    count: count,
    icon: icon,
    selected: filter == selected,
    onSelected: () => ref.read(homeFilterProvider.notifier).select(filter),
  );
}

/// A label with a count that can be on or off.
class _ChipBase extends StatelessWidget {
  const _ChipBase({
    required this.label,
    required this.count,
    required this.selected,
    required this.onSelected,
    this.icon,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: selected,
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
        onSelected: (_) => onSelected(),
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

/// "v3 · ★ 8 · 420 kcal · 32 g protein".
String _meta(RecipeNode n, {String? lead}) => [
  ?lead,
  if (n.headNumber != null) 'v${n.headNumber}',
  if (n.lastRating != null) '★ ${n.lastRating}',
  ?formatNutrition(n.recipe.calories, n.recipe.protein),
].join(' · ');

/// "Cooked 3 days ago" for the Recently cooked sort. Null if never cooked:
/// the row has a Not tried label instead.
String? cookedLabel(int? bakedAt, DateTime now) {
  if (bakedAt == null) return null;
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

/// A recipe's name, with a label after it if it was never baked.
class _NameLine extends StatelessWidget {
  const _NameLine({required this.node, this.style, this.maxLines});
  final RecipeNode node;
  final TextStyle? style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final r = node.recipe;
    return Row(
      children: [
        Flexible(
          child: Text(
            r.name + (r.archived ? ' (archived)' : ''),
            maxLines: maxLines,
            overflow: maxLines == null ? null : TextOverflow.ellipsis,
            style: style,
          ),
        ),
        if (!node.tried)
          const Padding(
            padding: EdgeInsets.only(left: 8),
            child: Badge2('Not tried', highlight: true),
          ),
      ],
    );
  }
}

/// A top-level row: a master, or a starred variation in Favourites. A pill
/// on the right counts its variations (red dot if any is Behind) and opens
/// them in a bottom sheet. Variations matching a search show underneath.
class _MasterRow extends ConsumerWidget {
  const _MasterRow({
    required this.node,
    required this.sort,
    this.matches = const [],
  });

  final RecipeNode node;
  final HomeSort sort;
  final List<RecipeNode> matches;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final r = node.recipe;
    final (bg, fg) = _categoryColors(context, node.familyCategory);
    final variations = node.descendants.toList();
    final behind = variations.where((v) => v.behindLabel != null).length;
    final units =
        ref.watch(settingsProvider).value?.unitSystem ?? UnitSystem.metric;
    final mutedSmall = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    child: node.isMaster
                        ? Text(
                            r.name.isEmpty ? '?' : r.name.characters.first,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          )
                        : const Icon(Icons.account_tree_outlined, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _NameLine(
                          node: node,
                          maxLines: 2,
                          style: theme.textTheme.bodyLarge,
                        ),
                        if (!node.isMaster)
                          Text(
                            'Variation of ${node.parentName}'
                            '${node.own == null ? '' : ': ${overrideSummaryText(node.own!, node.parentName ?? 'parent', units)}'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: mutedSmall,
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
                          style: mutedSmall,
                        ),
                      ],
                    ),
                  ),
                  if (node.behindLabel != null)
                    const Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: Badge2('Behind', warning: true),
                    ),
                  if (variations.isNotEmpty)
                    _VariationsPill(
                      count: variations.length,
                      behind: behind,
                      onPressed: () => showVariationsSheet(context, r.id),
                    ),
                  FavouriteStar(recipe: r),
                ],
              ),
            ),
          ),
          for (final v in matches)
            _SheetVariationRow(
              node: v,
              indent: 0,
              units: units,
              leftPadding: 70,
              showParent: v.depth - node.depth > 1,
            ),
        ],
      ),
    );
  }
}

/// "3 •": how many variations, with a red dot if any is Behind.
class _VariationsPill extends StatelessWidget {
  const _VariationsPill({
    required this.count,
    required this.behind,
    required this.onPressed,
  });

  final int count;
  final int behind;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label =
        '${count == 1 ? '1 variation' : '$count variations'}'
        '${behind > 0 ? ', $behind behind' : ''}';
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onPressed,
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            // 44 px touch target around the 32 px pill.
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Center(
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: ShapeDecoration(
                  color: scheme.surfaceContainerLow,
                  shape: StadiumBorder(
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.account_tree_outlined,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$count',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    if (behind > 0) ...[
                      const SizedBox(width: 5),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: scheme.error,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the variations of recipe [id] in a bottom sheet.
Future<void> showVariationsSheet(BuildContext context, int id) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _VariationsSheet(recipeId: id),
    );

/// Every variation below one recipe. Watches the tree so a star tapped here
/// shows at once.
class _VariationsSheet extends ConsumerWidget {
  const _VariationsSheet({required this.recipeId});
  final int recipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tree = ref.watch(treeProvider).value ?? const <RecipeNode>[];
    final units =
        ref.watch(settingsProvider).value?.unitSystem ?? UnitSystem.metric;
    RecipeNode? root;
    for (final m in tree) {
      for (final n in m.selfAndBelow) {
        if (n.recipe.id == recipeId) root = n;
      }
    }
    if (root == null) return const SizedBox(height: 120);
    final variations = root.descendants.toList();
    final behind = variations.where((v) => v.behindLabel != null).length;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      child: SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${root.recipe.name} variations',
                    style: theme.textTheme.titleLarge,
                  ),
                  Text(
                    [
                      variations.length == 1
                          ? '1 variation'
                          : '${variations.length} variations',
                      if (behind > 0) '$behind behind',
                    ].join(' · '),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            for (final v in variations)
              _SheetVariationRow(
                node: v,
                indent: v.depth - root.depth - 1,
                units: units,
                showParent: v.depth - root.depth > 1,
                divider: true,
              ),
          ],
        ),
      ),
    );
  }
}

/// One variation in the sheet (or under a master during a search): name,
/// what it changes, version · rating · nutrition, Behind badge, star.
class _SheetVariationRow extends StatelessWidget {
  const _SheetVariationRow({
    required this.node,
    required this.indent,
    required this.units,
    this.showParent = false,
    this.divider = false,
    this.leftPadding = 24,
  });

  final RecipeNode node;
  final int indent;
  final UnitSystem units;
  final bool showParent;
  final bool divider;
  final double leftPadding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = node.recipe;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final changes = [
      if (showParent) 'of ${node.parentName}',
      if (node.own != null)
        overrideSummaryText(node.own!, node.parentName ?? 'parent', units),
    ].join(' · ');
    final meta = [
      if (node.headNumber != null) 'v${node.headNumber}',
      if (node.lastRating != null) '★ ${node.lastRating}',
      ?formatNutrition(r.calories, r.protein),
    ].join(' · ');
    return DecoratedBox(
      decoration: BoxDecoration(
        border: divider
            ? Border(top: BorderSide(color: theme.colorScheme.outlineVariant))
            : null,
      ),
      child: InkWell(
        onTap: () {
          final router = GoRouter.of(context);
          if (divider) Navigator.of(context).pop();
          router.push('/recipe/${r.id}');
        },
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            leftPadding + indent * 16.0,
            divider ? 10 : 4,
            4,
            divider ? 10 : 4,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _NameLine(
                      node: node,
                      style: divider
                          ? theme.textTheme.bodyLarge
                          : theme.textTheme.bodyMedium,
                    ),
                    if (changes.isNotEmpty)
                      Text(
                        changes,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    if (meta.isNotEmpty) Text(meta, style: muted),
                    if (node.behindLabel != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Badge2(node.behindLabel!, warning: true),
                      ),
                  ],
                ),
              ),
              FavouriteStar(recipe: r),
            ],
          ),
        ),
      ),
    );
  }
}
