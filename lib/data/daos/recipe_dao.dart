import 'package:drift/drift.dart';

import '../../domain/models.dart';
import '../database.dart';
import '../link.dart';

part 'recipe_dao.g.dart';

/// One card on the recipe tree.
class RecipeNode {
  final RecipeRow recipe;
  final int depth;
  final int? headNumber;
  final int? lastRating;
  final String? behindLabel;
  final List<RecipeNode> children;

  /// Time (ms) of the latest bake of this recipe or any recipe below it,
  /// archived ones included.
  final int? lastBakedAt;

  /// The family's tags (set on the master), A–Z. Empty on variations.
  final List<String> tags;

  /// The parent's name; null on a master.
  final String? parentName;

  /// The family's category key (the master's), on masters and variations.
  final String? familyCategory;

  /// A variation's main head with its own overrides (what it changes from
  /// its parent); null on a master.
  final VersionData? own;

  const RecipeNode({
    required this.recipe,
    required this.depth,
    required this.headNumber,
    required this.lastRating,
    required this.behindLabel,
    required this.children,
    this.tags = const [],
    this.lastBakedAt,
    this.parentName,
    this.familyCategory,
    this.own,
  });

  bool get isMaster => recipe.parentRecipeId == null;

  /// Starred, on a master or a variation.
  bool get favourite => recipe.favourite;

  /// Baked at least once, itself or through a variation below it.
  bool get tried => lastBakedAt != null;

  /// This node and every node below it, depth first.
  Iterable<RecipeNode> get selfAndBelow sync* {
    yield this;
    for (final c in children) {
      yield* c.selfAndBelow;
    }
  }

  /// Every variation below this node, depth first.
  Iterable<RecipeNode> get descendants => selfAndBelow.skip(1);
}

/// Recipes (the inheritance tree) and the ingredient catalogue.
@DriftAccessor(
  tables: [
    Ingredients,
    Recipes,
    Branches,
    RecipeVersions,
    VersionLines,
    VersionSteps,
    Bakes,
    BakeChains,
  ],
)
class RecipeDao extends DatabaseAccessor<AppDatabase> with _$RecipeDaoMixin {
  RecipeDao(super.attachedDatabase);

  // ------------------------------------------------------------ ingredients

  Future<List<IngredientRow>> allIngredients() =>
      (select(ingredients)..orderBy([(i) => OrderingTerm.asc(i.name)])).get();

  /// Finds an ingredient by name (case-insensitive) or creates it.
  Future<IngredientRow> getOrCreateIngredient(
    String name, {
    String defaultUnit = 'g',
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError('Ingredient name is empty');
    final existing =
        await (select(ingredients)
              ..where((i) => i.name.lower().equals(trimmed.toLowerCase())))
            .getSingleOrNull();
    if (existing != null) return existing;
    final id = await into(ingredients).insert(
      IngredientsCompanion.insert(
        name: trimmed,
        defaultUnit: Value(defaultUnit),
      ),
    );
    return (select(ingredients)..where((i) => i.id.equals(id))).getSingle();
  }

  /// Renaming has no effect on overrides: they target the id.
  Future<void> renameIngredient(int id, String name) =>
      (update(ingredients)..where((i) => i.id.equals(id))).write(
        IngredientsCompanion(name: Value(name.trim())),
      );

  // ---------------------------------------------------------------- recipes

  Future<RecipeRow> recipe(int id) =>
      (select(recipes)..where((r) => r.id.equals(id))).getSingle();

  Future<List<RecipeRow>> allRecipes() =>
      (select(recipes)..orderBy([(r) => OrderingTerm.asc(r.name)])).get();

  Future<List<RecipeRow>> childrenOf(int id) =>
      (select(recipes)..where((r) => r.parentRecipeId.equals(id))).get();

  /// Creates a master with a main branch and v1 holding [lines] and [steps].
  Future<int> createMaster({
    required String name,
    String? description,
    int? calories,
    double? protein,
    String? sourceLink,
    String? message,
    List<VersionLine> lines = const [],
    List<VersionStep> steps = const [],
  }) => _createRecipe(
    name: name,
    parentRecipeId: null,
    description: description,
    calories: calories,
    protein: protein,
    sourceLink: sourceLink,
    message: message,
    lines: lines,
    steps: steps,
  );

  /// Creates a variation with a main branch and an empty v1 built on the
  /// parent's current main head (no overrides = identical to the parent).
  Future<int> createVariation({
    required int parentRecipeId,
    required String name,
  }) => _createRecipe(
    name: name,
    parentRecipeId: parentRecipeId,
    lines: const [],
    steps: const [],
  );

  Future<int> _createRecipe({
    required String name,
    required int? parentRecipeId,
    required List<VersionLine> lines,
    required List<VersionStep> steps,
    String? description,
    int? calories,
    double? protein,
    String? sourceLink,
    String? message,
  }) => transaction(() async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError('Recipe name is empty');
    int? basedOn;
    if (parentRecipeId != null) {
      final parentHead = await attachedDatabase.versionDao.mainHead(
        parentRecipeId,
      );
      if (parentHead == null) throw StateError('Parent has no versions');
      basedOn = parentHead.id;
    }
    final now = attachedDatabase.now();
    final recipeId = await into(recipes).insert(
      RecipesCompanion.insert(
        name: trimmed,
        parentRecipeId: Value(parentRecipeId),
        description: Value(_blankToNull(description)),
        calories: Value(calories),
        protein: Value(protein),
        sourceLink: Value(cleanLink(sourceLink)),
        createdAt: now,
      ),
    );
    final branchId = await into(branches).insert(
      BranchesCompanion.insert(
        recipeId: recipeId,
        name: 'main',
        createdAt: now,
      ),
    );
    final versionId = await attachedDatabase.versionDao.insertVersion(
      recipeId: recipeId,
      branchId: branchId,
      parentVersionId: null,
      basedOnVersionId: basedOn,
      message:
          _blankToNull(message) ??
          (parentRecipeId == null ? 'Created' : 'Created variation'),
      lines: lines,
      steps: steps,
    );
    await (update(branches)..where((b) => b.id.equals(branchId))).write(
      BranchesCompanion(headVersionId: Value(versionId)),
    );
    await (update(recipes)..where((r) => r.id.equals(recipeId))).write(
      RecipesCompanion(mainBranchId: Value(branchId)),
    );
    return recipeId;
  });

