import 'package:drift/drift.dart';

import '../../domain/models.dart';
import '../../domain/resolver.dart';
import '../database.dart';

part 'version_dao.g.dart';

/// "Behind Brownie v7 -> v9": the parent's main head moved past the version
/// this recipe's main head is built on.
class BehindInfo {
  final int parentRecipeId;
  final String parentName;
  final int fromVersionId;
  final int fromNumber;
  final int toVersionId;
  final int toNumber;

  /// The user rejected this parent version; the recipe is not shown as
  /// Behind. Only set when asked for with `includeRejected`.
  final bool rejected;

  const BehindInfo({
    required this.parentRecipeId,
    required this.parentName,
    required this.fromVersionId,
    required this.fromNumber,
    required this.toVersionId,
    required this.toNumber,
    this.rejected = false,
  });

  String get label => 'Behind $parentName v$fromNumber → v$toNumber';

  /// "Rejected Brownie v9".
  String get rejectedLabel => 'Rejected $parentName v$toNumber';
}

/// Versions, branches and resolution. Versions and their lines are
/// append-only: every change writes a new version.
@DriftAccessor(
  tables: [
    Ingredients,
    Recipes,
    Branches,
    RecipeVersions,
    VersionLines,
    VersionSteps,
  ],
)
class VersionDao extends DatabaseAccessor<AppDatabase> with _$VersionDaoMixin {
  VersionDao(super.attachedDatabase);

  // ---------------------------------------------------------------- reading

  Future<VersionRow> versionRow(int id) =>
      (select(recipeVersions)..where((v) => v.id.equals(id))).getSingle();

  Future<BranchRow> branch(int id) =>
      (select(branches)..where((b) => b.id.equals(id))).getSingle();

  Future<RecipeRow> _recipe(int id) =>
      (select(recipes)..where((r) => r.id.equals(id))).getSingle();

  Future<Map<int, IngredientRow>> ingredientMap() async => {
    for (final i in await select(ingredients).get()) i.id: i,
  };

  /// A version with its own lines and steps.
  Future<VersionData> loadVersion(
    int id, {
    Map<int, IngredientRow>? ingredientsById,
  }) async {
    final ing = ingredientsById ?? await ingredientMap();
    final row = await versionRow(id);
    final recipe = await _recipe(row.recipeId);
    final lineRows =
        await (select(versionLines)
              ..where((l) => l.versionId.equals(id))
              ..orderBy([(l) => OrderingTerm.asc(l.position)]))
            .get();
    final stepRows =
        await (select(versionSteps)
              ..where((s) => s.versionId.equals(id))
              ..orderBy([(s) => OrderingTerm.asc(s.position)]))
            .get();
    return VersionData(
      id: row.id,
      recipeId: row.recipeId,
      recipeName: recipe.name,
      number: row.number,
      basedOnVersionId: row.basedOnVersionId,
      lines: [
        for (final l in lineRows)
          VersionLine(
            id: l.id,
            position: l.position,
            section: l.section,
            ingredientId: l.ingredientId,
            ingredientName: ing[l.ingredientId]?.name ?? '?',
            op: Op.parse(l.op),
            amount: l.amount,
            unit: l.unit,
            relativePct: l.relativePct,
            replacesIngredientId: l.replacesIngredientId,
            replacesIngredientName: l.replacesIngredientId == null
                ? null
                : ing[l.replacesIngredientId]?.name,
            note: l.note,
          ),
      ],
      steps: [
        for (final s in stepRows)
          VersionStep(
            id: s.id,
            stepKey: s.stepKey,
            op: StepOp.parse(s.op),
            text: s.body,
            afterStepKey: s.afterStepKey,
            position: s.position,
          ),
      ],
    );
  }

  /// The chain from the master down to [leafVersionId], master first.
  Future<List<VersionData>> loadChain(int leafVersionId) async {
    final ing = await ingredientMap();
    final loaded = <int, VersionData>{};
    int? id = leafVersionId;
    while (id != null && !loaded.containsKey(id)) {
      final v = await loadVersion(id, ingredientsById: ing);
      loaded[id] = v;
      id = v.basedOnVersionId;
    }
    return ChainBuilder.build(leafVersionId, (i) => loaded[i]!);
  }

