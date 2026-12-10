import 'models.dart';

/// A piece of step text: plain words, or a link to an ingredient line.
sealed class StepSegment {
  const StepSegment();
}

class TextSegment extends StepSegment {
  final String text;
  const TextSegment(this.text);
}

/// A mention of an ingredient line. It renders with the line's resolved
/// amount and name, so steps stay right when a variation adjusts, sets or
/// replaces the ingredient.
class MentionSegment extends StepSegment {
  final LineKey key;

  /// Name to show if the line no longer exists (e.g. a variation removed it).
  final String fallbackName;
  const MentionSegment(this.key, this.fallbackName);
}

/// Step text with ingredient links stored inline as
/// `{{line:<section>|<ingredientId>|<name>}}`.
class StepText {
  static final _token = RegExp(r'\{\{line:([^|}]*)\|(-?\d+)\|([^}]*)\}\}');
  static final _editable = RegExp(r'\{([^{}]+)\}');

  static String token(LineKey key, String name) =>
      '{{line:${_clean(key.section)}|${key.ingredientId}|${_clean(name)}}}';

  static String _clean(String s) => s.replaceAll(RegExp(r'[|{}]'), '');

  static bool hasMentions(String text) => _token.hasMatch(text);

  static List<StepSegment> parse(String text) {
    final out = <StepSegment>[];
    var last = 0;
    for (final m in _token.allMatches(text)) {
      if (m.start > last) out.add(TextSegment(text.substring(last, m.start)));
      out.add(MentionSegment(LineKey(m[1]!, int.parse(m[2]!)), m[3]!));
      last = m.end;
    }
    if (last < text.length) out.add(TextSegment(text.substring(last)));
    return out;
  }

  static Set<LineKey> mentions(String text) => {
    for (final s in parse(text))
      if (s is MentionSegment) s.key,
  };

  /// Plain text for display: each mention becomes "`<amount> <name>`" using the
  /// resolved recipe. [formatAmount] formats an amount with its unit.
  static String render(
    String text,
    ResolvedRecipe recipe,
    String Function(double amount, String unit) formatAmount,
  ) {
    if (!hasMentions(text)) return text;
    final buf = StringBuffer();
    for (final s in parse(text)) {
      switch (s) {
        case TextSegment(:final text):
          buf.write(text);
        case MentionSegment(:final key, :final fallbackName):
          final line = recipe.lineFollowing(key);
          if (line == null) {
            buf.write('$fallbackName (removed)');
          } else {
            buf.write(
              '${formatAmount(line.amount, line.unit)} '
              '${_label(line, recipe, fallbackName)}',
            );
          }
      }
    }
    return buf.toString();
  }

  /// Name, plus the section when the same ingredient is in several sections.
  /// Uses the casing stored in the link ([written]) while it still names the
  /// same ingredient, so names read naturally mid-sentence.
  static String _label(
    ResolvedLine line,
    ResolvedRecipe recipe, [
    String? written,
  ]) {
    final name =
        written != null &&
            written.toLowerCase() == line.ingredientName.toLowerCase()
        ? written
        : line.ingredientName;
    final sections = recipe.lines
        .where((l) => l.ingredientId == line.ingredientId)
        .length;
    return sections > 1 ? '$name (${line.section})' : name;
  }

  /// Text for editing: each mention becomes `{Name}` (or `{Name (section)}`
  /// when ambiguous). [fromEditable] turns these back into links.
  static String toEditable(String text, ResolvedRecipe recipe) {
    if (!hasMentions(text)) return text;
    final buf = StringBuffer();
    for (final s in parse(text)) {
      switch (s) {
        case TextSegment(:final text):
          buf.write(text);
        case MentionSegment(:final key, :final fallbackName):
          final line = recipe.lineFollowing(key);
          buf.write('{${line == null ? fallbackName : _label(line, recipe)}}');
      }
    }
    return buf.toString();
  }

  /// Turns `{Name}` / `{Name (section)}` into links to lines of [recipe].
  /// Braces that match no ingredient are left as typed.
  static String fromEditable(String text, ResolvedRecipe recipe) {
    return text.replaceAllMapped(_editable, (m) {
      final line = _find(m[1]!.trim(), recipe);
      return line == null ? m[0]! : token(line.key, line.ingredientName);
    });
  }

  static ResolvedLine? _find(String label, ResolvedRecipe recipe) {
    final lower = label.toLowerCase();
    for (final l in recipe.lines) {
      if ('${l.ingredientName} (${l.section})'.toLowerCase() == lower) return l;
    }
    final byName = recipe.lines
        .where((l) => l.ingredientName.toLowerCase() == lower)
        .toList();
    return byName.isEmpty ? null : byName.first;
  }
}
