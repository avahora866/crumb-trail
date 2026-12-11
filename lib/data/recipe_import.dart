import '../domain/import_builder.dart';
import '../domain/models.dart';
import '../domain/recipe_parser.dart';
import '../domain/resolver.dart';
import 'database.dart';

/// Where a pasted recipe goes: a new master, or a new version on a branch of
/// an existing recipe.
class ImportContext {
  final Map<String, IngredientRow> catalogue; // by lower-case name
  final RecipeRow? recipe;
  final BranchRow? branch;
  final VersionData? head;

  /// For a variation: the chain of the parent version the head is built on.
  final List<VersionData> parentChain;

  const ImportContext({
    required this.catalogue,
    this.recipe,
    this.branch,
    this.head,
    this.parentChain = const [],
  });

  bool get isNew => recipe == null;
  bool get isVariation => parentChain.isNotEmpty;

  bool isNewIngredient(ParsedLine l) =>
      !catalogue.containsKey(l.name.trim().toLowerCase());
}

/// What saving would write, resolved for display.
class ImportPreview {
  final List<VersionLine> lines;
  final List<VersionStep> steps;
  final ResolvedRecipe result;

  /// The recipe as it is now (null for a new recipe).
  final ResolvedRecipe? current;

  const ImportPreview(this.lines, this.steps, this.result, this.current);
}

class RecipeImporter {
  RecipeImporter(this.db);
  final AppDatabase db;

  Future<ImportContext> context({int? recipeId, int? branchId}) async {
    final catalogue = {
      for (final i in await db.recipeDao.allIngredients())
        i.name.toLowerCase(): i,
    };
    if (recipeId == null) return ImportContext(catalogue: catalogue);
    final recipe = await db.recipeDao.recipe(recipeId);
    final branch = await db.versionDao.branch(branchId ?? recipe.mainBranchId!);
    final head = await db.versionDao.loadVersion(branch.headVersionId!);
    final chain = head.basedOnVersionId == null
        ? <VersionData>[]
        : await db.versionDao.loadChain(head.basedOnVersionId!);
    return ImportContext(
      catalogue: catalogue,
      recipe: recipe,
      branch: branch,
      head: head,
      parentChain: chain,
    );
  }

  /// Builds what would be saved. Ingredients not yet in the catalogue get
  /// negative placeholder ids (one per name, shared across sections).
  static ImportPreview preview(
    ImportContext ctx,
    ParsedRecipe p, {
    required bool relative,
  }) {
    final placeholders = <String, int>{};
    int idFor(ParsedLine l) {
      final key = l.name.trim().toLowerCase();
      return ctx.catalogue[key]?.id ??
          placeholders.putIfAbsent(key, () => -(placeholders.length + 1));
    }

    return _build(ctx, p, idFor, relative);
  }

  static ImportPreview _build(
    ImportContext ctx,
    ParsedRecipe p,
    int Function(ParsedLine) idFor,
    bool relative,
  ) {
    final (baseLines, baseSteps) = ImportBuilder.asBase(p, idFor, newStepKey);
    final head = ctx.head;
    VersionData own(List<VersionLine> lines, List<VersionStep> steps) =>
        VersionData(
          id: 0,
          recipeId: ctx.recipe?.id ?? 0,
          recipeName: ctx.recipe?.name ?? p.name,
          number: (head?.number ?? 0) + 1,
          basedOnVersionId: head?.basedOnVersionId,
          lines: lines,
          steps: steps,
        );

    if (head == null) {
      return ImportPreview(
        baseLines,
        baseSteps,
        Resolver.resolve([own(baseLines, baseSteps)]),
        null,
      );
    }
    final current = Resolver.resolve([...ctx.parentChain, head]);
    if (!ctx.isVariation) {
      final steps = ImportBuilder.reuseStepKeys(head.steps, baseSteps);
      return ImportPreview(
        baseLines,
        steps,
        Resolver.resolve([own(baseLines, steps)]),
        current,
      );
    }
    final (lines, steps) = ImportBuilder.asOverrides(
      Resolver.resolve(ctx.parentChain),
      baseLines,
      baseSteps,
      relative: relative,
      newKey: newStepKey,
    );
    return ImportPreview(
      lines,
      steps,
      Resolver.resolve([...ctx.parentChain, own(lines, steps)]),
      current,
    );
  }

  /// Creates missing ingredients and saves: a new master (returns its id) or
  /// a new version on the context's branch (returns the recipe id).
  Future<int> save(
    ImportContext ctx,
    ParsedRecipe p, {
    required bool relative,
    bool updateDescription = false,
  }) => db.transaction(() async {
    final missing = p.lines
        .where((l) => l.amount == null)
        .map((l) => l.name)
        .toList();
    if (missing.isNotEmpty) {
      throw StateError('Add an amount for: ${missing.join(', ')}');
    }
    final ids = <String, int>{};
    for (final l in p.lines) {
      final key = l.name.trim().toLowerCase();
      if (ids.containsKey(key)) continue;
      ids[key] = (await db.recipeDao.getOrCreateIngredient(
        l.name,
        defaultUnit: l.unit,
      )).id;
    }
    final built = _build(
      ctx,
      p,
      (l) => ids[l.name.trim().toLowerCase()]!,
      relative,
    );
    final message = p.notes.trim().isEmpty ? 'Pasted' : p.notes.trim();

    if (ctx.isNew) {
      return db.recipeDao.createMaster(
        name: p.name,
        description: p.description,
        calories: p.calories,
        protein: p.protein,
        message: message,
        lines: built.lines,
        steps: built.steps,
      );
    }
    await db.versionDao.saveEdit(
      branchId: ctx.branch!.id,
      lines: built.lines,
      steps: built.steps,
      message: message,
    );
    if (updateDescription && p.description.trim().isNotEmpty) {
      await db.recipeDao.setDescription(ctx.recipe!.id, p.description);
    }
    if (p.calories != null || p.protein != null) {
      // Values the paste doesn't state stay as they were.
      final current = await db.recipeDao.recipe(ctx.recipe!.id);
      await db.recipeDao.setNutrition(
        ctx.recipe!.id,
        calories: p.calories ?? current.calories,
        protein: p.protein ?? current.protein,
      );
    }
    return ctx.recipe!.id;
  });
}
