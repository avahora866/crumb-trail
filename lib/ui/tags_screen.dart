import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/category.dart';
import '../state/providers.dart';
import 'widgets.dart';

/// Picks the category and tags of [recipeId]'s family. They are stored on
/// the master, which is named when editing from a variation.
Future<void> showLabelsDialog(
  BuildContext context,
  WidgetRef ref, {
  required int recipeId,
}) async {
  final db = ref.read(databaseProvider);
  final masterId = await db.tagDao.masterOf(recipeId);
  final masterName = masterId == recipeId
      ? null
      : (await db.recipeDao.recipe(masterId)).name;
  final (initialCategory, initialTags) = await db.tagDao.labelsFor(recipeId);
  if (!context.mounted) return;
  var category = initialCategory;
  final chosen = {for (final t in initialTags) t.id};
  var tags = await db.tagDao.allTags();
  if (!context.mounted) return;

  final save = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        title: const Text('Category & tags'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (masterName != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Shared with $masterName and all its variations.',
                    style: Theme.of(c).textTheme.bodySmall,
                  ),
                ),
              Text('Category', style: Theme.of(c).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  ChoiceChip(
                    label: const Text('None'),
                    selected: category == null,
                    onSelected: (_) => setState(() => category = null),
                  ),
                  for (final cat in RecipeCategory.values)
                    ChoiceChip(
                      label: Text(cat.label),
                      selected: category == cat,
                      onSelected: (_) => setState(() => category = cat),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Tags', style: Theme.of(c).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final t in tags)
                    FilterChip(
                      label: Text(t.name),
                      selected: chosen.contains(t.id),
                      onSelected: (on) => setState(
                        () => on ? chosen.add(t.id) : chosen.remove(t.id),
                      ),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 18),
                    label: const Text('New tag'),
                    onPressed: () async {
                      final name = await promptText(
                        c,
                        title: 'New tag',
                        label: 'Tag',
                        action: 'Add',
                      );
                      if (name == null || !c.mounted) return;
                      final id = await guarded(c, () => db.tagDao.addTag(name));
                      if (id == null) return;
                      final all = await db.tagDao.allTags();
                      setState(() {
                        tags = all;
                        chosen.add(id);
                      });
                    },
                  ),
                ],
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
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
  if (save != true || !context.mounted) return;
  await guarded(
    context,
    () =>
        db.tagDao.setLabels(recipeId, category: category, tagIds: [...chosen]),
  );
}

/// Settings → Manage tags: add, rename and delete recipe tags.
class ManageTagsScreen extends ConsumerWidget {
  const ManageTagsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.read(databaseProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Manage tags')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final name = await promptText(
            context,
            title: 'New tag',
            label: 'Tag',
            action: 'Add',
          );
          if (name != null && context.mounted) {
            await guarded(context, () => db.tagDao.addTag(name));
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Add tag'),
      ),
      body: AsyncBody(
        value: ref.watch(recipeTagsProvider),
        builder: (tags) {
          if (tags.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No tags yet.\nAdd tags like Coffee, Pasta or Rice, then '
                  'give them to recipes from a recipe\'s menu → Category & tags.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              for (final t in tags)
                ListTile(
                  leading: const Icon(Icons.sell_outlined),
                  title: Text(t.name),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Rename ${t.name}',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () async {
                          final name = await promptText(
                            context,
                            title: 'Rename tag',
                            label: 'Tag',
                            initial: t.name,
                          );
                          if (name != null && context.mounted) {
                            await guarded(
                              context,
                              () => db.tagDao.renameTag(t.id, name),
                            );
                          }
                        },
                      ),
                      IconButton(
                        tooltip: 'Delete ${t.name}',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          final ok = await confirm(
                            context,
                            title: 'Delete ${t.name}?',
                            body: 'It is removed from every recipe.',
                            action: 'Delete',
                          );
                          if (ok && context.mounted) {
                            await guarded(
                              context,
                              () => db.tagDao.deleteTag(t.id),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