  Future<ResolvedRecipe> resolve(int versionId) async =>
      Resolver.resolve(await loadChain(versionId));

  /// Resolves [ownVersionId]'s own lines on top of [baseVersionId] instead of
  /// the parent version it is built on. Used to preview a child against a
  /// parent branch head, and to show what accepting an update would do.
  Future<ResolvedRecipe> resolveOnBase(
    int ownVersionId,
    int? baseVersionId,
  ) async {
    final own = await loadVersion(ownVersionId);
    final base = baseVersionId == null
        ? <VersionData>[]
        : await loadChain(baseVersionId);
    return Resolver.resolve([...base, own]);
  }

  Future<VersionRow?> mainHead(int recipeId) async {
    final r = await _recipe(recipeId);
    if (r.mainBranchId == null) return null;
    final b = await branch(r.mainBranchId!);
    if (b.headVersionId == null) return null;
    return versionRow(b.headVersionId!);
  }

  /// Branches of a recipe, main first, then newest first.
  Future<List<BranchRow>> branchesFor(
    int recipeId, {
    bool includeAbandoned = false,
  }) async {
    final r = await _recipe(recipeId);
    final rows =
        await (select(branches)
              ..where((b) => b.recipeId.equals(recipeId))
              ..orderBy([(b) => OrderingTerm.desc(b.createdAt)]))
            .get();
    rows.sort((a, b) {
      if (a.id == r.mainBranchId) return -1;
      if (b.id == r.mainBranchId) return 1;
      return 0;
    });
    return includeAbandoned
        ? rows
        : rows.where((b) => b.status != 'abandoned').toList();
  }

  /// Versions created on [branchId], newest first.
  Future<List<VersionRow>> historyFor(int branchId) =>
      (select(recipeVersions)
            ..where((v) => v.branchId.equals(branchId))
            ..orderBy([(v) => OrderingTerm.desc(v.number)]))
          .get();

  Future<List<VersionRow>> versionsOfRecipe(int recipeId) =>
      (select(recipeVersions)
            ..where((v) => v.recipeId.equals(recipeId))
            ..orderBy([(v) => OrderingTerm.desc(v.number)]))
          .get();

  /// Non-null when the recipe's main head is built on an older parent version
  /// than the parent's current main head, unless the user rejected that
  /// parent version. With [includeRejected] a rejected update is returned too,
  /// marked [BehindInfo.rejected].
  Future<BehindInfo?> behindInfo(
    int recipeId, {
    bool includeRejected = false,
  }) async {
    final r = await _recipe(recipeId);
    if (r.parentRecipeId == null) return null;
    final head = await mainHead(recipeId);
    final parentHead = await mainHead(r.parentRecipeId!);
    if (head == null || parentHead == null) return null;
    if (head.basedOnVersionId == parentHead.id) return null;
    final rejected = r.rejectedParentVersionId == parentHead.id;
    if (rejected && !includeRejected) return null;
    final from = head.basedOnVersionId == null
        ? null
        : await versionRow(head.basedOnVersionId!);
    final parent = await _recipe(r.parentRecipeId!);
    return BehindInfo(
      parentRecipeId: parent.id,
      parentName: parent.name,
      fromVersionId: from?.id ?? 0,
      fromNumber: from?.number ?? 0,
      toVersionId: parentHead.id,
      toNumber: parentHead.number,
      rejected: rejected,
    );
  }

  // ---------------------------------------------------------------- writing

  Future<int> _nextNumber(int recipeId) async {
    final max = recipeVersions.number.max();
    final q = selectOnly(recipeVersions)
      ..addColumns([max])
      ..where(recipeVersions.recipeId.equals(recipeId));
    final current = await q.map((r) => r.read(max)).getSingle();
    return (current ?? 0) + 1;
  }

