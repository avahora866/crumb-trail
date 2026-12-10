import 'models.dart';

/// Builds the inheritance chain for a version by following
/// `basedOnVersionId` up to the master, then reversing so the master is first.
class ChainBuilder {
  /// [lookup] returns the version with the given id (throws if missing).
  static List<VersionData> build(
    int leafVersionId,
    VersionData Function(int id) lookup,
  ) {
    final chain = <VersionData>[];
    final seen = <int>{};
    int? id = leafVersionId;
    while (id != null) {
      if (!seen.add(id)) {
        throw StateError('Cycle in parent links at version $id');
      }
      final v = lookup(id);
      chain.add(v);
      id = v.basedOnVersionId;
    }
    return chain.reversed.toList();
  }
}

/// Computes the resolved recipe by applying each level's lines and steps on
/// top of the level above it. Pure Dart; never fails on bad overrides, it
/// returns warnings instead.
class Resolver {
  static ResolvedRecipe resolve(List<VersionData> chain) {
    if (chain.isEmpty) {
      throw ArgumentError('Chain must contain at least the master version');
    }
    final lines = <ResolvedLine>[];
    final steps = <ResolvedStep>[];
    final warnings = <ResolveWarning>[];

    int indexOfLine(LineKey key) => lines.indexWhere((l) => l.key == key);
    int indexOfStep(String key) => steps.indexWhere((s) => s.key == key);

    for (var depth = 0; depth < chain.length; depth++) {
      final version = chain[depth];
      final who = version.label;

      // Ingredients, in position order.
      final ordered = [...version.lines]
        ..sort((a, b) => a.position.compareTo(b.position));
      for (final line in ordered) {
        final target = line.targetKey;
        final i = indexOfLine(target);
        switch (line.op) {
          case Op.base:
          case Op.add:
            final added = ResolvedLine(
              section: line.section,
              ingredientId: line.ingredientId,
              ingredientName: line.ingredientName,
              amount: line.amount ?? 0,
              unit: line.unit ?? 'g',
              depth: depth,
              fixed: true,
              lastOp: line.op,
            );
            if (i >= 0) {
              // The parent now has the same ingredient the child added. The
              // child's line wins (in place), but say so: it is no longer
              // an addition, it behaves like a set.
              warnings.add(
                ResolveWarning(
                  kind: WarningKind.shadowedAdd,
                  depth: depth,
                  line: line,
                  message:
                      '$who adds ${line.ingredientName} (${line.section}), '
                      'which the parent already has; the added amount wins',
                ),
              );
              lines[i] = added;
            } else {
              lines.add(added);
            }
          case Op.remove:
            if (i < 0) {
              warnings.add(_orphan(who, depth, line, 'remove'));
              continue;
            }
            lines.removeAt(i);
          case Op.replace:
            if (i < 0) {
              warnings.add(_orphan(who, depth, line, 'replace'));
              continue;
            }
            final existing = lines[i];
            // If the replacement ingredient is already present in this
            // section, the replace takes its place.
            final clash = indexOfLine(line.ownKey);
            final replaced = existing.copyWith(
              ingredientId: line.ingredientId,
              ingredientName: line.ingredientName,
              amount: line.amount ?? existing.amount,
              unit: line.amount != null
                  ? (line.unit ?? existing.unit)
                  : existing.unit,
              depth: depth,
              fixed: line.amount != null ? true : existing.fixed,
              lastOp: Op.replace,
              replacedIds: [...existing.replacedIds, existing.ingredientId],
            );
            // Keep the line where the parent had it, rather than moving it to
            // the end of the list.
            lines[i] = replaced;
            if (clash >= 0 && clash != i) {
              warnings.add(
                ResolveWarning(
                  kind: WarningKind.shadowedAdd,
                  depth: depth,
                  line: line,
                  message:
                      '$who replaces ${line.replacesIngredientName ?? 'a line'} '
                      'with ${line.ingredientName}, which was already in '
                      '${line.section}; the earlier line was dropped',
                ),
              );
              lines.removeAt(clash);
            }
          case Op.set:
            if (i < 0) {
              warnings.add(_orphan(who, depth, line, 'set'));
              continue;
            }
            lines[i] = lines[i].copyWith(
              amount: line.amount,
              unit: line.unit ?? lines[i].unit,
              depth: depth,
              fixed: true,
              lastOp: Op.set,
            );
          case Op.adjust:
            if (i < 0) {
              warnings.add(_orphan(who, depth, line, 'adjust'));
              continue;
            }
            final pct = line.relativePct ?? 0;
            lines[i] = lines[i].copyWith(
              amount: lines[i].amount * (1 + pct / 100),
              depth: depth,
              fixed: false,
              lastOp: Op.adjust,
              lastPct: pct,
            );
        }
      }

      // Method steps, in position order.
      final orderedSteps = [...version.steps]
        ..sort((a, b) => a.position.compareTo(b.position));
      for (final step in orderedSteps) {
        final index = indexOfStep(step.stepKey);
        switch (step.op) {
          case StepOp.base:
            steps.add(
              ResolvedStep(
                key: step.stepKey,
                text: step.text ?? '',
                depth: depth,
              ),
            );
          case StepOp.replace:
            if (index < 0) {
              warnings.add(_orphanStep(who, depth, step, 'replace'));
              continue;
            }
            steps[index] = steps[index].copyWith(text: step.text, depth: depth);
          case StepOp.remove:
            if (index < 0) {
              warnings.add(_orphanStep(who, depth, step, 'remove'));
              continue;
            }
            steps.removeAt(index);
          case StepOp.insert:
            final newStep = ResolvedStep(
              key: step.stepKey,
              text: step.text ?? '',
              depth: depth,
            );
            if (step.afterStepKey == null) {
              steps.insert(0, newStep);
            } else {
              final after = indexOfStep(step.afterStepKey!);
              if (after < 0) {
                warnings.add(
                  ResolveWarning(
                    kind: WarningKind.missingAnchor,
                    depth: depth,
                    step: step,
                    message:
                        '$who inserts a step after one that no longer exists; '
                        'added at the end',
                  ),
                );
                steps.add(newStep);
              } else {
                steps.insert(after + 1, newStep);
              }
            }
        }
      }
    }

    return ResolvedRecipe(
      chain: [
        for (var d = 0; d < chain.length; d++)
          ChainEntry(
            depth: d,
            versionId: chain[d].id,
            recipeId: chain[d].recipeId,
            recipeName: chain[d].recipeName,
            number: chain[d].number,
          ),
      ],
      lines: lines,
      steps: steps,
      warnings: warnings,
    );
  }

  static ResolveWarning _orphan(
    String who,
    int depth,
    VersionLine line,
    String verb,
  ) {
    final target = line.op == Op.replace
        ? (line.replacesIngredientName ?? 'ingredient')
        : line.ingredientName;
    return ResolveWarning(
      kind: WarningKind.orphanLine,
      depth: depth,
      line: line,
      message:
          '$who: cannot $verb $target (${line.section}); '
          'the parent no longer has it',
    );
  }

  static ResolveWarning _orphanStep(
    String who,
    int depth,
    VersionStep step,
    String verb,
  ) => ResolveWarning(
    kind: WarningKind.orphanStep,
    depth: depth,
    step: step,
    message:
        '$who: cannot $verb a step${step.text != null ? ' ("${_short(step.text!)}")' : ''}; '
        'the parent no longer has it',
  );

  static String _short(String s) =>
      s.length <= 30 ? s : '${s.substring(0, 27)}...';
}
