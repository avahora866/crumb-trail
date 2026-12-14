import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../state/providers.dart';
import 'bake_screens.dart';
import 'tags_screen.dart';
import 'widgets.dart';

/// The resolved recipe for the current main head (or the selected branch).
class RecipeDetailScreen extends ConsumerWidget {
  const RecipeDetailScreen({super.key, required this.recipeId});
  final int recipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(recipeViewProvider(recipeId));
    return Scaffold(
      appBar: AppBar(
        title: Text(view.value?.recipe.name ?? ''),
        actions: [if (view.value != null) _Menu(view: view.value!)],
      ),
      body: AsyncBody(
        value: view,
        builder: (v) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _Header(view: v),
            const SizedBox(height: 12),
            _Actions(view: v),
            const Divider(height: 32),
            ResolvedRecipeView(resolved: v.resolved),
          ],
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.view});
  final RecipeView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final v = view;
    final selectable = v.branches
        .where((b) => b.status == 'active' || b.id == v.branch.id)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if ((v.recipe.description ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              v.recipe.description!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        if (v.recipe.calories != null || v.recipe.protein != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: NutritionLine(
              calories: v.recipe.calories,
              protein: v.recipe.protein,
            ),
          ),
        if (v.recipe.archived)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Badge2('Archived'),
          ),
        Row(
          children: [
            const Icon(Icons.call_split, size: 18),
            const SizedBox(width: 6),
            DropdownButton<int>(
              value: v.branch.id,
              underline: const SizedBox.shrink(),
              items: [
                for (final b in selectable)
                  DropdownMenuItem(
                    value: b.id,
                    child: Text(
                      b.status == 'active' ? b.name : '${b.name} (${b.status})',
                    ),
                  ),
              ],
              onChanged: (id) {
                ref
                    .read(selectedBranchProvider(v.recipe.id).notifier)
                    .select(id == v.recipe.mainBranchId ? null : id);
              },
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'v${v.head.number}${v.head.message == null ? '' : ' · ${v.head.message}'}',
                style: theme.textTheme.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        if (!v.isMaster)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              v.resolved.chain.map((c) => c.label).join(' → '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        if (!v.onMain)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Viewing a test branch. It never affects variations until promoted.',
              style: theme.textTheme.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        if (v.behind != null)
          Card(
            color: theme.colorScheme.tertiaryContainer,
            margin: const EdgeInsets.only(top: 12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.update),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          v.behind!.label,
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${v.recipe.name} still resolves against the old version until you accept.',
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () =>
                          context.push('/recipe/${v.recipe.id}/accept'),
                      child: const Text('Review'),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.view});
  final RecipeView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = view;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: v.resolved.steps.isEmpty && v.resolved.lines.isEmpty
              ? null
              : () => context.push('/recipe/${v.recipe.id}/cook'),
          icon: const Icon(Icons.soup_kitchen_outlined),
          label: const Text('Start cooking'),
        ),
        FilledButton.tonalIcon(
          onPressed: v.canEdit
              ? () => context.push('/recipe/${v.recipe.id}/edit')
              : null,
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Edit'),
        ),
        OutlinedButton.icon(
          onPressed: () => context.push('/recipe/${v.recipe.id}/history'),
          icon: const Icon(Icons.history),
          label: const Text('Branches & history'),
        ),
        OutlinedButton.icon(
          onPressed: () => logBakeDialog(context, ref, v),
          icon: const Icon(Icons.restaurant),
          label: const Text('I made this'),
        ),
        OutlinedButton.icon(
          onPressed: () => context.push('/recipe/${v.recipe.id}/bakes'),
          icon: const Icon(Icons.list_alt),
          label: const Text('Bake log'),
        ),
        OutlinedButton.icon(
          onPressed: () => _newVariation(context, ref),
          icon: const Icon(Icons.account_tree_outlined),
          label: const Text('New variation'),
        ),
        if (!v.isMaster)
          OutlinedButton.icon(
            onPressed: () => _previewWith(context, ref),
            icon: const Icon(Icons.preview_outlined),
            label: const Text('Preview with…'),
          ),
      ],
    );
  }

  Future<void> _newVariation(BuildContext context, WidgetRef ref) async {
    final name = await promptText(
      context,
      title: 'New variation of ${view.recipe.name}',
      label: 'Name',
      action: 'Create',
    );
    if (name == null || !context.mounted) return;
    final id = await guarded(
      context,
      () => ref
          .read(databaseProvider)
          .recipeDao
          .createVariation(parentRecipeId: view.recipe.id, name: name),
    );
    if (id != null && context.mounted) context.push('/recipe/$id');
  }

  /// Resolve this recipe against a chosen parent branch head, without saving.
  Future<void> _previewWith(BuildContext context, WidgetRef ref) async {
    final db = ref.read(databaseProvider);
    final parentId = view.recipe.parentRecipeId!;
    final branches = await db.versionDao.branchesFor(parentId);
    if (!context.mounted) return;
    final chosen = await showModalBottomSheet<int>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(
                'Preview ${view.recipe.name} with a branch of ${view.parent!.name}',
              ),
            ),
            for (final b in branches.where((b) => b.status == 'active'))
              ListTile(
                leading: const Icon(Icons.call_split),
                title: Text(b.name),
                onTap: () => Navigator.pop(c, b.headVersionId),
              ),
          ],
        ),
      ),
    );
    if (chosen == null || !context.mounted) return;
    context.push('/recipe/${view.recipe.id}/preview/${view.head.id}/$chosen');
  }
}

