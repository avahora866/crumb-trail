import 'package:drift/drift.dart';

import '../database.dart';

part 'idea_dao.g.dart';

/// Tags offered on a new idea even before any idea uses them.
const defaultIdeaTags = [
  'Meal',
  'Dessert',
  'Meal prep breakfast',
  'Meal prep lunch',
];

/// An idea with its tags, sorted by name.
class IdeaEntry {
  final IdeaRow row;
  final List<String> tags;

  const IdeaEntry(this.row, this.tags);
}

/// Meal ideas: dishes to try some day, kept apart from the recipe tree.
@DriftAccessor(tables: [Ideas, IdeaTags])
class IdeaDao extends DatabaseAccessor<AppDatabase> with _$IdeaDaoMixin {
  IdeaDao(super.attachedDatabase);

  /// All ideas, newest first. With [tag], only ideas that carry it.
  Future<List<IdeaEntry>> listIdeas({String? tag}) async {
    final rows =
        await (select(ideas)..orderBy([
              (i) => OrderingTerm.desc(i.createdAt),
              (i) => OrderingTerm.desc(i.id),
            ]))
            .get();
    final tagsById = <int, List<String>>{};
    for (final t in await select(ideaTags).get()) {
      tagsById.putIfAbsent(t.ideaId, () => []).add(t.tag);
    }
    return [
      for (final r in rows)
        if (tag == null || (tagsById[r.id]?.contains(tag) ?? false))
          IdeaEntry(r, (tagsById[r.id] ?? [])..sort(_byLower)),
    ];
  }

  Future<IdeaEntry> idea(int id) async {
    final row = await (select(
      ideas,
    )..where((i) => i.id.equals(id))).getSingle();
    final tags = await (select(
      ideaTags,
    )..where((t) => t.ideaId.equals(id))).map((t) => t.tag).get();
    return IdeaEntry(row, tags..sort(_byLower));
  }

  /// Every tag in use plus the defaults, sorted.
  Future<List<String>> allTags() async {
    final q = selectOnly(ideaTags, distinct: true)..addColumns([ideaTags.tag]);
    final used = await q.map((r) => r.read(ideaTags.tag)!).get();
    return _merge([...defaultIdeaTags, ...used]);
  }

  Future<int> addIdea({
    required String name,
    String? notes,
    String? link,
    List<String> tags = const [],
  }) => transaction(() async {
    final id = await into(ideas).insert(
      IdeasCompanion.insert(
        name: _name(name),
        notes: Value(_notes(notes)),
        link: Value(_link(link)),
        createdAt: attachedDatabase.now(),
      ),
    );
    await _writeTags(id, tags);
    return id;
  });

  Future<void> updateIdea(
    int id, {
    required String name,
    String? notes,
    String? link,
    required List<String> tags,
  }) => transaction(() async {
    await (update(ideas)..where((i) => i.id.equals(id))).write(
      IdeasCompanion(
        name: Value(_name(name)),
        notes: Value(_notes(notes)),
        link: Value(_link(link)),
      ),
    );
    await (delete(ideaTags)..where((t) => t.ideaId.equals(id))).go();
    await _writeTags(id, tags);
  });

  Future<void> deleteIdea(int id) => transaction(() async {
    await (delete(ideaTags)..where((t) => t.ideaId.equals(id))).go();
    await (delete(ideas)..where((i) => i.id.equals(id))).go();
  });

  /// Tags are trimmed and matched without case to tags already in use, so
  /// "dessert" joins "Dessert" instead of making a second tag.
  Future<void> _writeTags(int id, List<String> tags) async {
    final known = await allTags();
    final chosen = _merge([
      for (final t in tags)
        known.firstWhere(
          (k) => k.toLowerCase() == _clean(t).toLowerCase(),
          orElse: () => _clean(t),
        ),
    ]);
    await batch((b) {
      for (final t in chosen) {
        b.insert(ideaTags, IdeaTagsCompanion.insert(ideaId: id, tag: t));
      }
    });
  }

  static String _clean(String tag) =>
      tag.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Drops blanks and case-insensitive duplicates (first spelling wins).
  static List<String> _merge(Iterable<String> tags) {
    final seen = <String>{};
    final out = <String>[];
    for (final t in tags.map(_clean)) {
      if (t.isNotEmpty && seen.add(t.toLowerCase())) out.add(t);
    }
    return out..sort(_byLower);
  }

  static int _byLower(String a, String b) =>
      a.toLowerCase().compareTo(b.toLowerCase());

  static String _name(String name) {
    final n = name.trim();
    if (n.isEmpty) throw StateError('An idea needs a name');
    return n;
  }

  static String? _notes(String? notes) {
    final n = notes?.trim();
    return n == null || n.isEmpty ? null : n;
  }

  /// Trimmed; a bare address like "bbc.co.uk/food" gets "https://".
  static String? _link(String? link) {
    final l = link?.trim();
    if (l == null || l.isEmpty) return null;
    return RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*:').hasMatch(l) ? l : 'https://$l';
  }
}