  /// True if [candidateId] is [recipeId] itself or one of its descendants.
  /// A recipe cannot pick itself or a descendant as parent.
  Future<bool> isSelfOrDescendant(int recipeId, int candidateId) async {
    int? id = candidateId;
    final seen = <int>{};
    while (id != null && seen.add(id)) {
      if (id == recipeId) return true;
      id = (await recipe(id)).parentRecipeId;
    }
    return false;
  }

  Future<void> rename(int id, String name) =>
      (update(recipes)..where((r) => r.id.equals(id))).write(
        RecipesCompanion(name: Value(name.trim())),
      );

  Future<void> setDescription(int id, String? description) =>
      (update(recipes)..where((r) => r.id.equals(id))).write(
        RecipesCompanion(description: Value(_blankToNull(description))),
      );

  /// Sets the calories (kcal) and protein (g) of one serving; null clears.
  Future<void> setNutrition(int id, {int? calories, double? protein}) {
    if ((calories ?? 0) < 0 || (protein ?? 0) < 0) {
      throw ArgumentError('Calories and protein cannot be negative');
    }
    return (update(recipes)..where((r) => r.id.equals(id))).write(
      RecipesCompanion(calories: Value(calories), protein: Value(protein)),
    );
  }

  /// Sets where a master's idea came from; blank clears it. Variations have
  /// no link of their own.
  Future<void> setSourceLink(int id, String? link) async {
    if ((await recipe(id)).parentRecipeId != null) {
      throw StateError('Only a main recipe has a source link');
    }
    await (update(recipes)..where((r) => r.id.equals(id))).write(
      RecipesCompanion(sourceLink: Value(cleanLink(link))),
    );
  }

  static String? _blankToNull(String? s) =>
      s == null || s.trim().isEmpty ? null : s.trim();

  Future<void> setArchived(int id, bool archived) =>
      (update(recipes)..where((r) => r.id.equals(id))).write(
        RecipesCompanion(archived: Value(archived)),
      );

  Future<void> setFavourite(int id, bool favourite) =>
      (update(recipes)..where((r) => r.id.equals(id))).write(
        RecipesCompanion(favourite: Value(favourite)),
      );

  /// Why a recipe cannot be deleted, or null if it can.
  Future<String?> deleteBlocker(int id) async {
    if ((await childrenOf(id)).isNotEmpty) {
      return 'It has variations. Archive it instead.';
    }
    final bakeCount = bakes.id.count();
    final q =
        selectOnly(bakes).join([
            innerJoin(
              recipeVersions,
              recipeVersions.id.equalsExp(bakes.leafVersionId),
            ),
          ])
          ..addColumns([bakeCount])
          ..where(recipeVersions.recipeId.equals(id));
    final n = await q.map((r) => r.read(bakeCount)).getSingle();
    if ((n ?? 0) > 0) return 'It has bakes. Archive it instead.';
    if (await attachedDatabase.planDao.usesRecipe(id)) {
      return 'It is in a meal plan. Archive it instead.';
    }
    return null;
  }

