/// Finds cooking times in step text ("bake for 25–30 minutes", "rest 1 hour",
/// "simmer 1½ hrs") so cooking mode can offer a timer for them.
library;

/// A duration mentioned in a step. For a range ("25-30 min") [duration] is
/// the low end, so the timer goes off at the first moment to check.
class StepTimer {
  final Duration duration;

  /// The words as written, e.g. "25–30 minutes".
  final String label;

  const StepTimer(this.duration, this.label);

  @override
  bool operator ==(Object other) =>
      other is StepTimer && other.duration == duration && other.label == label;

  @override
  int get hashCode => Object.hash(duration, label);

  @override
  String toString() => 'StepTimer($duration, $label)';
}

const _num = r'(\d+(?:[.,]\d+)?|\d*[½¼¾⅓⅔]|an?|one|two|three|four|five|ten)';
final _pattern = RegExp(
  '(?<![\\w½¼¾⅓⅔.,])$_num(?:\\s*(?:-|–|—|to|or)\\s*$_num)?\\s*'
  r'(hours?|hrs?|h|minutes?|mins?|m|seconds?|secs?|s)(?![a-z])'
  r'(?:\s*(?:and\s*)?(\d+)\s*(minutes?|mins?|m)(?![a-z]))?',
  caseSensitive: false,
);

const _words = {
  'a': 1.0,
  'an': 1.0,
  'one': 1.0,
  'two': 2.0,
  'three': 3.0,
  'four': 4.0,
  'five': 5.0,
  'ten': 10.0,
};
const _glyphs = {'½': 0.5, '¼': 0.25, '¾': 0.75, '⅓': 1 / 3, '⅔': 2 / 3};

double? _value(String raw) {
  final s = raw.toLowerCase();
  if (_words.containsKey(s)) return _words[s];
  final glyph = s.isEmpty ? null : _glyphs[s[s.length - 1]];
  if (glyph != null) {
    final whole = s.substring(0, s.length - 1);
    return (whole.isEmpty ? 0 : int.parse(whole)) + glyph;
  }
  return double.tryParse(s.replaceAll(',', '.'));
}

Duration _toDuration(double v, String unit) {
  final u = unit.toLowerCase();
  final seconds = u.startsWith('h')
      ? v * 3600
      : u.startsWith('s')
      ? v
      : v * 60;
  return Duration(seconds: seconds.round());
}

/// Every cooking time in [text], in order, one per duration: a step often
/// repeats its time in a badge ("rest 30 minutes. ⏱ 30m"). The first wording
/// is kept.
List<StepTimer> findTimers(String text) {
  final out = <StepTimer>[];
  for (final m in _pattern.allMatches(text)) {
    final unit = m[3]!;
    // A bare "m"/"s"/"h" after a number is too easily something else
    // ("5 m long", "2 s"), unless it is written right after the number.
    if (unit.length == 1 && m[0]!.contains(RegExp(r'\s' + unit + r'\b'))) {
      continue;
    }
    // Words ("an hour") only count with a spelled-out unit.
    if (unit.length == 1 &&
        RegExp(r'[a-z]$', caseSensitive: false).hasMatch(m[1]!)) {
      continue;
    }
    final low = _value(m[1]!);
    if (low == null || low <= 0) continue;
    var d = _toDuration(low, unit);
    if (m[4] != null) d += _toDuration(double.parse(m[4]!), m[5]!);
    if (d.inSeconds < 1 || d.inHours > 48) continue;
    if (out.any((t) => t.duration == d)) continue;
    out.add(StepTimer(d, m[0]!.trim()));
  }
  return out;
}

/// "1:05:00" / "4:30" for a countdown.
String formatCountdown(Duration d) {
  final neg = d.isNegative;
  final a = d.abs();
  final h = a.inHours;
  final m = a.inMinutes.remainder(60);
  final s = a.inSeconds.remainder(60);
  String two(int v) => v.toString().padLeft(2, '0');
  final body = h > 0 ? '$h:${two(m)}:${two(s)}' : '$m:${two(s)}';
  return neg ? '-$body' : body;
}

/// "1 h 30 min", "45 min", "30 s".
String formatTimerLength(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60);
  return [
    if (h > 0) '$h h',
    if (m > 0) '$m min',
    if (s > 0 && h == 0) '$s s',
  ].join(' ');
}
