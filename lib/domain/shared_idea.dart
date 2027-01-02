/// What text shared from another app fills in on a new meal idea.
class SharedIdea {
  const SharedIdea({required this.link, required this.notes});

  /// The first web address in the text; empty when there is none.
  final String link;

  /// The rest of the text, so a shared caption isn't lost.
  final String notes;

  static final _url = RegExp(r'https?://\S+', caseSensitive: false);
  static final _trailing = RegExp(r'''[.,;:!?'"”’\]>]$''');

  static SharedIdea parse(String text) {
    final m = _url.firstMatch(text);
    if (m == null) return SharedIdea(link: '', notes: text.trim());
    var link = m[0]!;
    // "(see https://example.com/a)." ends before the ")."; a bracket opened
    // inside the address belongs to it.
    while (_trailing.hasMatch(link) ||
        (link.endsWith(')') &&
            ')'.allMatches(link).length > '('.allMatches(link).length)) {
      link = link.substring(0, link.length - 1);
    }
    final before = text.substring(0, m.start).trimRight();
    final after = text.substring(m.start + link.length);
    return SharedIdea(link: link, notes: '$before$after'.trim());
  }
}
