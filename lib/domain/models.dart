/// Pure domain models. No Flutter or database imports, so the resolver can be
/// unit-tested in isolation.
library;

/// Operation of an ingredient line.
enum Op {
  /// A master's own line: ingredient with a fixed amount.
  base,

  /// Variation adds a new line with a fixed amount.
  add,

  /// Variation removes the parent's line.
  remove,

  /// Variation swaps the parent's ingredient for another one.
  replace,

  /// Variation overwrites the amount with a fixed value.
  set,

  /// Variation multiplies the current amount by (1 + relativePct / 100).
  adjust;

  static Op parse(String s) => Op.values.byName(s);
}

/// Operation of a method step.
enum StepOp {
  base,
  replace,
  remove,
  insert;

  static StepOp parse(String s) => StepOp.values.byName(s);
}

/// Identity of an ingredient line: overrides match on (section, ingredient).
class LineKey {
  final String section;
  final int ingredientId;

  const LineKey(this.section, this.ingredientId);

  @override
  bool operator ==(Object other) =>
      other is LineKey &&
      other.section == section &&
      other.ingredientId == ingredientId;

  @override
  int get hashCode => Object.hash(section, ingredientId);

  @override
  String toString() => '$section/$ingredientId';
}

/// One ingredient line as stored on a version (base or override).
class VersionLine {
  final int? id;
  final int position;
  final String section;
  final int ingredientId;
  final String ingredientName;
  final Op op;
  final double? amount;
  final String? unit;
  final double? relativePct;
  final int? replacesIngredientId;
  final String? replacesIngredientName;
  final String? note;

  const VersionLine({
    this.id,
    required this.position,
    this.section = 'main',
    required this.ingredientId,
    required this.ingredientName,
    required this.op,
    this.amount,
    this.unit,
    this.relativePct,
    this.replacesIngredientId,
    this.replacesIngredientName,
    this.note,
  });

  /// The key of the parent line this override targets.
  LineKey get targetKey =>
      LineKey(section, replacesIngredientId ?? ingredientId);

  /// The key this line occupies once applied.
  LineKey get ownKey => LineKey(section, ingredientId);

  VersionLine copyWith({
    int? position,
    String? section,
    int? ingredientId,
    String? ingredientName,
    Op? op,
    double? amount,
    bool clearAmount = false,
    String? unit,
    double? relativePct,
    String? note,
  }) => VersionLine(
    id: null,
    position: position ?? this.position,
    section: section ?? this.section,
    ingredientId: ingredientId ?? this.ingredientId,
    ingredientName: ingredientName ?? this.ingredientName,
    op: op ?? this.op,
    amount: clearAmount ? null : (amount ?? this.amount),
    unit: unit ?? this.unit,
    relativePct: relativePct ?? this.relativePct,
    replacesIngredientId: replacesIngredientId,
    replacesIngredientName: replacesIngredientName,
    note: note ?? this.note,
  );
}

/// One method step as stored on a version (base or override).
class VersionStep {
  final int? id;
  final String stepKey;
  final StepOp op;
  final String? text;
  final String? afterStepKey;
  final int position;

  const VersionStep({
    this.id,
    required this.stepKey,
    required this.op,
    this.text,
    this.afterStepKey,
    required this.position,
  });
}

/// A version with its own lines and steps, plus the identity of its recipe.
class VersionData {
  final int id;
  final int recipeId;
  final String recipeName;
  final int number;
  final int? basedOnVersionId;
  final List<VersionLine> lines;
  final List<VersionStep> steps;

  const VersionData({
    required this.id,
    required this.recipeId,
    required this.recipeName,
    required this.number,
    required this.basedOnVersionId,
    required this.lines,
    required this.steps,
  });

  String get label => '$recipeName v$number';
}

/// One ingredient of the resolved recipe, with provenance.
class ResolvedLine {
  final String section;
  final int ingredientId;
  final String ingredientName;
  final double amount;
  final String unit;

  /// Chain depth of the level that last touched this line (0 = master).
  final int depth;

  /// True if the amount is a fixed value (base/add/set), false if it follows
  /// the parent through a relative adjustment.
  final bool fixed;

  /// The op of the level that last touched it.
  final Op lastOp;

  /// For [Op.adjust], the percentage applied by that level.
  final double? lastPct;

  /// Ingredients this line replaced on the way down the chain, oldest first.
  /// Lets a step that mentions butter find the margarine that replaced it.
  final List<int> replacedIds;

  const ResolvedLine({
    required this.section,
    required this.ingredientId,
    required this.ingredientName,
    required this.amount,
    required this.unit,
    required this.depth,
    required this.fixed,
    required this.lastOp,
    this.lastPct,
    this.replacedIds = const [],
  });

  LineKey get key => LineKey(section, ingredientId);

  ResolvedLine copyWith({
    int? ingredientId,
    String? ingredientName,
    double? amount,
    String? unit,
    int? depth,
    bool? fixed,
    Op? lastOp,
    double? lastPct,
    List<int>? replacedIds,
  }) => ResolvedLine(
    section: section,
    ingredientId: ingredientId ?? this.ingredientId,
    ingredientName: ingredientName ?? this.ingredientName,
    amount: amount ?? this.amount,
    unit: unit ?? this.unit,
    depth: depth ?? this.depth,
    fixed: fixed ?? this.fixed,
    lastOp: lastOp ?? this.lastOp,
    lastPct: lastPct,
    replacedIds: replacedIds ?? this.replacedIds,
  );

