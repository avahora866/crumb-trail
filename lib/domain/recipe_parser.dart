/// Turns pasted recipe text into a structured recipe. Pure Dart; no database.
///
/// Built for this layout, with a fallback for loose "amount unit name" lines:
///
///     Title
///     One-line description
///     INGREDIENTS
///     • 85 g Greek yoghurt (oat base)
///     STEPS
///     1. Stir together 85 g Greek yoghurt (oat base) and ...
///     NOTES
///     Free text.
library;

/// Units the app stores. Weights are grams, volumes millilitres; spoons and
/// pinches stay as written because converting them needs a density.
const storedUnits = ['g', 'ml', 'pcs', 'tsp', 'tbsp', 'pinch'];

class ParsedLine {
  ParsedLine({
    required this.raw,
    required this.amount,
    required this.unit,
    required this.name,
    this.section = 'main',
    this.note,
  });

  /// The ingredient line as pasted (bullet removed). Used to find mentions.
  final String raw;
  double? amount;
  String unit;
  String name;
  String section;
  String? note;
}

/// A step: text pieces and references to ingredient lines by index.
class ParsedStep {
  ParsedStep(this.parts);

  /// Each part is a String or an int (index into [ParsedRecipe.lines]).
  final List<Object> parts;

  int get mentionCount => parts.whereType<int>().length;
}

class ParsedRecipe {
  ParsedRecipe({
    required this.name,
    required this.description,
    required this.lines,
    required this.steps,
    required this.notes,
    required this.warnings,
    this.calories,
    this.protein,
  });

  String name;
  String description;

  /// Per serving, when the text states them ("420 kcal, 32 g protein").
  int? calories;
  double? protein;
  final List<ParsedLine> lines;
  final List<ParsedStep> steps;
  String notes;
  final List<String> warnings;

  /// Drops line [index]; mentions of it in steps become plain text.
  void removeLine(int index) {
    final raw = lines[index].raw;
    lines.removeAt(index);
    for (final s in steps) {
      for (var i = 0; i < s.parts.length; i++) {
        final p = s.parts[i];
        if (p is int) {
          if (p == index) {
            s.parts[i] = raw;
          } else if (p > index) {
            s.parts[i] = p - 1;
          }
        }
      }
    }
  }
}

class RecipeParser {
  static final _header = RegExp(
    r'^#*\s*(ingredients?|steps?|method|directions|instructions|preparation|notes?|tips?)\s*:?\s*$',
    caseSensitive: false,
  );
  static final _bullet = RegExp(r'^\s*[•\-\*·–—▪◦‣]\s*');
  static final _numbered = RegExp(
    r'^\s*(?:step\s*)?(\d+)\s*[.):]\s*',
    caseSensitive: false,
  );

  static const _num = r'(\d+(?:[.,]\d+)?)';
  static final _caloriesAfter = RegExp(
    '$_num\\s*(?:kcal|cals?|calories|kilocalories)\\b',
    caseSensitive: false,
  );
  static final _caloriesBefore = RegExp(
    r'\b(?:calories|kcal|energy)\s*[:=\-–]?\s*~?\s*'
    '$_num',
    caseSensitive: false,
  );
  static final _proteinAfter = RegExp(
    '$_num\\s*(?:g|grams?)\\s*(?:of\\s+)?protein\\b',
    caseSensitive: false,
  );
  static final _proteinBefore = RegExp(
    r'\bprotein\s*[:=\-–]?\s*~?\s*'
    '$_num'
    r'\s*(?:g|grams?)?\b',
    caseSensitive: false,
  );

  /// Calories and protein mentioned in [row], if any.
  static ({int? calories, double? protein, String rest}) nutritionIn(
    String row,
  ) {
    double? read(RegExp re, void Function(Match) strip) {
      final m = re.firstMatch(row);
      if (m == null) return null;
      strip(m);
      final n = m[1]!;
      // "1,200 kcal" is twelve hundred; "1,5" is one and a half.
      return double.tryParse(
        RegExp(r'^\d{1,3},\d{3}$').hasMatch(n)
            ? n.replaceAll(',', '')
            : n.replaceAll(',', '.'),
      );
    }

    var rest = row;
    void cut(Match m) => rest = rest.replaceFirst(m[0]!, ' ');
    final kcal = read(_caloriesAfter, cut) ?? read(_caloriesBefore, cut);
    final protein = read(_proteinAfter, cut) ?? read(_proteinBefore, cut);
    return (calories: kcal?.round(), protein: protein, rest: rest);
  }

