import 'models.dart';

enum ChangeKind { unchanged, added, removed, changed }

class LineChange {
  final LineKey key;
  final ResolvedLine? before;
  final ResolvedLine? after;

  const LineChange(this.key, this.before, this.after);

  ChangeKind get kind {
    if (before == null) return ChangeKind.added;
    if (after == null) return ChangeKind.removed;
    if (!_sameAmount(before!.amount, after!.amount) ||
        before!.unit != after!.unit) {
      return ChangeKind.changed;
    }
    return ChangeKind.unchanged;
  }

  String get name => (after ?? before)!.ingredientName;
  String get section => key.section;
}

class StepChange {
  final String key;
  final ResolvedStep? before;
  final ResolvedStep? after;

  const StepChange(this.key, this.before, this.after);

  ChangeKind get kind {
    if (before == null) return ChangeKind.added;
    if (after == null) return ChangeKind.removed;
    if (before!.text != after!.text) return ChangeKind.changed;
    return ChangeKind.unchanged;
  }
}

/// Side-by-side comparison of two resolved recipes (versions or bake
/// snapshots), keyed by line identity and step key.
class VersionDiff {
  final List<LineChange> lines;
  final List<StepChange> steps;

  const VersionDiff(this.lines, this.steps);

  bool get hasChanges =>
      lines.any((c) => c.kind != ChangeKind.unchanged) ||
      steps.any((c) => c.kind != ChangeKind.unchanged);

  Iterable<LineChange> get changedLines =>
      lines.where((c) => c.kind != ChangeKind.unchanged);
  Iterable<StepChange> get changedSteps =>
      steps.where((c) => c.kind != ChangeKind.unchanged);

  static VersionDiff compare(ResolvedRecipe before, ResolvedRecipe after) {
    final lineChanges = <LineChange>[];
    final afterByKey = {for (final l in after.lines) l.key: l};
    // Keep "after" order, then append lines only in "before".
    final beforeByKey = {for (final l in before.lines) l.key: l};
    for (final a in after.lines) {
      lineChanges.add(LineChange(a.key, beforeByKey[a.key], a));
    }
    for (final b in before.lines) {
      if (!afterByKey.containsKey(b.key)) {
        lineChanges.add(LineChange(b.key, b, null));
      }
    }

    final stepChanges = <StepChange>[];
    final beforeSteps = {for (final s in before.steps) s.key: s};
    final afterStepKeys = {for (final s in after.steps) s.key};
    for (final a in after.steps) {
      stepChanges.add(StepChange(a.key, beforeSteps[a.key], a));
    }
    for (final b in before.steps) {
      if (!afterStepKeys.contains(b.key)) {
        stepChanges.add(StepChange(b.key, b, null));
      }
    }
    return VersionDiff(lineChanges, stepChanges);
  }
}

bool _sameAmount(double a, double b) => (a - b).abs() < 1e-6;
