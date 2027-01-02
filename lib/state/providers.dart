import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/daos/bake_dao.dart';
import '../data/daos/recipe_dao.dart';
import '../data/daos/version_dao.dart';
import '../data/database.dart';
import '../domain/category.dart';
import '../domain/meal_plan.dart';
import '../domain/models.dart';
import 'recipe_groups.dart';
import 'settings.dart';

/// Where the app keeps its files. Overridden in main().
class AppPaths {
  final Directory docsDir;
  final String dbPath;
  const AppPaths({required this.docsDir, required this.dbPath});
}

final appPathsProvider = Provider<AppPaths>(
  (ref) => throw UnimplementedError('appPathsProvider must be overridden'),
);

/// Opens a fresh connection. Overridden in main() and in tests.
final databaseOpenerProvider = Provider<AppDatabase Function()>(
  (ref) =>
      throw UnimplementedError('databaseOpenerProvider must be overridden'),
);

class DatabaseNotifier extends Notifier<AppDatabase> {
  @override
  AppDatabase build() {
    final db = ref.watch(databaseOpenerProvider)();
    var closed = false;
    ref.onDispose(() {
      if (!closed) db.close();
      closed = true;
    });
    return db;
  }

  /// Closes the database, runs [whileClosed] (e.g. replace the file), then
  /// reopens it and restarts all app state that depends on it.
  Future<void> reopen(Future<void> Function() whileClosed) async {
    await state.close();
    try {
      await whileClosed();
    } finally {
      ref.invalidateSelf();
    }
  }
}

final databaseProvider = NotifierProvider<DatabaseNotifier, AppDatabase>(
  DatabaseNotifier.new,
);

/// Increments on every committed write, so read providers refetch.
class DbRevision extends Notifier<int> {
  @override
  int build() {
    final db = ref.watch(databaseProvider);
    final sub = db.tableUpdates().listen((_) => state++);
    ref.onDispose(sub.cancel);
    return 0;
  }
}

final dbRevisionProvider = NotifierProvider<DbRevision, int>(DbRevision.new);

/// The database, re-read whenever it changes.
AppDatabase watchDb(Ref ref) {
  ref.watch(dbRevisionProvider);
  return ref.watch(databaseProvider);
}

// ------------------------------------------------------------------- tree

class BoolNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle() => state = !state;
}

final showArchivedProvider = NotifierProvider<BoolNotifier, bool>(
  BoolNotifier.new,
);

/// Show only recipes never baked, on top of the chip selected (kept while the
/// app runs).
final untriedOnlyProvider = NotifierProvider<BoolNotifier, bool>(
  BoolNotifier.new,
);

/// Home search text (kept while the app runs).
class HomeQuery extends Notifier<String> {
  @override
  String build() => '';
  void set(String q) => state = q;
}

final homeQueryProvider = NotifierProvider<HomeQuery, String>(HomeQuery.new);

/// The home chip selected (kept while the app runs).
class HomeFilterNotifier extends Notifier<HomeFilter> {
  @override
  HomeFilter build() => const AllFilter();
  void select(HomeFilter f) => state = f;
}

final homeFilterProvider = NotifierProvider<HomeFilterNotifier, HomeFilter>(
  HomeFilterNotifier.new,
);

final treeProvider = FutureProvider((ref) {
  final db = watchDb(ref);
  return db.recipeDao.tree(includeArchived: ref.watch(showArchivedProvider));
});

// ----------------------------------------------------------------- recipe

/// The branch being viewed and edited for a recipe; null = main.
class SelectedBranch extends Notifier<int?> {
  SelectedBranch(this.recipeId);
  final int recipeId;

  @override
  int? build() => null;

  void select(int? branchId) => state = branchId;
}

final selectedBranchProvider =
    NotifierProvider.family<SelectedBranch, int?, int>(SelectedBranch.new);

class RecipeView {
  final RecipeRow recipe;
  final RecipeRow? parent;
  final List<BranchRow> branches;
  final BranchRow branch;
  final VersionRow head;
  final ResolvedRecipe resolved;

  /// Non-null while the parent's main is ahead, including an update the
  /// user rejected ([BehindInfo.rejected]).
  final BehindInfo? behind;
  final bool hasChildren;

  /// The family's category and tag names (set on the master).
  final RecipeCategory? category;
  final List<String> tags;