  Map<String, Object?> toJson() => {
    'section': section,
    'ingredientId': ingredientId,
    'ingredientName': ingredientName,
    'amount': amount,
    'unit': unit,
    'depth': depth,
    'fixed': fixed,
    'op': lastOp.name,
    if (lastPct != null) 'pct': lastPct,
    if (replacedIds.isNotEmpty) 'replaced': replacedIds,
  };

  factory ResolvedLine.fromJson(Map<String, Object?> j) => ResolvedLine(
    section: j['section'] as String,
    ingredientId: j['ingredientId'] as int,
    ingredientName: j['ingredientName'] as String,
    amount: (j['amount'] as num).toDouble(),
    unit: j['unit'] as String,
    depth: j['depth'] as int,
    fixed: j['fixed'] as bool,
    lastOp: Op.parse(j['op'] as String),
    lastPct: (j['pct'] as num?)?.toDouble(),
    replacedIds: [
      for (final i in (j['replaced'] as List? ?? const [])) i as int,
    ],
  );
}

/// One step of the resolved method, with provenance.
class ResolvedStep {
  final String key;
  final String text;
  final int depth;

  const ResolvedStep({
    required this.key,
    required this.text,
    required this.depth,
  });

  ResolvedStep copyWith({String? text, int? depth}) => ResolvedStep(
    key: key,
    text: text ?? this.text,
    depth: depth ?? this.depth,
  );

  Map<String, Object?> toJson() => {'key': key, 'text': text, 'depth': depth};

  factory ResolvedStep.fromJson(Map<String, Object?> j) => ResolvedStep(
    key: j['key'] as String,
    text: j['text'] as String,
    depth: j['depth'] as int,
  );
}

enum WarningKind { orphanLine, orphanStep, missingAnchor, shadowedAdd }

/// A non-fatal problem found while resolving. The UI flags these instead of
/// failing.
class ResolveWarning {
  final WarningKind kind;
  final int depth;
  final String message;

  /// The override line that caused it, if any.
  final VersionLine? line;

  /// The override step that caused it, if any.
  final VersionStep? step;

  const ResolveWarning({
    required this.kind,
    required this.depth,
    required this.message,
    this.line,
    this.step,
  });

  bool get isOrphan =>
      kind == WarningKind.orphanLine || kind == WarningKind.orphanStep;

  @override
  String toString() => message;
}

/// One level of a resolved chain, for display and for bake_chain rows.
class ChainEntry {
  final int depth;
  final int versionId;
  final int recipeId;
  final String recipeName;
  final int number;

  const ChainEntry({
    required this.depth,
    required this.versionId,
    required this.recipeId,
    required this.recipeName,
    required this.number,
  });

  String get label => '$recipeName v$number';

  Map<String, Object?> toJson() => {
    'depth': depth,
    'versionId': versionId,
    'recipeId': recipeId,
    'recipeName': recipeName,
    'number': number,
  };

  factory ChainEntry.fromJson(Map<String, Object?> j) => ChainEntry(
    depth: j['depth'] as int,
    versionId: j['versionId'] as int,
    recipeId: j['recipeId'] as int,
    recipeName: j['recipeName'] as String,
    number: j['number'] as int,
  );
}

/// The full ingredient list and method after applying every level.
class ResolvedRecipe {
  final List<ChainEntry> chain;
  final List<ResolvedLine> lines;
  final List<ResolvedStep> steps;
  final List<ResolveWarning> warnings;

  const ResolvedRecipe({
    required this.chain,
    required this.lines,
    required this.steps,
    this.warnings = const [],
  });

  int get leafDepth => chain.length - 1;

  /// Sections in order of first appearance.
  List<String> get sections {
    final out = <String>[];
    for (final l in lines) {
      if (!out.contains(l.section)) out.add(l.section);
    }
    return out;
  }

  ResolvedLine? lineFor(LineKey key) {
    for (final l in lines) {
      if (l.key == key) return l;
    }
    return null;
  }

  /// The line for [key], or the line that replaced it further down the chain.
  ResolvedLine? lineFollowing(LineKey key) {
    final exact = lineFor(key);
    if (exact != null) return exact;
    for (final l in lines) {
      if (l.section == key.section &&
          l.replacedIds.contains(key.ingredientId)) {
        return l;
      }
    }
    return null;
  }

  /// JSON stored in bake.resolved_snapshot. Warnings are stored as text only.
  Map<String, Object?> toJson() => {
    'format': 1,
    'chain': [for (final c in chain) c.toJson()],
    'lines': [for (final l in lines) l.toJson()],
    'steps': [for (final s in steps) s.toJson()],
    'warnings': [for (final w in warnings) w.message],
  };

  factory ResolvedRecipe.fromJson(Map<String, Object?> j) => ResolvedRecipe(
    chain: [for (final c in j['chain'] as List) ChainEntry.fromJson(_map(c))],
    lines: [for (final l in j['lines'] as List) ResolvedLine.fromJson(_map(l))],
    steps: [for (final s in j['steps'] as List) ResolvedStep.fromJson(_map(s))],
    warnings: [
      for (final w in (j['warnings'] as List? ?? const []))
        ResolveWarning(
          kind: WarningKind.orphanLine,
          depth: -1,
          message: w as String,
        ),
    ],
  );
}

Map<String, Object?> _map(Object? o) => (o as Map).cast<String, Object?>();