  /// Deletes a leaf recipe with no bakes that is in no meal plan, with all
  /// its branches and versions.
  Future<void> deleteRecipe(int id) => transaction(() async {
    final blocker = await deleteBlocker(id);
    if (blocker != null) throw StateError(blocker);
    final versionIds = recipeVersions.id;
    final ids =
        await (selectOnly(recipeVersions)
              ..addColumns([versionIds])
              ..where(recipeVersions.recipeId.equals(id)))
            .map((r) => r.read(versionIds)!)
            .get();
    await (update(recipes)..where((r) => r.id.equals(id))).write(
      const RecipesCompanion(mainBranchId: Value(null)),
    );
    await (update(branches)..where((b) => b.recipeId.equals(id))).write(
      const BranchesCompanion(headVersionId: Value(null)),
    );
    await (delete(versionLines)..where((l) => l.versionId.isIn(ids))).go();
    await (delete(versionSteps)..where((s) => s.versionId.isIn(ids))).go();
    // Clear history links inside the recipe before deleting its versions.
    await (update(recipeVersions)..where((v) => v.recipeId.equals(id))).write(
      const RecipeVersionsCompanion(parentVersionId: Value(null)),
    );
    await (delete(recipeVersions)..where((v) => v.recipeId.equals(id))).go();
    await (delete(branches)..where((b) => b.recipeId.equals(id))).go();
    final tags = attachedDatabase.recipeTags;
    await (delete(tags)..where((t) => t.recipeId.equals(id))).go();
    await (delete(recipes)..where((r) => r.id.equals(id))).go();
  });

  /// Masters as top-level nodes with variations nested under them.
  Future<List<RecipeNode>> tree({bool includeArchived = false}) async {
    final b = await _TreeBuilder.load(this, includeArchived: includeArchived);
    return [
      for (final r in b.byParent[null] ?? const <RecipeRow>[])
        await b.build(r, 0, null, r.category),
    ];
  }

  /// [id] as a node with every variation below it, archived ones included.
  /// Depths count from the master.
  Future<RecipeNode> node(int id) async {
    final b = await _TreeBuilder.load(this, includeArchived: true);
    final chain = <RecipeRow>[];
    RecipeRow? r = b.byId[id];
    while (r != null) {
      chain.insert(0, r);
      r = r.parentRecipeId == null ? null : b.byId[r.parentRecipeId!];
    }
    final self = chain.last;
    final parent = chain.length > 1 ? chain[chain.length - 2] : null;
    return b.build(self, chain.length - 1, parent?.name, chain.first.category);
  }
}

/// Loads what every node needs once, then builds nodes recursively.
class _TreeBuilder {
  _TreeBuilder._(this.dao);
  final RecipeDao dao;
  final byParent = <int?, List<RecipeRow>>{};

  /// Latest bake of each recipe or any recipe below it. Counts archived
  /// variations, which [byParent] may leave out.
  final familyLastBakes = <int, int>{};
  final byId = <int, RecipeRow>{};
  late final Map<int, int> lastRatings;
  late final Map<int, List<String>> tagNames;
  late final Map<int, IngredientRow> ingredients;

  static Future<_TreeBuilder> load(
    RecipeDao dao, {
    required bool includeArchived,
  }) async {
    final b = _TreeBuilder._(dao);
    final db = dao.attachedDatabase;
    b.lastRatings = await db.bakeDao.lastRatingByRecipe();
    final lastBakes = await db.bakeDao.lastBakedAtByRecipe();
    b.tagNames = await db.tagDao.tagNamesByRecipe();
    b.ingredients = await db.versionDao.ingredientMap();
    for (final r in await dao.allRecipes()) {
      b.byId[r.id] = r;
      if (r.archived && !includeArchived) continue;
      b.byParent.putIfAbsent(r.parentRecipeId, () => []).add(r);
    }
    for (final MapEntry(key: id, value: bakedAt) in lastBakes.entries) {
      for (var r = b.byId[id]; r != null; r = b.byId[r.parentRecipeId]) {
        final t = b.familyLastBakes[r.id];
        if (t == null || bakedAt > t) b.familyLastBakes[r.id] = bakedAt;
      }
    }
    return b;
  }

  Future<RecipeNode> build(
    RecipeRow r,
    int depth,
    String? parentName,
    String? category,
  ) async {
    final versionDao = dao.attachedDatabase.versionDao;
    final head = await versionDao.mainHead(r.id);
    final behind = await versionDao.behindInfo(r.id);
    final children = [
      for (final c in byParent[r.id] ?? const <RecipeRow>[])
        await build(c, depth + 1, r.name, category),
    ];
    return RecipeNode(
      recipe: r,
      depth: depth,
      headNumber: head?.number,
      lastRating: lastRatings[r.id],
      behindLabel: behind?.label,
      tags: tagNames[r.id] ?? const [],
      children: children,
      lastBakedAt: familyLastBakes[r.id],
      parentName: parentName,
      familyCategory: category,
      own: r.parentRecipeId == null || head == null
          ? null
          : await versionDao.loadVersion(head.id, ingredientsById: ingredients),
    );
  }
}