  /// Latest rating of this recipe's bakes.
  final int? lastRating;

  /// This recipe with every variation below it (archived ones included).
  final RecipeNode? node;

  const RecipeView({
    required this.recipe,
    required this.parent,
    required this.branches,
    required this.branch,
    required this.head,
    required this.resolved,
    required this.behind,
    required this.hasChildren,
    this.category,
    this.tags = const [],
    this.lastRating,
    this.node,
  });

  bool get isMaster => recipe.parentRecipeId == null;
  bool get onMain => branch.id == recipe.mainBranchId;
  bool get canEdit => branch.status == 'active';

  /// Every variation below this recipe, depth first, children A–Z.
  List<RecipeNode> get variations => node?.descendants.toList() ?? const [];
}

final recipeViewProvider = FutureProvider.family<RecipeView, int>((
  ref,
  recipeId,
) async {
  final db = watchDb(ref);
  final selected = ref.watch(selectedBranchProvider(recipeId));
  final recipe = await db.recipeDao.recipe(recipeId);
  final parent = recipe.parentRecipeId == null
      ? null
      : await db.recipeDao.recipe(recipe.parentRecipeId!);
  final branches = await db.versionDao.branchesFor(
    recipeId,
    includeAbandoned: true,
  );
  final branch = branches.firstWhere(
    (b) => b.id == (selected ?? recipe.mainBranchId),
    orElse: () => branches.firstWhere((b) => b.id == recipe.mainBranchId),
  );
  final head = await db.versionDao.versionRow(branch.headVersionId!);
  final children = await db.recipeDao.childrenOf(recipeId);
  final ratings = await db.bakeDao.lastRatingByRecipe();
  final (category, tags) = await db.tagDao.labelsFor(recipeId);
  final node = await db.recipeDao.node(recipeId);
  return RecipeView(
    recipe: recipe,
    parent: parent,
    branches: branches,
    branch: branch,
    head: head,
    resolved: await db.versionDao.resolve(head.id),
    behind: await db.versionDao.behindInfo(recipeId, includeRejected: true),
    hasChildren: children.isNotEmpty,
    category: category,
    tags: [for (final t in tags) t.name],
    lastRating: ratings[recipeId],
    node: node,
  );
});

class BranchHistory {
  final BranchRow branch;
  final bool isMain;
  final List<VersionRow> versions;

  /// The version this branch was forked from, if it was not created on it.
  final VersionRow? forkedFrom;

  const BranchHistory(this.branch, this.isMain, this.versions, this.forkedFrom);
}

final historyProvider = FutureProvider.family<List<BranchHistory>, int>((
  ref,
  recipeId,
) async {
  final db = watchDb(ref);
  final recipe = await db.recipeDao.recipe(recipeId);
  final branches = await db.versionDao.branchesFor(
    recipeId,
    includeAbandoned: true,
  );
  final out = <BranchHistory>[];
  for (final b in branches) {
    final versions = await db.versionDao.historyFor(b.id);
    VersionRow? forkedFrom;
    if (b.id != recipe.mainBranchId) {
      final forkId = versions.isEmpty
          ? b.headVersionId
          : versions.last.parentVersionId;
      if (forkId != null) forkedFrom = await db.versionDao.versionRow(forkId);
    }
    out.add(
      BranchHistory(b, b.id == recipe.mainBranchId, versions, forkedFrom),
    );
  }
  return out;
});

final bakesProvider = FutureProvider.family<List<BakeEntry>, int>((
  ref,
  recipeId,
) {
  return watchDb(ref).bakeDao.bakesForRecipe(recipeId);
});

final bakeProvider = FutureProvider.family<BakeEntry, int>((ref, bakeId) {
  return watchDb(ref).bakeDao.bake(bakeId);
});

final ingredientsProvider = FutureProvider<List<IngredientRow>>((ref) {
  return watchDb(ref).recipeDao.allIngredients();
});

// --------------------------------------------------------------- settings

class SettingsNotifier extends AsyncNotifier<AppSettings> {
  SettingsStore get _store => SettingsStore(ref.read(appPathsProvider).docsDir);

  @override
  Future<AppSettings> build() => _store.load();

  Future<void> change(AppSettings Function(AppSettings) edit) async {
    final next = edit(state.value ?? const AppSettings());
    state = AsyncData(next);
    await _store.save(next);
  }
}

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

