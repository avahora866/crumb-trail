import 'models.dart';
import 'recipe_parser.dart';
import 'step_text.dart';

enum AlignKind { keep, replace, delete, insert }

/// One step of an alignment between an old and a new list of steps.
class AlignOp {
  final AlignKind kind;
  final int? oldIndex;
  final int? newIndex;
  const AlignOp(this.kind, this.oldIndex, this.newIndex);

  @override
  String toString() => '$kind($oldIndex,$newIndex)';
}

/// Aligns two step lists by longest common subsequence. Unmatched steps
/// between two anchors are paired up as replacements, in order; the rest are
/// deletions or insertions.
List<AlignOp> alignSteps(List<String> before, List<String> after) {
  final a = before.map(_comparable).toList();
  final b = after.map(_comparable).toList();
  final n = a.length, m = b.length;
  final lcs = List.generate(n + 1, (_) => List.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      lcs[i][j] = a[i] == b[j]
          ? lcs[i + 1][j + 1] + 1
          : (lcs[i + 1][j] >= lcs[i][j + 1] ? lcs[i + 1][j] : lcs[i][j + 1]);
    }
  }
  final out = <AlignOp>[];
  final pendingOld = <int>[], pendingNew = <int>[];
  void flush() {
    final pairs = pendingOld.length < pendingNew.length
        ? pendingOld.length
        : pendingNew.length;
    for (var k = 0; k < pairs; k++) {
      out.add(AlignOp(AlignKind.replace, pendingOld[k], pendingNew[k]));
    }
    for (final i in pendingOld.skip(pairs)) {
      out.add(AlignOp(AlignKind.delete, i, null));
    }
    for (final j in pendingNew.skip(pairs)) {
      out.add(AlignOp(AlignKind.insert, null, j));
    }
    pendingOld.clear();
    pendingNew.clear();
  }

  var i = 0, j = 0;
  while (i < n || j < m) {
    if (i < n && j < m && a[i] == b[j]) {
      flush();
      out.add(AlignOp(AlignKind.keep, i, j));
      i++;
      j++;
    } else if (j >= m || (i < n && lcs[i + 1][j] >= lcs[i][j + 1])) {
      pendingOld.add(i++);
    } else {
      pendingNew.add(j++);
    }
  }
  flush();
  return out;
}

/// Step text for comparison: link tokens without their display name, and
/// whitespace collapsed.
String _comparable(String text) => text
    .replaceAllMapped(
      RegExp(r'\{\{line:([^|}]*)\|(\d+)\|[^}]*\}\}'),
      (m) => '{{${m[1]!.toLowerCase()}|${m[2]}}}',
    )
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

class ImportBuilder {
  /// The ingredient's name with the casing it had in the pasted line, so a
  /// step reads "32 g rolled oats" rather than "32 g Rolled oats".
  static String _asWritten(ParsedLine l) {
    final at = l.raw.toLowerCase().indexOf(l.name.toLowerCase());
    return at < 0 ? l.name : l.raw.substring(at, at + l.name.length);
  }

  /// The pasted recipe as a master's own lines and steps. [idFor] gives the
  /// ingredient id for a line (a negative placeholder for one not yet in the
  /// catalogue); [newKey] makes step keys. Lines without an amount must be
  /// fixed before calling this.
  static (List<VersionLine>, List<VersionStep>) asBase(
    ParsedRecipe p,
    int Function(ParsedLine line) idFor,
    String Function() newKey,
  ) {
    final ids = [for (final l in p.lines) idFor(l)];
    final lines = [
      for (var i = 0; i < p.lines.length; i++)
        VersionLine(
          position: i,
          section: p.lines[i].section,
          ingredientId: ids[i],
          ingredientName: p.lines[i].name,
          op: Op.base,
          amount: p.lines[i].amount ?? 0,
          unit: p.lines[i].unit,
          note: p.lines[i].note,
        ),
    ];
    final steps = <VersionStep>[];
    for (var k = 0; k < p.steps.length; k++) {
      final text = StringBuffer();
      for (final part in p.steps[k].parts) {
        if (part is int) {
          final l = p.lines[part];
          text.write(
            StepText.token(LineKey(l.section, ids[part]), _asWritten(l)),
          );
        } else {
          text.write(part);
        }
      }
      steps.add(
        VersionStep(
          stepKey: newKey(),
          op: StepOp.base,
          text: text.toString(),
          position: k,
        ),
      );
    }
    return (lines, steps);
  }

