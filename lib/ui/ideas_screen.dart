import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/daos/idea_dao.dart';
import '../data/database.dart';
import '../domain/shared_idea.dart';
import '../state/providers.dart';
import 'widgets.dart';

/// Meal ideas to try, filterable by tag ('Meal', 'Dessert', ...).
class IdeasScreen extends ConsumerWidget {
  const IdeasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ideas = ref.watch(ideasProvider);
    final tags = ref.watch(ideaTagsProvider).value ?? const <String>[];
    final selected = ref.watch(ideaTagFilterProvider);
    final filter = ref.read(ideaTagFilterProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Meal ideas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/ideas/new'),
        icon: const Icon(Icons.add),
        label: const Text('New idea'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(
              children: [
                for (final t in <String?>[
                  null,
                  ...tags,
                  if (selected != null && !tags.contains(selected)) selected,
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(t ?? 'All'),
                      selected: t == selected,
                      onSelected: (_) => filter.select(t),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: AsyncBody(
              value: ideas,
              builder: (list) => list.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          selected == null
                              ? 'No ideas yet.\nSave dishes you want to try, '
                                    'then turn them into recipes.'
                              : 'No ideas tagged $selected.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
                      children: [for (final i in list) _IdeaCard(idea: i)],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IdeaCard extends ConsumerWidget {
  const _IdeaCard({required this.idea});
  final IdeaEntry idea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final notes = idea.row.notes;
    final link = idea.row.link;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/ideas/${idea.row.id}'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(idea.row.name, style: theme.textTheme.titleMedium),
                    if (notes != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        notes,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                    if (link != null) ...[
                      const SizedBox(height: 4),
                      IdeaLink(link),
                    ],
                    if (idea.tags.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [for (final t in idea.tags) Badge2(t)],
                      ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Idea actions',
                onSelected: (a) => a == 'recipe'
                    ? startRecipeFromIdea(context, idea.row)
                    : _delete(context, ref),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'recipe', child: Text('Start recipe')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await confirm(
      context,
      title: 'Delete "${idea.row.name}"?',
      action: 'Delete',
    );
    if (!ok || !context.mounted) return;
    await guarded(
      context,
      () => ref.read(databaseProvider).ideaDao.deleteIdea(idea.row.id),
    );
  }
}

/// An idea's web address: tap to open it in the browser.
class IdeaLink extends StatelessWidget {
  const IdeaLink(this.link, {super.key});
  final String link;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    final uri = Uri.tryParse(link);
    return InkWell(
      onTap: () => _open(context, uri),
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(Icons.link, size: 18, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                uri?.host.isNotEmpty == true
                    ? uri!.host.replaceFirst(RegExp(r'^www\.'), '')
                    : link,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: color,
                  decoration: TextDecoration.underline,
                  decorationColor: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _open(BuildContext context, Uri? uri) async {
    final ok =
        uri != null &&
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        ).catchError((_) => false);
    if (!ok && context.mounted) showMessage(context, "Couldn't open the link");
  }
}

/// Opens the editor for a new recipe named after [idea]. The idea is
/// removed from the list once the recipe is saved.
void startRecipeFromIdea(BuildContext context, IdeaRow idea) => context.push(
  Uri(
    path: '/new',
    queryParameters: {'name': idea.name, 'idea': '${idea.id}'},
  ).toString(),
);

/// Adds a new idea ([ideaId] null), filled in from [shared] if another app
/// shared it, or edits one.
class IdeaEditScreen extends ConsumerStatefulWidget {
  const IdeaEditScreen({super.key, this.ideaId, this.shared});
  final int? ideaId;
  final SharedIdea? shared;

  @override
  ConsumerState<IdeaEditScreen> createState() => _IdeaEditScreenState();
}

class _IdeaEditScreenState extends ConsumerState<IdeaEditScreen> {
  final _name = TextEditingController();
  final _notes = TextEditingController();
  final _link = TextEditingController();
  final _tags = <String>{};

  /// Tags typed here that no idea uses yet.
  final _newTags = <String>[];
  IdeaRow? _row;
  var _loading = true;

  @override
  void initState() {
    super.initState();
    final id = widget.ideaId;
    final filter = ref.read(ideaTagFilterProvider);
    if (id == null) {
      // A new idea starts with the tag the list is filtered by.
      if (filter != null) _tags.add(filter);
      _link.text = widget.shared?.link ?? '';
      _notes.text = widget.shared?.notes ?? '';
      _loading = false;
      return;
    }
    ref.read(databaseProvider).ideaDao.idea(id).then((e) {
      if (!mounted) return;
      setState(() {
        _row = e.row;
        _name.text = e.row.name;
        _notes.text = e.row.notes ?? '';
        _link.text = e.row.link ?? '';
        _tags.addAll(e.tags);
        _loading = false;
      });
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    _link.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final known = ref.watch(ideaTagsProvider).value ?? const <String>[];
    final shown = [
      ...known,
      for (final t in {..._newTags, ..._tags})
        if (!known.any((k) => k.toLowerCase() == t.toLowerCase())) t,
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.ideaId == null ? 'New idea' : 'Edit idea'),
        actions: [
          TextButton(
            onPressed: _loading ? null : _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _name,
                  autofocus: widget.ideaId == null,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Dish',
                    hintText: 'e.g. Miso salmon',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _link,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Link (optional)',
                    hintText: 'https://…',
                    prefixIcon: Icon(Icons.link),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _notes,
                  minLines: 3,
                  maxLines: 8,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    hintText: 'Where you saw it, what to change',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 24),
                Text('Tags', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in shown)
                      FilterChip(
                        label: Text(t),
                        selected: _tags.contains(t),
                        onSelected: (on) =>
                            setState(() => on ? _tags.add(t) : _tags.remove(t)),
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.add, size: 18),
                      label: const Text('New tag'),
                      onPressed: _addTag,
                    ),
                  ],
                ),
                if (_row != null) ...[
                  const SizedBox(height: 32),
                  OutlinedButton.icon(
                    onPressed: () => startRecipeFromIdea(context, _row!),
                    icon: const Icon(Icons.restaurant_menu),
                    label: const Text('Start a recipe from this idea'),
                  ),
                ],
              ],
            ),
    );
  }

  Future<void> _addTag() async {
    final tag = await promptText(context, title: 'New tag', label: 'Tag');
    if (tag == null || !mounted) return;
    final known = [...?ref.read(ideaTagsProvider).value, ..._newTags];
    final existing = known.firstWhere(
      (k) => k.toLowerCase() == tag.toLowerCase(),
      orElse: () => '',
    );
    setState(() {
      if (existing.isEmpty) _newTags.add(tag);
      _tags.add(existing.isEmpty ? tag : existing);
    });
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showMessage(context, 'Give the idea a name');
      return;
    }
    final dao = ref.read(databaseProvider).ideaDao;
    final id = widget.ideaId;
    final ok = await guarded(context, () async {
      if (id == null) {
        await dao.addIdea(
          name: name,
          notes: _notes.text,
          link: _link.text,
          tags: [..._tags],
        );
      } else {
        await dao.updateIdea(
          id,
          name: name,
          notes: _notes.text,
          link: _link.text,
          tags: [..._tags],
        );
      }
      return true;
    });
    if (ok == true && mounted) context.pop();
  }
}
