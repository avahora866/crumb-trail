import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/daos/recipe_dao.dart';
import '../state/providers.dart';
import 'widgets.dart';

/// Recipe tree: masters as top-level cards, variations nested under them.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            tooltip: 'Paste recipe',
            icon: const Icon(Icons.content_paste),
            onPressed: () => context.push('/import'),
          ),
          IconButton(
            tooltip: showArchived ? 'Hide archived' : 'Show archived',
            icon: Icon(
              showArchived ? Icons.inventory_2 : Icons.inventory_2_outlined,
            ),
            onPressed: () => ref.read(showArchivedProvider.notifier).toggle(),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _newMaster(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('New recipe'),
      ),
      body: AsyncBody(
        value: tree,
        builder: (nodes) {
          if (nodes.isEmpty) {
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
          final overdue =
              settings != null && settings.exportOverdue(DateTime.now());
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            children: [
              if (overdue)
                Card(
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
              for (final n in nodes) _MasterCard(node: n),
            ],
          );
        },
      ),
    );
  }

  Future<void> _newMaster(BuildContext context, WidgetRef ref) async {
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

class _MasterCard extends StatelessWidget {
  const _MasterCard({required this.node});
  final RecipeNode node;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _NodeTile(node: node, isMaster: true),
          ..._flatten(node.children),
        ],
      ),
    );
  }

  List<Widget> _flatten(List<RecipeNode> children) => [
    for (final c in children) ...[
      _NodeTile(node: c, isMaster: false),
      ..._flatten(c.children),
    ],
  ];
}

class _NodeTile extends StatelessWidget {
  const _NodeTile({required this.node, required this.isMaster});
  final RecipeNode node;
  final bool isMaster;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => context.push('/recipe/${node.recipe.id}'),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16.0 + node.depth * 20,
          isMaster ? 14 : 8,
          16,
          isMaster ? 14 : 8,
        ),
        child: Row(
          children: [
            if (!isMaster)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Icon(
                  Icons.subdirectory_arrow_right,
                  size: 18,
                  color: theme.colorScheme.outline,
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    node.recipe.name +
                        (node.recipe.archived ? ' (archived)' : ''),
                    style: isMaster
                        ? theme.textTheme.titleMedium
                        : theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (node.headNumber != null)
                        Text(
                          'v${node.headNumber}',
                          style: theme.textTheme.bodySmall,
                        ),
                      RatingChip(node.lastRating),
                      if (node.recipe.calories != null ||
                          node.recipe.protein != null)
                        NutritionLine(
                          calories: node.recipe.calories,
                          protein: node.recipe.protein,
                          perServing: false,
                          style: theme.textTheme.bodySmall,
                        ),
                      if (node.behindLabel != null)
                        Badge2(node.behindLabel!, warning: true),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
