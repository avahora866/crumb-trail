import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../state/providers.dart';
import 'format.dart';
import 'widgets.dart';

/// Branches and history: a list per branch, main first. Actions: new branch
/// from here, promote, abandon, restore, compare.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key, required this.recipeId});
  final int recipeId;

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _compare = <int>[];
  var _showAbandoned = false;

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(historyProvider(widget.recipeId));
    final view = ref.watch(recipeViewProvider(widget.recipeId)).value;
    return Scaffold(
      appBar: AppBar(
        title: Text(view == null ? 'History' : 'History · ${view.recipe.name}'),
        actions: [
          if (_compare.length == 2)
            TextButton.icon(
              onPressed: () {
                final ids = [..._compare]..sort(); // older version as A
                context.push('/compare?a=v${ids[0]}&b=v${ids[1]}');
              },
              icon: const Icon(Icons.compare_arrows),
              label: const Text('Compare'),
            ),
          PopupMenuButton<String>(
            onSelected: (_) => setState(() => _showAbandoned = !_showAbandoned),
            itemBuilder: (c) => [
              PopupMenuItem(
                value: 'abandoned',
                child: Text(
                  _showAbandoned
                      ? 'Hide abandoned branches'
                      : 'Show abandoned branches',
                ),
              ),
            ],
          ),
        ],
      ),
      body: AsyncBody(
        value: history,
        builder: (branches) => ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            if (_compare.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Text(
                  _compare.length == 1
                      ? 'Pick one more version to compare.'
                      : 'Tap Compare.',
                ),
              ),
            for (final h in branches)
              if (h.branch.status != 'abandoned' || _showAbandoned)
                _BranchSection(
                  history: h,
                  viewedBranchId: view?.branch.id,
                  compare: _compare,
                  onToggleCompare: (id) => setState(() {
                    if (!_compare.remove(id)) {
                      if (_compare.length == 2) _compare.removeAt(0);
                      _compare.add(id);
                    }
                  }),
                ),
          ],
        ),
      ),
    );
  }
}

class _BranchSection extends ConsumerWidget {
  const _BranchSection({
    required this.history,
    required this.viewedBranchId,
    required this.compare,
    required this.onToggleCompare,
  });

  final BranchHistory history;
  final int? viewedBranchId;
  final List<int> compare;
  final void Function(int versionId) onToggleCompare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final b = history.branch;
    final db = ref.read(databaseProvider);
    final recipeId = b.recipeId;
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: Icon(
              history.isMain ? Icons.linear_scale : Icons.call_split,
            ),
            title: Row(
              children: [
                Flexible(
                  child: Text(b.name, style: theme.textTheme.titleMedium),
                ),
                const SizedBox(width: 8),
                if (b.status != 'active') Badge2(b.status),
                if (b.id == viewedBranchId) const Badge2('viewing'),
              ],
            ),
            subtitle: history.forkedFrom == null
                ? null
                : Text('Forked from v${history.forkedFrom!.number}'),
            trailing: history.isMain || b.status != 'active'
                ? (b.id == viewedBranchId || b.status != 'active'
                      ? null
                      : TextButton(
                          onPressed: () => ref
                              .read(selectedBranchProvider(recipeId).notifier)
                              .select(null),
                          child: const Text('Switch'),
                        ))
                : PopupMenuButton<String>(
                    onSelected: (a) async {
                      switch (a) {
                        case 'switch':
                          ref
                              .read(selectedBranchProvider(recipeId).notifier)
                              .select(b.id);
                        case 'promote':
                          final ok = await confirm(
                            context,
                            title: 'Promote ${b.name}?',
                            body:
                                'Main gets a new version copying this branch head. '
                                'Variations are not changed; they become Behind.',
                            action: 'Promote',
                          );
                          if (!ok || !context.mounted) return;
                          await guarded(
                            context,
                            () => db.versionDao.promote(b.id),
                          );
                          ref
                              .read(selectedBranchProvider(recipeId).notifier)
                              .select(null);
                        case 'abandon':
                          final ok = await confirm(
                            context,
                            title: 'Abandon ${b.name}?',
                            body:
                                'It is hidden by default. Its versions and bakes stay.',
                            action: 'Abandon',
                          );
                          if (!ok || !context.mounted) return;
                          await guarded(
                            context,
                            () => db.versionDao.abandon(b.id),
                          );
                          if (viewedBranchId == b.id) {
                            ref
                                .read(selectedBranchProvider(recipeId).notifier)
                                .select(null);
                          }
                      }
                    },
                    itemBuilder: (c) => [
                      if (b.id != viewedBranchId)
                        const PopupMenuItem(
                          value: 'switch',
                          child: Text('Switch to this branch'),
                        ),
                      const PopupMenuItem(
                        value: 'promote',
                        child: Text('Promote to main'),
                      ),
                      const PopupMenuItem(
                        value: 'abandon',
                        child: Text('Abandon'),
                      ),
                    ],
                  ),
          ),
          if (history.versions.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                'No versions of its own yet. The next save on it creates one.',
              ),
            ),
          for (final v in history.versions)
            _VersionTile(
              version: v,
              isHead: v.id == b.headVersionId,
              selected: compare.contains(v.id),
              onToggleCompare: () => onToggleCompare(v.id),
            ),
        ],
      ),
    );
  }
}

