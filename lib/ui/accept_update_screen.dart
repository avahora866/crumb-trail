import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/daos/version_dao.dart';
import '../domain/models.dart';
import '../domain/resolver.dart';
import '../state/providers.dart';
import 'compare_screen.dart';
import 'format.dart';
import 'widgets.dart';

/// Everything the accept screen needs to show.
class AcceptPlan {
  final String recipeName;
  final BehindInfo behind;
  final ResolvedRecipe current;
  final ResolvedRecipe proposed;
  final List<ResolveWarning> orphans;

  /// The parent's new chain and this recipe's own version, to re-resolve
  /// in memory as overrides are dropped.
  final List<VersionData> newBaseChain;
  final VersionData own;

  /// Steps the child replaced whose parent wording also changed.
  final List<(VersionStep own, String parentBefore, String parentAfter)>
  stepConflicts;

  /// Lines the child fixes (set) whose parent amount changed.
  final List<
    (VersionLine own, ResolvedLine parentBefore, ResolvedLine parentAfter)
  >
  fixedLines;

  const AcceptPlan({
    required this.recipeName,
    required this.behind,
    required this.current,
    required this.proposed,
    required this.orphans,
    required this.stepConflicts,
    required this.fixedLines,
    required this.newBaseChain,
    required this.own,
  });

  ResolvedRecipe proposedWithout(Set<int> lineIds, Set<int> stepIds) =>
      Resolver.resolve([
        ...newBaseChain,
        VersionData(
          id: own.id,
          recipeId: own.recipeId,
          recipeName: own.recipeName,
          number: own.number,
          basedOnVersionId: behind.toVersionId,
          lines: own.lines.where((l) => !lineIds.contains(l.id)).toList(),
          steps: own.steps.where((s) => !stepIds.contains(s.id)).toList(),
        ),
      ]);
}

final acceptPlanProvider = FutureProvider.family<AcceptPlan?, int>((
  ref,
  recipeId,
) async {
  final db = watchDb(ref);
  final behind = await db.versionDao.behindInfo(
    recipeId,
    includeRejected: true,
  );
  if (behind == null) return null;
  final head = (await db.versionDao.mainHead(recipeId))!;
  final own = await db.versionDao.loadVersion(head.id);
  final current = await db.versionDao.resolve(head.id);
  final newBaseChain = await db.versionDao.loadChain(behind.toVersionId);
  final proposed = Resolver.resolve([...newBaseChain, own]);
  final parentBefore = await db.versionDao.resolve(behind.fromVersionId);
  final parentAfter = await db.versionDao.resolve(behind.toVersionId);

  final leaf = proposed.leafDepth;
  final stepConflicts = <(VersionStep, String, String)>[];
  for (final s in own.steps.where((s) => s.op == StepOp.replace)) {
    final before = parentBefore.steps
        .where((x) => x.key == s.stepKey)
        .firstOrNull;
    final after = parentAfter.steps
        .where((x) => x.key == s.stepKey)
        .firstOrNull;
    if (before != null && after != null && before.text != after.text) {
      stepConflicts.add((
        s,
        renderStep(before.text, parentBefore),
        renderStep(after.text, parentAfter),
      ));
    }
  }
  final fixedLines = <(VersionLine, ResolvedLine, ResolvedLine)>[];
  for (final l in own.lines.where((l) => l.op == Op.set)) {
    final before = parentBefore.lineFor(l.targetKey);
    final after = parentAfter.lineFor(l.targetKey);
    if (before != null &&
        after != null &&
        (before.amount - after.amount).abs() > 1e-9) {
      fixedLines.add((l, before, after));
    }
  }
  return AcceptPlan(
    recipeName: own.recipeName,
    behind: behind,
    current: current,
    proposed: proposed,
    orphans: proposed.warnings
        .where((w) => w.depth == leaf && w.isOrphan)
        .toList(),
    stepConflicts: stepConflicts,
    fixedLines: fixedLines,
    newBaseChain: newBaseChain,
    own: own,
  );
});

