import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../state/providers.dart';
import 'format.dart';
import 'widgets.dart';

/// "I made this": rating 1-10 and notes, logged against the head being viewed
/// (main or a test branch).
Future<void> logBakeDialog(
  BuildContext context,
  WidgetRef ref,
  RecipeView view,
) async {
  double rating = 7;
  var rated = true;
  final notes = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        title: const Text('I made this'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${view.resolved.chain.map((e) => e.label).join(' → ')}'
                '${view.onMain ? '' : '  (branch ${view.branch.name})'}',
                style: Theme.of(c).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Checkbox(
                    value: rated,
                    onChanged: (v) => setState(() => rated = v ?? true),
                  ),
                  Text(rated ? 'Rating: ${rating.round()}/10' : 'No rating'),
                ],
              ),
              Slider(
                value: rating,
                min: 1,
                max: 10,
                divisions: 9,
                label: '${rating.round()}',
                onChanged: rated ? (v) => setState(() => rating = v) : null,
              ),
              TextField(
                controller: notes,
                maxLines: 4,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Log bake'),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) return;
  final id = await guarded(
    context,
    () => ref
        .read(databaseProvider)
        .bakeDao
        .logBake(
          leafVersionId: view.head.id,
          rating: rated ? rating.round() : null,
          notes: notes.text,
        ),
  );
  if (id != null && context.mounted) showMessage(context, 'Bake logged');
}

/// Bakes for this recipe, newest first. Select two to compare.
class BakeLogScreen extends ConsumerStatefulWidget {
  const BakeLogScreen({super.key, required this.recipeId});
  final int recipeId;

  @override
  ConsumerState<BakeLogScreen> createState() => _BakeLogScreenState();
}

class _BakeLogScreenState extends ConsumerState<BakeLogScreen> {
  final _selected = <int>[];

  /// Ticking bakes to compare (Compare button or a long-press).
  bool _comparing = false;

  void _stopComparing() => setState(() {
    _comparing = false;
    _selected.clear();
  });

  @override
  Widget build(BuildContext context) {
    final bakes = ref.watch(bakesProvider(widget.recipeId));
    final recipe = ref.watch(recipeViewProvider(widget.recipeId)).value?.recipe;
    final count = bakes.value?.length ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(recipe == null ? 'Bake log' : 'Bakes · ${recipe.name}'),
        actions: [
          if (_comparing)
            TextButton(onPressed: _stopComparing, child: const Text('Cancel'))
          else if (count >= 2)
            TextButton.icon(
              onPressed: () => setState(() => _comparing = true),
              icon: const Icon(Icons.compare_arrows),
              label: const Text('Compare'),
            ),
        ],
      ),
      bottomNavigationBar: _comparing && _selected.length == 2
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () {
                    final ids = [..._selected]..sort(); // older bake as A
                    context.push('/compare?a=b${ids[0]}&b=b${ids[1]}');
                  },
                  icon: const Icon(Icons.compare_arrows),
                  label: const Text('Compare these 2'),
                ),
              ),
            )
          : null,
      body: AsyncBody(
        value: bakes,
        builder: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Text('No bakes yet. Tap "I made this" after baking.'),
            );
          }
          return ListView(
            children: [
              if (_comparing)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text('Tick two bakes to compare.'),
                ),
              for (final b in list)
                ListTile(
                  selected: _selected.contains(b.row.id),
                  leading: _comparing
                      ? Checkbox(
                          value: _selected.contains(b.row.id),
                          onChanged: (_) => setState(() => _toggle(b.row.id)),
                        )
                      : const Icon(Icons.restaurant),
                  title: Row(
                    children: [
                      Text(formatDateTime(b.row.bakedAt)),
                      const SizedBox(width: 8),
                      RatingChip(b.row.rating),
                    ],
                  ),
                  subtitle: Text(
                    [
                      b.chainLabel,
                      if (b.row.notes != null) b.row.notes!,
                    ].join('\n'),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: b.row.notes != null,
                  onLongPress: () => setState(() {
                    _comparing = true;
                    _toggle(b.row.id);
                  }),
                  onTap: () {
                    if (_comparing) {
                      setState(() => _toggle(b.row.id));
                    } else {
                      context.push('/bake/${b.row.id}');
                    }
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  /// Ticks or unticks [id]; a third tick replaces the oldest.
  void _toggle(int id) {
    if (_selected.remove(id)) return;
    if (_selected.length == 2) _selected.removeAt(0);
    _selected.add(id);
  }
}

/// The frozen snapshot of one bake.
class BakeSnapshotScreen extends ConsumerWidget {
  const BakeSnapshotScreen({super.key, required this.bakeId});
  final int bakeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bake = ref.watch(bakeProvider(bakeId));
    return Scaffold(
      appBar: AppBar(
        title: Text(
          bake.value == null ? 'Bake' : formatDate(bake.value!.row.bakedAt),
        ),
        actions: [
          IconButton(
            tooltip: 'Delete bake',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final ok = await confirm(
                context,
                title: 'Delete this bake?',
                action: 'Delete',
              );
              if (!ok || !context.mounted) return;
              final done = await guarded(context, () async {
                await ref.read(databaseProvider).bakeDao.deleteBake(bakeId);
                return true;
              });
              if (done == true && context.mounted) context.pop();
            },
          ),
        ],
      ),
      body: AsyncBody(
        value: bake,
        builder: (b) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Text(
                  formatDateTime(b.row.bakedAt),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(width: 8),
                RatingChip(b.row.rating),
              ],
            ),
            const SizedBox(height: 4),
            Text(b.chainLabel, style: Theme.of(context).textTheme.bodySmall),
            if (b.row.notes != null) ...[
              const SizedBox(height: 12),
              Text(b.row.notes!, style: Theme.of(context).textTheme.bodyLarge),
            ],
            const Divider(height: 32),
            Text(
              'Frozen snapshot: exactly what was made, whatever changed since.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 12),
            ResolvedRecipeView(resolved: b.snapshot, showWarnings: false),
          ],
        ),
      ),
    );
  }
}