  /// Inserts a version with a full copy of its own lines and steps. Positions
  /// are renumbered in list order. Must run inside a transaction.
  Future<int> insertVersion({
    required int recipeId,
    required int branchId,
    required int? parentVersionId,
    required int? basedOnVersionId,
    required String? message,
    required List<VersionLine> lines,
    required List<VersionStep> steps,
  }) async {
    final id = await into(recipeVersions).insert(
      RecipeVersionsCompanion.insert(
        recipeId: recipeId,
        branchId: branchId,
        parentVersionId: Value(parentVersionId),
        basedOnVersionId: Value(basedOnVersionId),
        number: await _nextNumber(recipeId),
        message: Value(message),
        createdAt: attachedDatabase.now(),
      ),
    );
    await batch((b) {
      for (var i = 0; i < lines.length; i++) {
        final l = lines[i];
        b.insert(
          versionLines,
          VersionLinesCompanion.insert(
            versionId: id,
            position: i,
            section: Value(l.section),
            ingredientId: l.ingredientId,
            op: l.op.name,
            amount: Value(l.amount),
            unit: Value(l.unit),
            relativePct: Value(l.relativePct),
            replacesIngredientId: Value(l.replacesIngredientId),
            note: Value(l.note),
          ),
        );
      }
      for (var i = 0; i < steps.length; i++) {
        final s = steps[i];
        b.insert(
          versionSteps,
          VersionStepsCompanion.insert(
            versionId: id,
            stepKey: s.stepKey,
            op: s.op.name,
            body: Value(s.text),
            afterStepKey: Value(s.afterStepKey),
            position: i,
          ),
        );
      }
    });
    return id;
  }

  Future<void> _moveHead(int branchId, int versionId) =>
      (update(branches)..where((b) => b.id.equals(branchId))).write(
        BranchesCompanion(headVersionId: Value(versionId)),
      );

  Future<BranchRow> _activeBranch(int branchId) async {
    final b = await branch(branchId);
    if (b.status != 'active') {
      throw StateError('Branch "${b.name}" is ${b.status}; it cannot change');
    }
    return b;
  }

  /// Save edit: a new version on the branch with the edit applied, built on
  /// the same parent version as the branch head. The branch head moves to it.
  Future<int> saveEdit({
    required int branchId,
    required List<VersionLine> lines,
    required List<VersionStep> steps,
    String? message,
  }) => transaction(() async {
    final b = await _activeBranch(branchId);
    final head = await versionRow(b.headVersionId!);
    final id = await insertVersion(
      recipeId: b.recipeId,
      branchId: b.id,
      parentVersionId: head.id,
      basedOnVersionId: head.basedOnVersionId,
      message: message,
      lines: lines,
      steps: steps,
    );
    await _moveHead(b.id, id);
    return id;
  });

