import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../state/providers.dart';
import '../state/settings.dart';
import 'accept_update_screen.dart';
import 'format.dart';
import 'bake_screens.dart';
import 'tags_screen.dart';
import 'variation_tile.dart';
import 'widgets.dart';

/// The resolved recipe for the current main head (or the selected branch).
class RecipeDetailScreen extends ConsumerStatefulWidget {
  const RecipeDetailScreen({super.key, required this.recipeId});
  final int recipeId;

  @override
  ConsumerState<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

/// The switch under the actions.
enum _Tab { ingredients, method, variations }

class _RecipeDetailScreenState extends ConsumerState<RecipeDetailScreen> {
  _Tab _tab = _Tab.ingredients;

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(recipeViewProvider(widget.recipeId));
    final v = view.value;
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (v != null) FavouriteStar(recipe: v.recipe),
          if (v != null) _Menu(view: v),
        ],
      ),
      body: AsyncBody(
        value: view,
        builder: (v) => ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _Header(view: v),
            ),
            const SizedBox(height: 8),
            _Actions(view: v),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: SegmentedButton<_Tab>(
                showSelectedIcon: false,
                segments: [
                  const ButtonSegment(
                    value: _Tab.ingredients,
                    label: Text('Ingredients'),
                  ),
                  const ButtonSegment(
                    value: _Tab.method,
                    label: Text('Method'),
                  ),
                  if (v.variations.isNotEmpty)
                    ButtonSegment(
                      value: _Tab.variations,
                      label: Text('Variations (${v.variations.length})'),
                    ),
                ],
                selected: {
                  _tab == _Tab.variations && v.variations.isEmpty
                      ? _Tab.ingredients
                      : _tab,
                },
                onSelectionChanged: (s) => setState(() => _tab = s.single),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _tab == _Tab.variations && v.variations.isNotEmpty
                  ? _Variations(view: v)
                  : ResolvedRecipeView(
                      resolved: v.resolved,
                      part: _tab == _Tab.method
                          ? RecipePart.method
                          : RecipePart.ingredients,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: theme.textTheme.labelLarge),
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
    final labels = [?v.category?.label, for (final t in v.tags) '#$t'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (labels.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              labels.join(' · '),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(v.recipe.name, style: theme.textTheme.headlineMedium),
        ),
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
        if (v.isMaster && v.recipe.sourceLink != null)
          WebLink(v.recipe.sourceLink!),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.only(left: 10, right: 4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () => _pickBranch(context, ref),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.call_split, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '${v.branch.status == 'active' ? v.branch.name : '${v.branch.name} (${v.branch.status})'} · v${v.head.number}',
                  ),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
            if (v.lastRating != null) _InfoChip('★ ${v.lastRating}'),
            if (v.recipe.calories != null)
              _InfoChip('${v.recipe.calories} kcal'),
            if (v.recipe.protein != null)
              _InfoChip('${formatNumber(v.recipe.protein!)} g protein'),
            if (v.recipe.archived) const Badge2('Archived'),
          ],
        ),
        if (v.head.message != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(v.head.message!, style: theme.textTheme.bodySmall),
          ),
        if (!v.isMaster) ...[
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => context.push('/recipe/${v.parent!.id}'),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.subdirectory_arrow_right,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Variation of ${v.parent!.name}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Text(
            v.resolved.chain.map((c) => c.label).join(' → '),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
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
        if (v.behind != null && !v.behind!.rejected) _UpdateCard(view: v),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton.icon(
            onPressed: v.resolved.steps.isEmpty && v.resolved.lines.isEmpty
                ? null
                : () => context.push('/recipe/${v.recipe.id}/cook'),
            icon: const Icon(Icons.soup_kitchen_outlined),
            label: const Text('Start cooking'),
          ),
        ),
      ],
    );
  }

  Future<void> _pickBranch(BuildContext context, WidgetRef ref) async {
    final v = view;
    final selectable = v.branches
        .where((b) => b.status == 'active' || b.id == v.branch.id)
        .toList();
    final id = await showModalBottomSheet<int>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text('Branch', style: Theme.of(c).textTheme.titleMedium),
            ),
            for (final b in selectable)
              ListTile(
                leading: Icon(
                  b.id == v.branch.id
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                title: Text(
                  b.status == 'active' ? b.name : '${b.name} (${b.status})',
                ),
                onTap: () => Navigator.pop(c, b.id),
              ),
          ],
        ),
      ),
    );
    if (id == null) return;
    ref
        .read(selectedBranchProvider(v.recipe.id).notifier)
        .select(id == v.recipe.mainBranchId ? null : id);
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = onPressed != null;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Opacity(
            opacity: enabled ? 1 : 0.4,
            child: Column(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: theme.colorScheme.secondaryContainer,
                  foregroundColor: theme.colorScheme.onSecondaryContainer,
                  child: Icon(icon, size: 22),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.view});
  final RecipeView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = view;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ActionButton(
            icon: Icons.restaurant,
            label: 'I made this',
            onPressed: () => logBakeDialog(context, ref, v),
          ),
          _ActionButton(
            icon: Icons.edit_outlined,
            label: 'Edit',
            onPressed: v.canEdit
                ? () => context.push('/recipe/${v.recipe.id}/edit')
                : null,
          ),
          _ActionButton(
            icon: Icons.account_tree_outlined,
            label: 'Variation',
            onPressed: () => newVariation(context, ref, v),
          ),
          _ActionButton(
            icon: Icons.list_alt,
            label: 'Bake log',
            onPressed: () => context.push('/recipe/${v.recipe.id}/bakes'),
          ),
          _ActionButton(
            icon: Icons.history,
            label: 'History',
            onPressed: () => context.push('/recipe/${v.recipe.id}/history'),
          ),
        ],
      ),
    );
  }
}