  /// For a new version of a master: keeps the existing key of every step that
  /// is unchanged or reworded, so variations' step overrides still find it.
  static List<VersionStep> reuseStepKeys(
    List<VersionStep> oldSteps,
    List<VersionStep> newSteps,
  ) {
    final ops = alignSteps(
      [for (final s in oldSteps) s.text ?? ''],
      [for (final s in newSteps) s.text ?? ''],
    );
    final keys = [for (final s in newSteps) s.stepKey];
    for (final op in ops) {
      if (op.kind == AlignKind.keep || op.kind == AlignKind.replace) {
        keys[op.newIndex!] = oldSteps[op.oldIndex!].stepKey;
      }
    }
    return [
      for (var i = 0; i < newSteps.length; i++)
        VersionStep(
          stepKey: keys[i],
          op: StepOp.base,
          text: newSteps[i].text,
          position: i,
        ),
    ];
  }

  /// For a new version of a variation: the overrides that turn [parent] (the
  /// resolved parent version) into the pasted recipe. Changed amounts become
  /// percentage adjustments when [relative] (and the unit is unchanged), or
  /// fixed values otherwise.
  static (List<VersionLine>, List<VersionStep>) asOverrides(
    ResolvedRecipe parent,
    List<VersionLine> pastedLines,
    List<VersionStep> pastedSteps, {
    required bool relative,
    required String Function() newKey,
  }) {
    final lines = <VersionLine>[];
    final pastedKeys = {for (final l in pastedLines) l.ownKey};
    for (final p in parent.lines) {
      if (!pastedKeys.contains(p.key)) {
        lines.add(
          VersionLine(
            position: lines.length,
            section: p.section,
            ingredientId: p.ingredientId,
            ingredientName: p.ingredientName,
            op: Op.remove,
          ),
        );
      }
    }
    for (final l in pastedLines) {
      final p = parent.lineFor(l.ownKey);
      final amount = l.amount ?? 0;
      if (p == null) {
        lines.add(
          VersionLine(
            position: lines.length,
            section: l.section,
            ingredientId: l.ingredientId,
            ingredientName: l.ingredientName,
            op: Op.add,
            amount: amount,
            unit: l.unit,
            note: l.note,
          ),
        );
      } else if ((p.amount - amount).abs() < 1e-9 && p.unit == l.unit) {
        continue; // inherited as is
      } else if (relative && p.unit == l.unit && p.amount > 0) {
        final pct =
            ((amount / p.amount - 1) * 100 * 10000).roundToDouble() / 10000;
        lines.add(
          VersionLine(
            position: lines.length,
            section: l.section,
            ingredientId: l.ingredientId,
            ingredientName: l.ingredientName,
            op: Op.adjust,
            relativePct: pct,
          ),
        );
      } else {
        lines.add(
          VersionLine(
            position: lines.length,
            section: l.section,
            ingredientId: l.ingredientId,
            ingredientName: l.ingredientName,
            op: Op.set,
            amount: amount,
            unit: l.unit,
          ),
        );
      }
    }

    final steps = <VersionStep>[];
    final ops = alignSteps(
      [for (final s in parent.steps) s.text],
      [for (final s in pastedSteps) s.text ?? ''],
    );
    String? previous; // key of the step before the current position
    for (final op in ops) {
      switch (op.kind) {
        case AlignKind.keep:
          previous = parent.steps[op.oldIndex!].key;
        case AlignKind.replace:
          final key = parent.steps[op.oldIndex!].key;
          steps.add(
            VersionStep(
              stepKey: key,
              op: StepOp.replace,
              text: pastedSteps[op.newIndex!].text,
              position: steps.length,
            ),
          );
          previous = key;
        case AlignKind.delete:
          steps.add(
            VersionStep(
              stepKey: parent.steps[op.oldIndex!].key,
              op: StepOp.remove,
              position: steps.length,
            ),
          );
        case AlignKind.insert:
          final key = newKey();
          steps.add(
            VersionStep(
              stepKey: key,
              op: StepOp.insert,
              text: pastedSteps[op.newIndex!].text,
              afterStepKey: previous,
              position: steps.length,
            ),
          );
          previous = key;
      }
    }
    return (lines, steps);
  }
}

var _keyCounter = 0;

/// A new, unique step key.
String newStepKey() =>
    's${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${(_keyCounter++).toRadixString(36)}';