class AcceptUpdateScreen extends ConsumerStatefulWidget {
  const AcceptUpdateScreen({super.key, required this.recipeId});
  final int recipeId;

  @override
  ConsumerState<AcceptUpdateScreen> createState() => _AcceptUpdateScreenState();
}

class _AcceptUpdateScreenState extends ConsumerState<AcceptUpdateScreen> {
  /// Override ids to leave out of the accepted version.
  final _dropLines = <int>{};
  final _dropSteps = <int>{};
  var _initialised = false;
  var _accepting = false;

  @override
  Widget build(BuildContext context) {
    final plan = ref.watch(acceptPlanProvider(widget.recipeId));
    return Scaffold(
      appBar: AppBar(title: const Text('Parent update')),
      body: AsyncBody(
        value: plan,
        builder: (p) {
          if (p == null) {
            return const Center(child: Text('Up to date with its parent.'));
          }
          if (!_initialised) {
            // Orphans are pre-selected for removal: they do nothing any more.
            for (final o in p.orphans) {
              if (o.line?.id != null) _dropLines.add(o.line!.id!);
              if (o.step?.id != null) _dropSteps.add(o.step!.id!);
            }
            _initialised = true;
          }
          final theme = Theme.of(context);
          return Column(
            children: [
              Expanded(
                child: DiffView(
                  before: CompareItem(
                    'Now',
                    p.current.chain.map((c) => c.label).join(' → '),
                    p.current,
                  ),
                  after: CompareItem(
                    'After accepting',
                    '${p.behind.parentName} v${p.behind.toNumber} → ${p.recipeName}',
                    p.proposedWithout(_dropLines, _dropSteps),
                  ),
                  header: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(p.behind.label, style: theme.textTheme.titleMedium),
                      if (p.behind.rejected)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'You rejected this update. Accepting it still works.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      const SizedBox(height: 4),
                      const Text(
                        'Relative overrides follow the new parent amounts. '
                        'Fixed values stay as they are.',
                      ),
                      const SizedBox(height: 12),
                      if (p.orphans.isNotEmpty)
                        _Section(
                          title: 'Orphaned overrides',
                          subtitle:
                              'The parent no longer has what these target.',
                          children: [
                            for (final o in p.orphans)
                              CheckboxListTile(
                                dense: true,
                                value: _isDropped(o.line?.id, o.step?.id),
                                onChanged: (v) => setState(
                                  () => _setDropped(
                                    o.line?.id,
                                    o.step?.id,
                                    v ?? false,
                                  ),
                                ),
                                title: Text(o.message),
                                subtitle: const Text('Remove this override'),
                              ),
                          ],
                        ),
                      if (p.fixedLines.isNotEmpty)
                        _Section(
                          title: 'Fixed amounts',
                          subtitle:
                              '${p.behind.parentName} changed these, but ${p.recipeName} fixes them.',
                          children: [
                            for (final (own, before, after) in p.fixedLines)
                              CheckboxListTile(
                                dense: true,
                                value: _dropLines.contains(own.id),
                                onChanged: (v) => setState(
                                  () => _setDropped(own.id, null, v ?? false),
                                ),
                                title: Text(
                                  '${own.ingredientName}: fixed at ${formatAmount(own.amount ?? 0, own.unit ?? before.unit)}; '
                                  '${p.behind.parentName} ${formatAmount(before.amount, before.unit)} → '
                                  '${formatAmount(after.amount, after.unit)}',
                                ),
                                subtitle: const Text(
                                  'Follow the parent instead (drop the fixed value)',
                                ),
                              ),
                          ],
                        ),
                      if (p.stepConflicts.isNotEmpty)
                        _Section(
                          title: 'Reworded steps',
                          subtitle:
                              '${p.recipeName} keeps its own wording unless you choose otherwise.',
                          children: [
                            for (final (own, before, after) in p.stepConflicts)
                              CheckboxListTile(
                                dense: true,
                                value: _dropSteps.contains(own.id),
                                onChanged: (v) => setState(
                                  () => _setDropped(null, own.id, v ?? false),
                                ),
                                title: Text(
                                  'Yours: ${renderStep(own.text ?? '', p.proposed)}',
                                ),
                                subtitle: Text(
                                  'Parent was: $before\nParent now: $after\n☐ = keep yours, ☑ = use the parent\'s',
                                ),
                                isThreeLine: true,
                              ),
                          ],
                        ),
                      const Divider(height: 24),
                    ],
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: p.behind.rejected
                            ? OutlinedButton(
                                onPressed: () => context.pop(),
                                child: const Text('Keep rejected'),
                              )
                            : OutlinedButton(
                                onPressed: _accepting
                                    ? null
                                    : () => _reject(context, p),
                                child: Text('Reject v${p.behind.toNumber}'),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _accepting ? null : () => _accept(context),
                          child: Text('Accept v${p.behind.toNumber}'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  bool _isDropped(int? lineId, int? stepId) =>
      (lineId != null && _dropLines.contains(lineId)) ||
      (stepId != null && _dropSteps.contains(stepId));

  void _setDropped(int? lineId, int? stepId, bool drop) {
    if (lineId != null) {
      drop ? _dropLines.add(lineId) : _dropLines.remove(lineId);
    }
    if (stepId != null) {
      drop ? _dropSteps.add(stepId) : _dropSteps.remove(stepId);
    }
  }

  Future<void> _reject(BuildContext context, AcceptPlan p) async {
    final done = await rejectUpdate(
      context,
      ref,
      widget.recipeId,
      p.recipeName,
      p.behind,
    );
    if (done && context.mounted) context.pop();
  }

  Future<void> _accept(BuildContext context) async {
    // A second tap while the first is saving would accept twice and add a
    // duplicate version.
    setState(() => _accepting = true);
    final id = await guarded(
      context,
      () => ref
          .read(databaseProvider)
          .versionDao
          .acceptParentUpdate(
            recipeId: widget.recipeId,
            dropLineIds: _dropLines,
            dropStepIds: _dropSteps,
          ),
    );
    if (!context.mounted) return;
    setState(() => _accepting = false);
    if (id != null) {
      showMessage(context, 'Update accepted');
      context.pop();
    }
  }
}

/// Asks, then rejects the parent update [b] for [recipeId]: the recipe stays
/// on the parent version it is built on and stops showing Behind until the
/// parent's main changes again. True if rejected.
Future<bool> rejectUpdate(
  BuildContext context,
  WidgetRef ref,
  int recipeId,
  String recipeName,
  BehindInfo b,
) async {
  final ok = await confirm(
    context,
    title: 'Reject ${b.parentName} v${b.toNumber}?',
    body:
        '$recipeName stays on ${b.parentName} v${b.fromNumber} and is no '
        'longer marked Behind. The next change to ${b.parentName} will '
        'show up again. You can still review this one from the ⋮ menu.',
    action: 'Reject',
  );
  if (!ok || !context.mounted) return false;
  final db = ref.read(databaseProvider);
  final id = await guarded(
    context,
    () => db.versionDao.rejectParentUpdate(recipeId),
  );
  if (id == null || !context.mounted) return false;
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('Rejected ${b.parentName} v${b.toNumber}'),
        duration: const Duration(seconds: 4),
        // With an action a snackbar stays until dismissed unless told not to.
        persist: false,
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => db.versionDao.clearRejectedUpdate(recipeId),
        ),
      ),
    );
  return true;
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.subtitle,
    required this.children,
  });
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            dense: true,
            title: Text(title, style: Theme.of(context).textTheme.titleSmall),
            subtitle: Text(subtitle),
          ),
          ...children,
        ],
      ),
    ),
  );
}
