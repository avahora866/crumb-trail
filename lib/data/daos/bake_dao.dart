import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/models.dart';
import '../database.dart';

part 'bake_dao.g.dart';

/// A bake with its frozen snapshot decoded.
class BakeEntry {
  final BakeRow row;
  final ResolvedRecipe snapshot;

  const BakeEntry(this.row, this.snapshot);

  DateTime get bakedAt => DateTime.fromMillisecondsSinceEpoch(row.bakedAt);
  String get chainLabel => snapshot.chain.map((c) => c.label).join(' → ');
}

/// Bake log. A bake freezes what was made, so later cascades never rewrite
/// what a past rating refers to.
@DriftAccessor(tables: [Bakes, BakeChains, RecipeVersions])
class BakeDao extends DatabaseAccessor<AppDatabase> with _$BakeDaoMixin {
  BakeDao(super.attachedDatabase);

  /// "I made this": resolves [leafVersionId] (a main head or any branch head),
  /// writes one bake_chain row per level and stores the resolved recipe as
  /// JSON, in one transaction.
  Future<int> logBake({
    required int leafVersionId,
    int? rating,
    String? notes,
    int? bakedAt,
  }) => transaction(() async {
    if (rating != null && (rating < 1 || rating > 10)) {
      throw ArgumentError('Rating must be 1-10');
    }
    final resolved = await attachedDatabase.versionDao.resolve(leafVersionId);
    final id = await into(bakes).insert(
      BakesCompanion.insert(
        leafVersionId: leafVersionId,
        bakedAt: bakedAt ?? attachedDatabase.now(),
        rating: Value(rating),
        notes: Value(notes?.trim().isEmpty ?? true ? null : notes!.trim()),
        resolvedSnapshot: jsonEncode(resolved.toJson()),
      ),
    );
    await batch((b) {
      for (final c in resolved.chain) {
        b.insert(
          bakeChains,
          BakeChainsCompanion.insert(
            bakeId: id,
            depth: c.depth,
            versionId: c.versionId,
          ),
        );
      }
    });
    return id;
  });

  BakeEntry _entry(BakeRow r) => BakeEntry(
    r,
    ResolvedRecipe.fromJson(
      (jsonDecode(r.resolvedSnapshot) as Map).cast<String, Object?>(),
    ),
  );

  Future<BakeEntry> bake(int id) async =>
      _entry(await (select(bakes)..where((b) => b.id.equals(id))).getSingle());

  /// Bakes whose leaf version belongs to [recipeId], newest first.
  Future<List<BakeEntry>> bakesForRecipe(int recipeId) async {
    final q =
        select(bakes).join([
            innerJoin(
              recipeVersions,
              recipeVersions.id.equalsExp(bakes.leafVersionId),
            ),
          ])
          ..where(recipeVersions.recipeId.equals(recipeId))
          ..orderBy([
            OrderingTerm.desc(bakes.bakedAt),
            OrderingTerm.desc(bakes.id),
          ]);
    final rows = await q.get();
    return [for (final r in rows) _entry(r.readTable(bakes))];
  }

  Future<List<BakeChainRow>> chainOf(int bakeId) =>
      (select(bakeChains)
            ..where((c) => c.bakeId.equals(bakeId))
            ..orderBy([(c) => OrderingTerm.asc(c.depth)]))
          .get();

  /// Rating of the most recent rated bake, per recipe.
  Future<Map<int, int>> lastRatingByRecipe() async {
    final q =
        select(bakes).join([
            innerJoin(
              recipeVersions,
              recipeVersions.id.equalsExp(bakes.leafVersionId),
            ),
          ])
          ..where(bakes.rating.isNotNull())
          ..orderBy([
            OrderingTerm.asc(bakes.bakedAt),
            OrderingTerm.asc(bakes.id),
          ]);
    final out = <int, int>{};
    for (final r in await q.get()) {
      out[r.readTable(recipeVersions).recipeId] = r.readTable(bakes).rating!;
    }
    return out;
  }

  /// Recipe id → time (ms) of its most recent bake.
  Future<Map<int, int>> lastBakedAtByRecipe() async {
    final latest = bakes.bakedAt.max();
    final q =
        selectOnly(bakes).join([
            innerJoin(
              recipeVersions,
              recipeVersions.id.equalsExp(bakes.leafVersionId),
              useColumns: false,
            ),
          ])
          ..addColumns([recipeVersions.recipeId, latest])
          ..groupBy([recipeVersions.recipeId]);
    return {
      for (final r in await q.get())
        r.read(recipeVersions.recipeId)!: r.read(latest)!,
    };
  }

  Future<void> deleteBake(int id) => transaction(() async {
    await (delete(bakeChains)..where((c) => c.bakeId.equals(id))).go();
    await (delete(bakes)..where((b) => b.id.equals(id))).go();
  });
}
