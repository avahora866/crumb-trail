import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/domain/category.dart';
import 'package:crumb_trail/domain/models.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  var t = 1000;

  setUp(() {
    t = 1000;
    db = AppDatabase(NativeDatabase.memory(), clock: () => t++);
  });
  tearDown(() => db.close());

  Future<int> ing(String name, [String unit = 'g']) async =>
      (await db.recipeDao.getOrCreateIngredient(name, defaultUnit: unit)).id;

  Future<int> brownie() async {
    final sugar = await ing('Sugar');
    final butter = await ing('Butter');
    final vanilla = await ing('Vanilla', 'ml');
    return db.recipeDao.createMaster(
      name: 'Brownie',
      lines: [
        VersionLine(
          position: 0,
          ingredientId: butter,
          ingredientName: 'Butter',
          op: Op.base,
          amount: 150,
          unit: 'g',
        ),
        VersionLine(
          position: 1,
          ingredientId: sugar,
          ingredientName: 'Sugar',
          op: Op.base,
          amount: 200,
          unit: 'g',
        ),
        VersionLine(
          position: 2,
          ingredientId: vanilla,
          ingredientName: 'Vanilla',
          op: Op.base,
          amount: 5,
          unit: 'ml',
        ),
      ],
      steps: const [
        VersionStep(
          stepKey: 'melt',
          op: StepOp.base,
          text: 'Melt butter',
          position: 0,
        ),
        VersionStep(
          stepKey: 'bake',
          op: StepOp.base,
          text: 'Bake',
          position: 1,
        ),
      ],
    );
  }

  Future<int> mainBranch(int recipeId) async =>
      (await db.recipeDao.recipe(recipeId)).mainBranchId!;

  Future<VersionData> headData(int recipeId) async =>
      db.versionDao.loadVersion((await db.versionDao.mainHead(recipeId))!.id);

  Future<int> setSugar(int recipeId, double grams, [String? msg]) async {
    final head = await headData(recipeId);
    return db.versionDao.saveEdit(
      branchId: await mainBranch(recipeId),
      lines: [
        for (final l in head.lines)
          l.ingredientName == 'Sugar' ? l.copyWith(amount: grams) : l,
      ],
      steps: head.steps,
      message: msg,
    );
  }

  test('ingredient lookup is case-insensitive', () async {
    final a = await ing('Caster sugar');
    final b = await ing('caster SUGAR ');
    expect(a, b);
  });

  test('create master, edit, history and restore', () async {
    final r = await brownie();
    final v1 = (await db.versionDao.mainHead(r))!;
    expect(v1.number, 1);

    final v2 = await setSugar(r, 220, 'sugar 200 -> 220');
    final row2 = await db.versionDao.versionRow(v2);
    expect(row2.number, 2);
    expect(row2.parentVersionId, v1.id);

    // v1 is never mutated.
    final v1Data = await db.versionDao.loadVersion(v1.id);
    expect(
      v1Data.lines.firstWhere((l) => l.ingredientName == 'Sugar').amount,
      200,
    );

    final resolved = await db.versionDao.resolve(v2);
    expect(resolved.lineFor(resolved.lines[1].key)!.amount, 220);

    final v3 = await db.versionDao.restore(
      branchId: await mainBranch(r),
      versionId: v1.id,
    );
    final r3 = await db.versionDao.resolve(v3);
    expect(r3.lines.firstWhere((l) => l.ingredientName == 'Sugar').amount, 200);
    final history = await db.versionDao.historyFor(await mainBranch(r));
    expect(history.map((h) => h.number), [3, 2, 1]);
    expect(history.first.message, 'Restore v1');
  });

  test('variation inherits, goes Behind, accepts update', () async {
    final b = await brownie();
    final sugar = await ing('Sugar');
    final biscoffIng = await ing('Biscoff');
    final v = await db.recipeDao.createVariation(
      parentRecipeId: b,
      name: 'Biscoff brownie',
    );

    // Empty v1 = identical to the parent.
    var resolved = await db.versionDao.resolve(
      (await db.versionDao.mainHead(v))!.id,
    );
    expect(resolved.lines.map((l) => l.amount), [150, 200, 5]);
    expect(await db.versionDao.behindInfo(v), isNull);

    await db.versionDao.saveEdit(
      branchId: await mainBranch(v),
      lines: [
        VersionLine(
          position: 0,
          ingredientId: sugar,
          ingredientName: 'Sugar',
          op: Op.adjust,
          relativePct: -20,
        ),
        VersionLine(
          position: 1,
          ingredientId: biscoffIng,
          ingredientName: 'Biscoff',
          op: Op.add,
          amount: 100,
          unit: 'g',
        ),
      ],
      steps: const [],
    );
    resolved = await db.versionDao.resolve(
      (await db.versionDao.mainHead(v))!.id,
    );
    expect(
      resolved.lines.firstWhere((l) => l.ingredientName == 'Sugar').amount,
      closeTo(160, 1e-9),
    );

    // Parent moves: child stays on its version and is Behind.
    await setSugar(b, 250);
    final behind = await db.versionDao.behindInfo(v);
    expect(behind, isNotNull);
    expect(behind!.label, 'Behind Brownie v1 → v2');
    resolved = await db.versionDao.resolve(
      (await db.versionDao.mainHead(v))!.id,
    );
    expect(
      resolved.lines.firstWhere((l) => l.ingredientName == 'Sugar').amount,
      closeTo(160, 1e-9),
    );

    // Preview against the new parent head without saving.
    final preview = await db.versionDao.resolveOnBase(
      (await db.versionDao.mainHead(v))!.id,
      behind.toVersionId,
    );
    expect(
      preview.lines.firstWhere((l) => l.ingredientName == 'Sugar').amount,
      closeTo(200, 1e-9),
    );

    await db.versionDao.acceptParentUpdate(recipeId: v);
    expect(await db.versionDao.behindInfo(v), isNull);
    resolved = await db.versionDao.resolve(
      (await db.versionDao.mainHead(v))!.id,
    );
    expect(
      resolved.lines.firstWhere((l) => l.ingredientName == 'Sugar').amount,
      closeTo(200, 1e-9),
    );
  });

  test('accepting an update can drop orphaned overrides', () async {
    final b = await brownie();
    final vanilla = await ing('Vanilla');
    final v = await db.recipeDao.createVariation(
      parentRecipeId: b,
      name: 'Extra vanilla',
    );
    await db.versionDao.saveEdit(
      branchId: await mainBranch(v),
      lines: [
        VersionLine(
          position: 0,
          ingredientId: vanilla,
          ingredientName: 'Vanilla',
          op: Op.set,
          amount: 10,
          unit: 'ml',
        ),
      ],
      steps: const [],
    );
    // Master removes vanilla.
    final head = await headData(b);
    await db.versionDao.saveEdit(
      branchId: await mainBranch(b),
      lines: head.lines.where((l) => l.ingredientName != 'Vanilla').toList(),
      steps: head.steps,
    );
    final childHead = (await db.versionDao.mainHead(v))!;
    final parentHead = (await db.versionDao.mainHead(b))!;
    final preview = await db.versionDao.resolveOnBase(
      childHead.id,
      parentHead.id,
    );
    final orphan = preview.warnings.single;
    expect(orphan.isOrphan, isTrue);

    await db.versionDao.acceptParentUpdate(
      recipeId: v,
      dropLineIds: {orphan.line!.id!},
    );
    final after = await headData(v);
    expect(after.lines, isEmpty);
    expect((await db.versionDao.resolve(after.id)).warnings, isEmpty);
  });

  test('branches: create, save, promote, abandon', () async {
    final b = await brownie();
    final v = await db.recipeDao.createVariation(
      parentRecipeId: b,
      name: 'Child',
    );
    final v1 = (await db.versionDao.mainHead(b))!;
    final branchId = await db.versionDao.createBranch(
      recipeId: b,
      fromVersionId: v1.id,
      name: 'salt-test',
    );

    // Saving on the branch does not move main, and the child is not Behind.
    final head = await headData(b);
    final onBranch = await db.versionDao.saveEdit(
      branchId: branchId,
      lines: [
        for (final l in head.lines)
          l.ingredientName == 'Sugar' ? l.copyWith(amount: 180) : l,
      ],
      steps: head.steps,
    );
    expect((await db.versionDao.mainHead(b))!.id, v1.id);
    expect(await db.versionDao.behindInfo(v), isNull);
    expect((await db.versionDao.versionRow(onBranch)).branchId, branchId);

    // Branch names are unique per recipe.
    expect(
      () => db.versionDao.createBranch(
        recipeId: b,
        fromVersionId: v1.id,
        name: 'salt-test',
      ),
      throwsA(anything),
    );

    final promoted = await db.versionDao.promote(branchId);
    final main = (await db.versionDao.mainHead(b))!;
    expect(main.id, promoted);
    expect(main.parentVersionId, v1.id);
    expect(main.branchId, await mainBranch(b));
    expect((await db.versionDao.branch(branchId)).status, 'promoted');
    expect(await db.versionDao.behindInfo(v), isNotNull);

    // A promoted branch is frozen.
    expect(
      () => db.versionDao.saveEdit(
        branchId: branchId,
        lines: const [],
        steps: const [],
      ),
      throwsStateError,
    );

    final other = await db.versionDao.createBranch(
      recipeId: b,
      fromVersionId: v1.id,
      name: 'dead-end',
    );
    await db.versionDao.abandon(other);
    final visible = await db.versionDao.branchesFor(b);
    expect(visible.map((x) => x.name), ['main', 'salt-test']);
    final all = await db.versionDao.branchesFor(b, includeAbandoned: true);
    expect(all, hasLength(3));
    expect(() => db.versionDao.abandon(all.first.id), throwsStateError);
  });

  test(
    'promoting an old variation branch keeps main\'s accepted parent link',
    () async {
      final b = await brownie();
      final v = await db.recipeDao.createVariation(
        parentRecipeId: b,
        name: 'Child',
      );
      final childV1 = (await db.versionDao.mainHead(v))!;
      final test = await db.versionDao.createBranch(
        recipeId: v,
        fromVersionId: childV1.id,
        name: 'test',
      );
      await setSugar(b, 260);
      await db.versionDao.acceptParentUpdate(recipeId: v);
      final acceptedLink = (await db.versionDao.mainHead(v))!.basedOnVersionId;

      await db.versionDao.promote(test);
      expect((await db.versionDao.mainHead(v))!.basedOnVersionId, acceptedLink);
      expect(await db.versionDao.behindInfo(v), isNull);
    },
  );

  test('bake freezes the resolved recipe and chain', () async {
    final b = await brownie();
    final sugar = await ing('Sugar');
    final v = await db.recipeDao.createVariation(
      parentRecipeId: b,
      name: 'Biscoff',
    );
    await db.versionDao.saveEdit(
      branchId: await mainBranch(v),
      lines: [
        VersionLine(
          position: 0,
          ingredientId: sugar,
          ingredientName: 'Sugar',
          op: Op.adjust,
          relativePct: -20,
        ),
      ],
      steps: const [],
    );
    final leaf = (await db.versionDao.mainHead(v))!;
    final bakeId = await db.bakeDao.logBake(
      leafVersionId: leaf.id,
      rating: 8,
      notes: 'fudgy',
    );

    final chain = await db.bakeDao.chainOf(bakeId);
    expect(chain.map((c) => c.depth), [0, 1]);
    expect(chain.last.versionId, leaf.id);

    // Later changes never rewrite the snapshot.
    await setSugar(b, 400);
    await db.versionDao.acceptParentUpdate(recipeId: v);
    final bake = await db.bakeDao.bake(bakeId);
    expect(
      bake.snapshot.lines.firstWhere((l) => l.ingredientName == 'Sugar').amount,
      closeTo(160, 1e-9),
    );
    expect(bake.chainLabel, 'Brownie v1 → Biscoff v2');

    expect((await db.bakeDao.bakesForRecipe(v)).single.row.rating, 8);
    expect((await db.bakeDao.lastRatingByRecipe())[v], 8);
    expect(
      () => db.bakeDao.logBake(leafVersionId: leaf.id, rating: 11),
      throwsArgumentError,
    );
  });

  test(
    'delete rules: blocked with variations or bakes; leaf allowed',
    () async {
      final b = await brownie();
      final v = await db.recipeDao.createVariation(
        parentRecipeId: b,
        name: 'Child',
      );
      expect(await db.recipeDao.deleteBlocker(b), contains('variations'));
      expect(() => db.recipeDao.deleteRecipe(b), throwsStateError);

      final baked = await db.recipeDao.createVariation(
        parentRecipeId: b,
        name: 'Baked',
      );
      await db.bakeDao.logBake(
        leafVersionId: (await db.versionDao.mainHead(baked))!.id,
      );
      expect(await db.recipeDao.deleteBlocker(baked), contains('bakes'));

      await db.versionDao.saveEdit(
        branchId: await mainBranch(v),
        lines: const [],
        steps: const [],
      );
      await db.versionDao.createBranch(
        recipeId: v,
        fromVersionId: (await db.versionDao.mainHead(v))!.id,
        name: 'x',
      );
      await db.recipeDao.deleteRecipe(v);
      expect((await db.recipeDao.childrenOf(b)).map((r) => r.name), ['Baked']);
    },
  );

  test('cycle guard and tree', () async {
    final b = await brownie();
    final v = await db.recipeDao.createVariation(
      parentRecipeId: b,
      name: 'Child',
    );
    final g = await db.recipeDao.createVariation(
      parentRecipeId: v,
      name: 'Grandchild',
    );
    expect(await db.recipeDao.isSelfOrDescendant(b, g), isTrue);
    expect(await db.recipeDao.isSelfOrDescendant(g, b), isFalse);

    await setSugar(b, 300);
    final tree = await db.recipeDao.tree();
    expect(tree.single.recipe.name, 'Brownie');
    expect(tree.single.headNumber, 2);
    final child = tree.single.children.single;
    expect(child.behindLabel, 'Behind Brownie v1 → v2');
    // Accepting at one level makes the next level Behind in turn.
    expect(child.children.single.behindLabel, isNull);
    await db.versionDao.acceptParentUpdate(recipeId: v);
    final tree2 = await db.recipeDao.tree();
    expect(tree2.single.children.single.behindLabel, isNull);
    expect(
      tree2.single.children.single.children.single.behindLabel,
      'Behind Child v1 → v2',
    );

    await db.recipeDao.setArchived(v, true);
    expect((await db.recipeDao.tree()).single.children, isEmpty);
  });

  test('setFavourite stores the flag and survives archive', () async {
    final b = await brownie();
    expect((await db.recipeDao.tree()).single.favourite, isFalse);
    await db.recipeDao.setFavourite(b, true);
    expect((await db.recipeDao.recipe(b)).favourite, isTrue);
    await db.recipeDao.setArchived(b, true);
    expect(await db.recipeDao.tree(), isEmpty);
    expect(
      (await db.recipeDao.tree(includeArchived: true)).single.favourite,
      isTrue,
    );
    await db.recipeDao.setFavourite(b, false);
    expect((await db.recipeDao.recipe(b)).favourite, isFalse);
  });

  test('tree carries the latest bake of the whole family', () async {
    final b = await brownie();
    final v = await db.recipeDao.createVariation(
      parentRecipeId: b,
      name: 'Child',
    );
    final other = await db.recipeDao.createMaster(name: 'Toast');
    await db.bakeDao.logBake(
      leafVersionId: (await db.versionDao.mainHead(b))!.id,
      bakedAt: 100,
    );
    await db.bakeDao.logBake(
      leafVersionId: (await db.versionDao.mainHead(v))!.id,
      bakedAt: 200,
    );
    expect((await db.bakeDao.lastBakedAtByRecipe())[b], 100);
    final tree = await db.recipeDao.tree();
    final master = tree.firstWhere((n) => n.recipe.id == b);
    expect(master.lastBakedAt, 200);
    expect(master.children.single.lastBakedAt, 200);
    expect(tree.firstWhere((n) => n.recipe.id == other).lastBakedAt, isNull);
  });

  test('a bake of an archived variation still counts as tried', () async {
    final b = await brownie();
    final v = await db.recipeDao.createVariation(
      parentRecipeId: b,
      name: 'Child',
    );
    final g = await db.recipeDao.createVariation(
      parentRecipeId: v,
      name: 'Grandchild',
    );
    expect((await db.recipeDao.tree()).single.tried, isFalse);
    final bake = await db.bakeDao.logBake(
      leafVersionId: (await db.versionDao.mainHead(g))!.id,
      bakedAt: 200,
    );
    await db.recipeDao.setArchived(g, true);
    await db.recipeDao.setArchived(v, true);
    final master = (await db.recipeDao.tree()).single;
    expect(master.children, isEmpty);
    expect(master.tried, isTrue);
    expect(master.lastBakedAt, 200);

    await db.bakeDao.deleteBake(bake);
    expect((await db.recipeDao.tree()).single.tried, isFalse);
  });

  test(
    'rejecting a parent update clears Behind until the parent moves',
    () async {
      final b = await brownie();
      final v = await db.recipeDao.createVariation(
        parentRecipeId: b,
        name: 'Child',
      );
      final headBefore = (await db.versionDao.mainHead(v))!;
      await expectLater(db.versionDao.rejectParentUpdate(v), throwsStateError);

      await setSugar(b, 250); // Brownie v2
      expect(
        (await db.versionDao.behindInfo(v))!.label,
        'Behind Brownie v1 → v2',
      );
      final rejectedId = await db.versionDao.rejectParentUpdate(v);
      expect(rejectedId, (await db.versionDao.mainHead(b))!.id);

      // Not Behind, nothing written to the child's history.
      expect(await db.versionDao.behindInfo(v), isNull);
      final asked = await db.versionDao.behindInfo(v, includeRejected: true);
      expect(asked!.rejected, isTrue);
      expect(asked.rejectedLabel, 'Rejected Brownie v2');
      expect((await db.versionDao.mainHead(v))!.id, headBefore.id);
      var node = (await db.recipeDao.tree()).single.children.single;
      expect(node.behindLabel, isNull);

      // Undo, then reject again.
      await db.versionDao.clearRejectedUpdate(v);
      expect(await db.versionDao.behindInfo(v), isNotNull);
      await db.versionDao.rejectParentUpdate(v);

      // The parent moves again: Behind again, from the version it is built on.
      await setSugar(b, 300); // Brownie v3
      expect(
        (await db.versionDao.behindInfo(v))!.label,
        'Behind Brownie v1 → v3',
      );
      node = (await db.recipeDao.tree()).single.children.single;
      expect(node.behindLabel, 'Behind Brownie v1 → v3');

      // A rejected update can still be accepted; accepting clears the mark.
      await db.versionDao.rejectParentUpdate(v);
      await db.versionDao.acceptParentUpdate(recipeId: v);
      expect(await db.versionDao.behindInfo(v, includeRejected: true), isNull);
      expect((await db.recipeDao.recipe(v)).rejectedParentVersionId, isNull);
    },
  );

  test('variations can be favourites; node() returns a subtree', () async {
    final b = await brownie();
    final sugar = await ing('Sugar');
    final v = await db.recipeDao.createVariation(
      parentRecipeId: b,
      name: 'Less sweet',
    );
    final vv = await db.recipeDao.createVariation(
      parentRecipeId: v,
      name: 'Less sweet, vegan',
    );
    await db.versionDao.saveEdit(
      branchId: await mainBranch(v),
      lines: [
        VersionLine(
          position: 0,
          ingredientId: sugar,
          ingredientName: 'Sugar',
          op: Op.adjust,
          relativePct: -20,
        ),
      ],
      steps: const [],
    );
    await db.recipeDao.setFavourite(vv, true);
    await db.tagDao.setLabels(
      b,
      category: RecipeCategory.dessert,
      tagIds: const [],
    );

    final master = (await db.recipeDao.tree()).single;
    expect(master.favourite, isFalse);
    expect(master.own, isNull);
    final grand = master.descendants.last;
    expect(grand.recipe.id, vv);
    expect(grand.favourite, isTrue);
    expect(grand.parentName, 'Less sweet');
    expect(grand.familyCategory, 'dessert');
    expect(master.descendants.first.own!.lines.single.op, Op.adjust);

    final sub = await db.recipeDao.node(v);
    expect(sub.depth, 1);
    expect(sub.parentName, 'Brownie');
    expect(sub.familyCategory, 'dessert');
    expect(sub.descendants.map((n) => (n.recipe.id, n.depth)), [(vv, 2)]);

    // Archived variations stay in node() (the recipe page lists them).
    await db.recipeDao.setArchived(vv, true);
    expect((await db.recipeDao.node(v)).children, hasLength(1));
    expect(
      (await db.recipeDao.tree()).single.children.single.children,
      isEmpty,
    );
  });
}