class _Menu extends ConsumerWidget {
  const _Menu({required this.view});
  final RecipeView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.read(databaseProvider);
    return PopupMenuButton<String>(
      onSelected: (action) async {
        switch (action) {
          case 'rename':
            final name = await promptText(
              context,
              title: 'Rename',
              initial: view.recipe.name,
            );
            if (name != null && context.mounted) {
              await guarded(
                context,
                () => db.recipeDao.rename(view.recipe.id, name),
              );
            }
          case 'description':
            final desc = await promptText(
              context,
              title: 'Description',
              initial: view.recipe.description ?? '',
              allowEmpty: true,
            );
            if (desc != null && context.mounted) {
              await guarded(
                context,
                () => db.recipeDao.setDescription(view.recipe.id, desc),
              );
            }
          case 'nutrition':
            final n = await promptNutrition(
              context,
              calories: view.recipe.calories,
              protein: view.recipe.protein,
            );
            if (n != null && context.mounted) {
              await guarded(
                context,
                () => db.recipeDao.setNutrition(
                  view.recipe.id,
                  calories: n.calories,
                  protein: n.protein,
                ),
              );
            }
          case 'labels':
            await showLabelsDialog(context, ref, recipeId: view.recipe.id);
          case 'paste':
            context.push(
              Uri(
                path: '/import',
                queryParameters: {
                  'into': '${view.recipe.id}',
                  'branch': '${view.branch.id}',
                },
              ).toString(),
            );
          case 'archive':
            await guarded(
              context,
              () => db.recipeDao.setArchived(
                view.recipe.id,
                !view.recipe.archived,
              ),
            );
          case 'delete':
            final blocker = await db.recipeDao.deleteBlocker(view.recipe.id);
            if (!context.mounted) return;
            if (blocker != null) {
              showMessage(context, 'Cannot delete: $blocker');
              return;
            }
            final ok = await confirm(
              context,
              title: 'Delete ${view.recipe.name}?',
              body:
                  'All its versions and branches are deleted. This cannot be undone.',
              action: 'Delete',
            );
            if (!ok || !context.mounted) return;
            final done = await guarded(context, () async {
              await db.recipeDao.deleteRecipe(view.recipe.id);
              return true;
            });
            if (done == true && context.mounted) context.pop();
        }
      },
      itemBuilder: (c) => [
        const PopupMenuItem(value: 'paste', child: Text('Paste new version…')),
        const PopupMenuItem(value: 'rename', child: Text('Rename')),
        const PopupMenuItem(
          value: 'description',
          child: Text('Edit description'),
        ),
        const PopupMenuItem(
          value: 'nutrition',
          child: Text('Edit calories & protein'),
        ),
        const PopupMenuItem(value: 'labels', child: Text('Category & tags')),
        PopupMenuItem(
          value: 'archive',
          child: Text(view.recipe.archived ? 'Unarchive' : 'Archive'),
        ),
        const PopupMenuItem(value: 'delete', child: Text('Delete')),
      ],
    );
  }
}

/// Shows a version resolved on a different parent version (not saved).
class PreviewScreen extends ConsumerWidget {
  const PreviewScreen({
    super.key,
    required this.recipeId,
    required this.ownVersionId,
    required this.baseVersionId,
  });

  final int recipeId;
  final int ownVersionId;
  final int baseVersionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview')),
      body: AsyncBody(
        value: ref.watch(previewProvider((ownVersionId, baseVersionId))),
        builder: (r) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Not saved. ${r.chain.map((c) => c.label).join(' → ')}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Text(
                'This is what ${r.chain.last.recipeName} would become if that branch were on main.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const Divider(height: 24),
              ResolvedRecipeView(resolved: r),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => context.push(
                  '/compare?a=v$ownVersionId&b=p$ownVersionId-$baseVersionId',
                ),
                icon: const Icon(Icons.compare_arrows),
                label: const Text('Compare with current'),
              ),
            ],
          );
        },
      ),
    );
  }
}