class _VersionTile extends ConsumerWidget {
  const _VersionTile({
    required this.version,
    required this.isHead,
    required this.selected,
    required this.onToggleCompare,
  });

  final VersionRow version;
  final bool isHead;
  final bool selected;
  final VoidCallback onToggleCompare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = version;
    return ListTile(
      dense: true,
      selected: selected,
      leading: CircleAvatar(
        radius: 16,
        child: Text('v${v.number}', style: const TextStyle(fontSize: 11)),
      ),
      title: Text(v.message ?? '(no message)'),
      subtitle: Text(formatDateTime(v.createdAt)),
      trailing: isHead ? const Badge2('head') : null,
      onLongPress: onToggleCompare,
      onTap: () => _actions(context, ref),
    );
  }

  Future<void> _actions(BuildContext context, WidgetRef ref) async {
    final db = ref.read(databaseProvider);
    final view = await ref.read(recipeViewProvider(version.recipeId).future);
    if (!context.mounted) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('v${version.number}'),
              subtitle: Text(version.message ?? ''),
            ),
            ListTile(
              leading: const Icon(Icons.visibility_outlined),
              title: const Text('View'),
              onTap: () => Navigator.pop(c, 'view'),
            ),
            ListTile(
              leading: const Icon(Icons.call_split),
              title: const Text('New branch from here'),
              onTap: () => Navigator.pop(c, 'branch'),
            ),
            ListTile(
              leading: const Icon(Icons.restore),
              title: Text('Restore onto ${view.branch.name}'),
              enabled: view.canEdit && view.head.id != version.id,
              onTap: () => Navigator.pop(c, 'restore'),
            ),
            ListTile(
              leading: const Icon(Icons.compare_arrows),
              title: Text(
                selected ? 'Remove from comparison' : 'Select for comparison',
              ),
              onTap: () => Navigator.pop(c, 'compare'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    switch (action) {
      case 'view':
        context.push('/version/${version.id}');
      case 'branch':
        final name = await promptText(
          context,
          title: 'New branch from v${version.number}',
          label: 'Branch name',
          action: 'Create',
        );
        if (name == null || !context.mounted) return;
        final id = await guarded(
          context,
          () => db.versionDao.createBranch(
            recipeId: version.recipeId,
            fromVersionId: version.id,
            name: name,
          ),
        );
        if (id != null) {
          ref
              .read(selectedBranchProvider(version.recipeId).notifier)
              .select(id);
        }
      case 'restore':
        await guarded(
          context,
          () => db.versionDao.restore(
            branchId: view.branch.id,
            versionId: version.id,
          ),
        );
      case 'compare':
        onToggleCompare();
    }
  }
}

/// Read-only view of one version, resolved.
class VersionScreen extends ConsumerWidget {
  const VersionScreen({super.key, required this.versionId});
  final int versionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Version')),
      body: AsyncBody(
        value: ref.watch(versionViewProvider(versionId)),
        builder: (data) {
          final (r, row) = data;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                r.chain.map((c) => c.label).join(' → '),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                '${row.message ?? ''} · ${formatDateTime(row.createdAt)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const Divider(height: 24),
              ResolvedRecipeView(resolved: r),
            ],
          );
        },
      ),
    );
  }
}