// ---------------------------------------------------------------- viewing

final versionViewProvider =
    FutureProvider.family<(ResolvedRecipe, VersionRow), int>((ref, id) async {
      final db = watchDb(ref);
      return (
        await db.versionDao.resolve(id),
        await db.versionDao.versionRow(id),
      );
    });

/// A version's own lines resolved on another parent version (not saved).
final previewProvider =
    FutureProvider.family<ResolvedRecipe, (int own, int base)>((ref, k) {
      return watchDb(ref).versionDao.resolveOnBase(k.$1, k.$2);
    });

/// One side of a comparison: `v{versionId}`, `b{bakeId}` or
/// `p{ownVersionId}-{baseVersionId}` (a preview).
class CompareItem {
  final String title;
  final String subtitle;
  final ResolvedRecipe resolved;
  final int? rating;
  const CompareItem(this.title, this.subtitle, this.resolved, {this.rating});
}

final compareItemProvider = FutureProvider.family<CompareItem, String>((
  ref,
  spec,
) async {
  final db = watchDb(ref);
  final kind = spec.isEmpty ? '' : spec[0];
  final rest = spec.length > 1 ? spec.substring(1) : '';
  switch (kind) {
    case 'v':
      final id = int.parse(rest);
      final r = await db.versionDao.resolve(id);
      final row = await db.versionDao.versionRow(id);
      return CompareItem(r.chain.last.label, row.message ?? '', r);
    case 'b':
      final b = await db.bakeDao.bake(int.parse(rest));
      return CompareItem(
        'Bake ${DateFormat('d MMM yyyy, HH:mm').format(b.bakedAt)}',
        b.chainLabel,
        b.snapshot,
        rating: b.row.rating,
      );
    case 'p':
      final parts = rest.split('-').map(int.parse).toList();
      final r = await db.versionDao.resolveOnBase(parts[0], parts[1]);
      return CompareItem('Preview', r.chain.map((c) => c.label).join(' → '), r);
  }
  throw ArgumentError('Unknown comparison item "$spec"');
});

// ------------------------------------------------------------------ ideas

/// Tag the ideas list is filtered by; null = all ideas.
class IdeaTagFilter extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? tag) => state = tag;
}

final ideaTagFilterProvider = NotifierProvider<IdeaTagFilter, String?>(
  IdeaTagFilter.new,
);

final ideasProvider = FutureProvider(
  (ref) =>
      watchDb(ref).ideaDao.listIdeas(tag: ref.watch(ideaTagFilterProvider)),
);

/// Tags in use plus the defaults ('Meal', 'Dessert', 'Meal prep breakfast',
/// 'Meal prep lunch').
final ideaTagsProvider = FutureProvider(
  (ref) => watchDb(ref).ideaDao.allTags(),
);

// ------------------------------------------------------------ recipe tags

/// Every recipe tag, A–Z.
final recipeTagsProvider = FutureProvider(
  (ref) => watchDb(ref).tagDao.allTags(),
);

// ------------------------------------------------------------- meal plans

/// The current time. Overridden in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Today as a day number. [refresh] it when the date may have changed.
class Today extends Notifier<int> {
  @override
  int build() => dayOf(ref.watch(clockProvider)());

  /// Reads the clock again and returns today.
  int refresh() => state = dayOf(ref.read(clockProvider)());
}

final todayProvider = NotifierProvider<Today, int>(Today.new);

final plansProvider = FutureProvider((ref) => watchDb(ref).planDao.plans());

final scheduleProvider = FutureProvider(
  (ref) => watchDb(ref).planDao.schedule(),
);

/// The plan running now and the one lined up, each with the day it ends
/// (null while it repeats).
final planRunsProvider = FutureProvider((ref) async {
  final dao = watchDb(ref).planDao;
  return [
    for (final r in await dao.runs(ref.watch(todayProvider)))
      (run: r, lastDay: dao.lastDay(r)),
  ];
});

/// Every recipe's name by id, archived ones included.
final recipeNamesProvider = FutureProvider(
  (ref) async => {
    for (final r in await watchDb(ref).recipeDao.allRecipes()) r.id: r.name,
  },
);

/// Recipes that can be picked for a plan: everything not archived.
final pickableRecipesProvider = FutureProvider(
  (ref) => watchDb(ref).recipeDao.tree(),
);