  /// True when nothing but nutrition filler is left, e.g. of
  /// "Per serving: 420 kcal, 32 g protein".
  static bool _onlyFiller(String rest) {
    final words = rest
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z]+'), ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .toSet()
        .difference(const {
          'per',
          'serving',
          'servings',
          'portion',
          'each',
          'nutrition',
          'approx',
          'approximately',
          'about',
          'around',
          'roughly',
          'and',
          'calories',
          'protein',
          'kcal',
          'g',
          'macros',
          'info',
          'estimated',
          'one',
          'a',
          'of',
        });
    return words.isEmpty;
  }

  static ParsedRecipe parse(String input) {
    final rows = input
        .replaceAll('\r\n', '\n')
        .split('\n')
        .map((l) => l.trim())
        .toList();
    final warnings = <String>[];

    // Split into blocks by header.
    String? block;
    final head = <String>[];
    final ingredientRows = <String>[];
    final stepRows = <String>[];
    final noteRows = <String>[];
    for (final row in rows) {
      final h = _header.firstMatch(row);
      if (h != null) {
        final word = h[1]!.toLowerCase();
        block = word.startsWith('ingredient')
            ? 'i'
            : (word.startsWith('note') || word.startsWith('tip'))
            ? 'n'
            : 's';
        continue;
      }
      switch (block) {
        case null:
          head.add(row);
        case 'i':
          ingredientRows.add(row);
        case 's':
          stepRows.add(row);
        case 'n':
          noteRows.add(row);
      }
    }

    final headLines = head.where((l) => l.isNotEmpty).toList();
    var name = headLines.isEmpty
        ? ''
        : headLines.first.replaceAll(RegExp(r'^#+\s*'), '');
    var descriptionRows = headLines.skip(1).toList();

    if (block == null) {
      // No headers: anything that starts with an amount is an ingredient,
      // numbered lines are steps.
      ingredientRows.clear();
      descriptionRows = [];
      for (final row in headLines.skip(1)) {
        final clean = row.replaceFirst(_bullet, '');
        if (!_takeNutrition(row, (_, _) {})) {
          // "420 kcal, 32 g protein" starts with a number but is no
          // ingredient; it is read (and dropped) with the description.
          descriptionRows.add(row);
        } else if (_numbered.hasMatch(row)) {
          stepRows.add(row);
        } else if (_quantity(clean) != null) {
          ingredientRows.add(row);
        } else if (stepRows.isEmpty && ingredientRows.isEmpty) {
          descriptionRows.add(row);
        } else {
          stepRows.add(row);
        }
      }
    }

    // ---------------------------------------------------------- ingredients
    final lines = <ParsedLine>[];
    String? headerSection;
    final labels = <ParsedLine, String>{};
    for (final row in ingredientRows) {
      if (row.isEmpty) continue;
      final text = row.replaceFirst(_bullet, '').trim();
      final q = _quantity(text);
      if (q == null && text.endsWith(':')) {
        // "For the topping:" starts a section. A bare ":" names nothing.
        final section = text
            .substring(0, text.length - 1)
            .replaceFirst(RegExp(r'^for the\s+', caseSensitive: false), '')
            .trim()
            .toLowerCase();
        if (section.isNotEmpty) headerSection = section;
        continue;
      }
      final line = _parseLine(text, q, warnings);
      if (headerSection != null) line.section = headerSection;
      final label = _trailingParen(line.name);
      if (label != null) {
        if (label.$2.isNotEmpty) labels[line] = label.$2;
        line.name = label.$1;
      }
      lines.add(line);
    }

    // A parenthetical shared by two or more lines is a section ("oat base");
    // a one-off is a note ("softened").
    final labelCounts = <String, int>{};
    for (final l in labels.values) {
      labelCounts[l.toLowerCase()] = (labelCounts[l.toLowerCase()] ?? 0) + 1;
    }
    for (final e in labels.entries) {
      if ((labelCounts[e.value.toLowerCase()] ?? 0) >= 2) {
        e.key.section = e.value.toLowerCase();
      } else {
        e.key.note = [e.key.note, e.value].whereType<String>().join(', ');
      }
    }

    // ---------------------------------------------------------------- steps
    final stepTexts = <String>[];
    final anyNumbered = stepRows.any(_numbered.hasMatch);
    for (final row in stepRows) {
      if (row.isEmpty) continue;
      final m = _numbered.firstMatch(row);
      final text = row
          .replaceFirst(_numbered, '')
          .replaceFirst(_bullet, '')
          .trim();
      if (m == null && anyNumbered && stepTexts.isNotEmpty) {
        stepTexts[stepTexts.length - 1] = '${stepTexts.last} $text';
      } else if (text.isNotEmpty) {
        stepTexts.add(text);
      }
    }
    final steps = [for (final t in stepTexts) _findMentions(t, lines)];

    _inferSections(lines, labels, steps);
    _mergeDuplicates(lines, steps, warnings);

    for (final l in lines) {
      if (l.amount == null) {
        warnings.add('No amount for "${l.name}": tap it to add one.');
      }
    }
    // Nutrition can be anywhere in the description or notes. Rows that say
    // nothing else are dropped from the text.
    int? calories;
    double? protein;
    List<String> withoutNutrition(List<String> rows) => [
      for (final row in rows)
        if (_takeNutrition(row, (c, p) {
          calories ??= c;
          protein ??= p;
        }))
          row,
    ];
    descriptionRows = withoutNutrition(descriptionRows);
    final notes = withoutNutrition(noteRows);

    if (name.isEmpty) name = 'Pasted recipe';
    if (lines.isEmpty) warnings.add('No ingredients found.');
    if (steps.isEmpty) warnings.add('No steps found.');

    return ParsedRecipe(
      name: name,
      description: descriptionRows.join(' ').trim(),
      lines: lines,
      steps: steps,
      notes: notes.where((r) => r.isNotEmpty).join('\n').trim(),
      warnings: warnings,
      calories: calories,
      protein: protein,
    );
  }

  /// Reports the nutrition in [row] to [found]; returns false when the row
  /// is only nutrition and should be dropped.
  static bool _takeNutrition(
    String row,
    void Function(int? calories, double? protein) found,
  ) {
    final n = nutritionIn(row);
    if (n.calories == null && n.protein == null) return true;
    found(n.calories, n.protein);
    return !_onlyFiller(n.rest);
  }

  // ------------------------------------------------------------ quantities

  static const _vulgar = {
    '½': 1 / 2,
    '¼': 1 / 4,
    '¾': 3 / 4,
    '⅓': 1 / 3,
    '⅔': 2 / 3,
    '⅛': 1 / 8,
    '⅜': 3 / 8,
    '⅝': 5 / 8,
    '⅞': 7 / 8,
    '⅕': 1 / 5,
  };
  static final _mixed = RegExp(r'^(\d+)\s+(\d+)/(\d+)');
  static final _fraction = RegExp(r'^(\d+)/(\d+)');
  static final _withVulgar = RegExp(r'^(\d+)?\s*([½¼¾⅓⅔⅛⅜⅝⅞⅕])');
  static final _decimal = RegExp(r'^(\d+(?:[.,]\d+)?|[.,]\d+)');
  // "1,000" or "2,000,000.5": commas before groups of three digits.
  static final _thousands = RegExp(r'^(\d{1,3}(?:,\d{3})+(?:\.\d+)?)(?!\d)');

  /// Reads a quantity at the start of [s]: returns (value, characters used).
  static (double, int)? _quantity(String s) {
    // A zero denominator ("1/0") is not an amount.
    var m = _mixed.firstMatch(s);
    if (m != null) {
      final d = int.parse(m[3]!);
      if (d == 0) return null;
      return (int.parse(m[1]!) + int.parse(m[2]!) / d, m.end);
    }
    m = _fraction.firstMatch(s);
    if (m != null) {
      final d = int.parse(m[2]!);
      if (d == 0) return null;
      return (int.parse(m[1]!) / d, m.end);
    }
    m = _withVulgar.firstMatch(s);
    if (m != null) {
      return ((m[1] == null ? 0 : int.parse(m[1]!)) + _vulgar[m[2]]!, m.end);
    }
    m = _thousands.firstMatch(s);
    if (m != null) return (double.parse(m[1]!.replaceAll(',', '')), m.end);
    m = _decimal.firstMatch(s);
    if (m != null) return (double.parse(m[1]!.replaceAll(',', '.')), m.end);
    return null;
  }

  /// unit word -> (stored unit, factor)
  static const _units = <String, (String, double)>{
    'g': ('g', 1),
    'gr': ('g', 1),
    'gram': ('g', 1),
    'grams': ('g', 1),
    'kg': ('g', 1000),
    'kilogram': ('g', 1000),
    'kilograms': ('g', 1000),
    'mg': ('g', 0.001),
    'ml': ('ml', 1),
    'millilitre': ('ml', 1),
    'millilitres': ('ml', 1),
    'milliliter': ('ml', 1),
    'milliliters': ('ml', 1),
    'l': ('ml', 1000),
    'litre': ('ml', 1000),
    'litres': ('ml', 1000),
    'liter': ('ml', 1000),
    'liters': ('ml', 1000),
    'cl': ('ml', 10),
    'dl': ('ml', 100),
    'tsp': ('tsp', 1),
    'tsps': ('tsp', 1),
    'teaspoon': ('tsp', 1),
    'teaspoons': ('tsp', 1),
    'tbsp': ('tbsp', 1),
    'tbsps': ('tbsp', 1),
    'tbs': ('tbsp', 1),
    'tablespoon': ('tbsp', 1),
    'tablespoons': ('tbsp', 1),
    'pinch': ('pinch', 1),
    'pinches': ('pinch', 1),
    'cup': ('ml', 240),
    'cups': ('ml', 240),
    'oz': ('g', 28.3495),
    'ounce': ('g', 28.3495),
    'ounces': ('g', 28.3495),
    'lb': ('g', 453.592),
    'lbs': ('g', 453.592),
    'pound': ('g', 453.592),
    'pounds': ('g', 453.592),
    'pcs': ('pcs', 1),
    'pc': ('pcs', 1),
    'piece': ('pcs', 1),
    'pieces': ('pcs', 1),
    'x': ('pcs', 1),
  };
  static final _unitWord = RegExp(
    r'^\s*(fl\.?\s*oz|[a-zA-Z]+)\.?(?=\s|$|[,(])',
  );
  static final _range = RegExp(r'^\s*(?:-|–|to)\s*');

  static ParsedLine _parseLine(
    String text,
    (double, int)? q,
    List<String> warnings,
  ) {
    double? amount;
    var rest = text;
    if (q != null) {
      amount = q.$1;
      rest = text.substring(q.$2);
      // "2-3 eggs": keep the first number.
      final r = _range.firstMatch(rest);
      if (r != null) {
        final q2 = _quantity(rest.substring(r.end));
        if (q2 != null) {
          warnings.add(
            '"$text": used ${_fmt(amount)}, the low end of the range.',
          );
          rest = rest.substring(r.end + q2.$2);
        }
      }
    }
    var unit = 'pcs';
    final u = _unitWord.firstMatch(rest);
    if (q != null && u != null) {
      final word = u[1]!.toLowerCase().replaceAll(RegExp(r'[\s.]'), '');
      final known = word == 'floz' ? ('ml', 29.5735) : _units[word];
      if (known != null) {
        unit = known.$1;
        amount = amount! * known.$2;
        rest = rest.substring(u.end);
        if (word.startsWith('cup')) {
          warnings.add('"$text": cups converted to ${_fmt(amount)} ml.');
        }
      }
    }
    rest = rest.trim().replaceFirst(
      RegExp(r'^of\s+', caseSensitive: false),
      '',
    );
    String? note;
    final comma = rest.indexOf(',');
    if (comma > 0 && !rest.substring(0, comma).contains('(')) {
      note = rest.substring(comma + 1).trim();
      rest = rest.substring(0, comma).trim();
    }
    if (q == null) {
      note = [note, 'no amount given'].whereType<String>().join(', ');
    }
    return ParsedLine(
      raw: text,
      amount: amount,
      unit: unit,
      name: _capitalise(rest.isEmpty ? text : rest),
      note: note?.isEmpty ?? true ? null : note,
    );
  }

  static (String, String)? _trailingParen(String name) {
    final m = RegExp(r'^(.*\S)\s*\(([^()]+)\)\s*$').firstMatch(name);
    return m == null ? null : (m[1]!, m[2]!.trim());
  }

  // -------------------------------------------------------------- mentions

  /// Finds ingredient mentions in a step: the ingredient line as written in
  /// the list ("32 g rolled oats"), and the same without its label when the
  /// name is unique.
  static ParsedStep _findMentions(String text, List<ParsedLine> lines) {
    final candidates = <(String, int)>[];
    for (var i = 0; i < lines.length; i++) {
      final l = lines[i];
      candidates.add((l.raw, i));
      final withoutLabel = _trailingParen(l.raw)?.$1;
      final unique =
          lines
              .where((x) => x.name.toLowerCase() == l.name.toLowerCase())
              .length ==
          1;
      if (withoutLabel != null && unique) candidates.add((withoutLabel, i));
    }
    candidates.sort((a, b) => b.$1.length.compareTo(a.$1.length));

    final taken = <(int, int, int)>[]; // start, end, line
    final lower = text.toLowerCase();
    for (final (cand, index) in candidates) {
      final pattern = RegExp(
        r'(?<![\w])' +
            cand
                .toLowerCase()
                .split(RegExp(r'\s+'))
                .map(RegExp.escape)
                .join(r'\s+') +
            r'(?![\w])',
      );
      for (final m in pattern.allMatches(lower)) {
        final overlaps = taken.any((t) => m.start < t.$2 && t.$1 < m.end);
        if (!overlaps) taken.add((m.start, m.end, index));
      }
    }
    taken.sort((a, b) => a.$1.compareTo(b.$1));
    final parts = <Object>[];
    var last = 0;
    for (final (start, end, index) in taken) {
      if (start > last) parts.add(text.substring(last, start));
      parts.add(index);
      last = end;
    }
    if (last < text.length) parts.add(text.substring(last));
    return ParsedStep(parts);
  }

  /// An unlabelled ingredient joins a section when every step that mentions
  /// it only mentions labelled ingredients of that one section.
  static void _inferSections(
    List<ParsedLine> lines,
    Map<ParsedLine, String> labels,
    List<ParsedStep> steps,
  ) {
    final sectioned = {
      for (final l in lines)
        if (l.section != 'main') l,
    };
    if (sectioned.isEmpty) return;
    for (var i = 0; i < lines.length; i++) {
      final l = lines[i];
      if (l.section != 'main') continue;
      final found = <String>{};
      var mentioned = false;
      for (final s in steps) {
        final refs = s.parts.whereType<int>().toSet();
        if (!refs.contains(i)) continue;
        mentioned = true;
        for (final r in refs) {
          if (sectioned.contains(lines[r])) found.add(lines[r].section);
        }
      }
      if (mentioned && found.length == 1) l.section = found.single;
    }
  }

  /// The same ingredient twice in one section: amounts are added when the
  /// units match, otherwise the later line is renamed to stay distinct.
  static void _mergeDuplicates(
    List<ParsedLine> lines,
    List<ParsedStep> steps,
    List<String> warnings,
  ) {
    for (var i = lines.length - 1; i > 0; i--) {
      final l = lines[i];
      final j = lines.indexWhere(
        (x) =>
            x != l &&
            x.section == l.section &&
            x.name.toLowerCase() == l.name.toLowerCase(),
      );
      if (j < 0 || j > i) continue;
      final first = lines[j];
      if (first.unit == l.unit && first.amount != null && l.amount != null) {
        first.amount = first.amount! + l.amount!;
        warnings.add(
          '${l.name} was listed twice in "${l.section}"; amounts were added.',
        );
        for (final s in steps) {
          for (var k = 0; k < s.parts.length; k++) {
            if (s.parts[k] == i) s.parts[k] = j;
          }
        }
        final removed = ParsedRecipe(
          name: '',
          description: '',
          lines: lines,
          steps: steps,
          notes: '',
          warnings: [],
        );
        removed.removeLine(i);
      } else {
        l.name = '${l.name} (${l.unit})';
      }
    }
  }

  static String _capitalise(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  static String _fmt(double v) => v == v.roundToDouble()
      ? v.toInt().toString()
      : v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
}