/// Asks for a name, creates a variation of [view]'s recipe and opens it.
Future<void> newVariation(
  BuildContext context,
  WidgetRef ref,
  RecipeView view,
) async {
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

/// The Variations tab: every variation below this recipe, nested, with
/// what each one changes.
class _Variations extends ConsumerWidget {
  const _Variations({required this.view});
  final RecipeView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final units =
        ref.watch(settingsProvider).value?.unitSystem ?? UnitSystem.metric;
    final depth = view.node?.depth ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final n in view.variations)
          VariationTile(node: n, indent: n.depth - depth - 1, units: units),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => newVariation(context, ref, view),
            icon: const Icon(Icons.add),
            label: Text('New variation of ${view.recipe.name}'),
          ),
        ),
      ],
    );
  }
}

/// Parent update notice while Behind: Reject or Review. A rejected update
/// has no card; it is reviewed from the ⋮ menu.
class _UpdateCard extends ConsumerWidget {
  const _UpdateCard({required this.view});
  final RecipeView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final v = view;
    final b = v.behind!;
    return Card(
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
                  child: Text(b.label, style: theme.textTheme.titleSmall),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${v.recipe.name} still resolves against the old version until you accept.',
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () =>
                      rejectUpdate(context, ref, v.recipe.id, v.recipe.name, b),
                  child: const Text('Reject'),
                ),
                TextButton(
                  onPressed: () =>
                      context.push('/recipe/${v.recipe.id}/accept'),
                  child: const Text('Review'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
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
          case 'link':
            final link = await promptText(
              context,
              title: 'Where the idea came from',
              label: 'Link',
              hint: 'https://…',
              initial: view.recipe.sourceLink ?? '',
              allowEmpty: true,
              keyboardType: TextInputType.url,
              capitalization: TextCapitalization.none,
            );
            if (link != null && context.mounted) {
              await guarded(
                context,
                () => db.recipeDao.setSourceLink(view.recipe.id, link),
              );
            }
          case 'preview':
            await _previewWith(context, view);
          case 'review':
            context.push('/recipe/${view.recipe.id}/accept');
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
        if (view.behind?.rejected ?? false)
          PopupMenuItem(
            value: 'review',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Review rejected update'),
              subtitle: Text(
                '${view.behind!.parentName} v${view.behind!.toNumber}',
              ),
            ),
          ),
        if (!view.isMaster)
          const PopupMenuItem(value: 'preview', child: Text('Preview with…')),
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
        if (view.isMaster)
          const PopupMenuItem(value: 'link', child: Text('Edit source link')),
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

/// Resolve [view] against a chosen parent branch head, without saving.
Future<void> _previewWith(BuildContext context, RecipeView view) async {
  final db = ProviderScope.containerOf(context).read(databaseProvider);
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