  /// New branch whose head is [fromVersionId] (any version of the recipe).
  Future<int> createBranch({
    required int recipeId,
    required int fromVersionId,
    required String name,
  }) => transaction(() async {
    final from = await versionRow(fromVersionId);
    if (from.recipeId != recipeId) {
      throw ArgumentError('Version $fromVersionId is not in recipe $recipeId');
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError('Branch name is empty');
    return into(branches).insert(
      BranchesCompanion.insert(
        recipeId: recipeId,
        name: trimmed,
        headVersionId: Value(fromVersionId),
        createdAt: attachedDatabase.now(),
      ),
    );
  });

  /// Promote: main gets a new version copying the branch head, so main's
  /// history stays linear. The branch is marked promoted. Children are not
  /// changed; they become Behind.
  ///
  /// The new main version keeps main's current parent link rather than the
  /// branch's, so promoting an old test branch of a variation never silently
  /// undoes a parent update that main already accepted.
  Future<int> promote(int branchId) => transaction(() async {
    final b = await _activeBranch(branchId);
    final r = await _recipe(b.recipeId);
    if (r.mainBranchId == b.id) {
      throw StateError('The main branch cannot be promoted');
    }
    final mainHeadRow = (await mainHead(r.id))!;
    final source = await loadVersion(b.headVersionId!);
    final sourceRow = await versionRow(source.id);
    final id = await insertVersion(
      recipeId: r.id,
      branchId: r.mainBranchId!,
      parentVersionId: mainHeadRow.id,
      basedOnVersionId: mainHeadRow.basedOnVersionId,
      message: 'Promote ${b.name} (v${sourceRow.number})',
      lines: source.lines,
      steps: source.steps,
    );
    await _moveHead(r.mainBranchId!, id);
    await (update(branches)..where((x) => x.id.equals(b.id))).write(
      const BranchesCompanion(status: Value('promoted')),
    );
    return id;
  });

  /// Abandon: hidden by default; its versions and bakes stay.
  Future<void> abandon(int branchId) => transaction(() async {
    final b = await branch(branchId);
    final r = await _recipe(b.recipeId);
    if (r.mainBranchId == b.id) {
      throw StateError('The main branch cannot be abandoned');
    }
    await (update(branches)..where((x) => x.id.equals(b.id))).write(
      const BranchesCompanion(status: Value('abandoned')),
    );
  });

  /// Restore: a new version on the branch copying an old version's lines and
  /// steps. Nothing is deleted. The parent link stays the branch head's.
  Future<int> restore({required int branchId, required int versionId}) =>
      transaction(() async {
        final b = await _activeBranch(branchId);
        final head = await versionRow(b.headVersionId!);
        final old = await loadVersion(versionId);
        if (old.recipeId != b.recipeId) {
          throw ArgumentError('Version $versionId is not in this recipe');
        }
        final id = await insertVersion(
          recipeId: b.recipeId,
          branchId: b.id,
          parentVersionId: head.id,
          basedOnVersionId: head.basedOnVersionId,
          message: 'Restore v${old.number}',
          lines: old.lines,
          steps: old.steps,
        );
        await _moveHead(b.id, id);
        return id;
      });

  /// Accept parent update: a new main version copying the child's lines and
  /// steps, built on the parent's main head. Overrides listed in
  /// [dropLineIds] / [dropStepIds] (orphans the user chose to remove) are left
  /// out of the copy.
  Future<int> acceptParentUpdate({
    required int recipeId,
    Set<int> dropLineIds = const {},
    Set<int> dropStepIds = const {},
  }) => transaction(() async {
    final r = await _recipe(recipeId);
    if (r.parentRecipeId == null) {
      throw StateError('A master has no parent to update from');
    }
    final head = (await mainHead(recipeId))!;
    final parentHead = (await mainHead(r.parentRecipeId!))!;
    final parent = await _recipe(r.parentRecipeId!);
    final own = await loadVersion(head.id);
    final id = await insertVersion(
      recipeId: recipeId,
      branchId: r.mainBranchId!,
      parentVersionId: head.id,
      basedOnVersionId: parentHead.id,
      message: 'Accept ${parent.name} v${parentHead.number}',
      lines: own.lines.where((l) => !dropLineIds.contains(l.id)).toList(),
      steps: own.steps.where((s) => !dropStepIds.contains(s.id)).toList(),
    );
    await _moveHead(r.mainBranchId!, id);
    await _setRejected(recipeId, null);
    return id;
  });

  /// Reject the parent's current main version: the recipe keeps resolving
  /// against the version it is built on and is no longer Behind until the
  /// parent's main moves on again. Nothing is written to the recipe's
  /// history. Returns the rejected parent version id.
  Future<int> rejectParentUpdate(int recipeId) => transaction(() async {
    final info = await behindInfo(recipeId, includeRejected: true);
    if (info == null) {
      throw StateError('Up to date with its parent; nothing to reject');
    }
    await _setRejected(recipeId, info.toVersionId);
    return info.toVersionId;
  });

  /// Undo [rejectParentUpdate]: the recipe is Behind again.
  Future<void> clearRejectedUpdate(int recipeId) =>
      _setRejected(recipeId, null);

  Future<void> _setRejected(int recipeId, int? versionId) =>
      (update(recipes)..where((r) => r.id.equals(recipeId))).write(
        RecipesCompanion(rejectedParentVersionId: Value(versionId)),
      );
}
