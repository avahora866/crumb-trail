import 'package:crumb_trail/domain/models.dart';
import 'package:crumb_trail/domain/resolver.dart';
import 'package:crumb_trail/domain/version_diff.dart';
import 'package:flutter_test/flutter_test.dart';

// Ingredient ids.
const sugar = 1, butter = 2, flour = 3, biscoff = 4, whiteChoc = 5;
const margarine = 6, vanilla = 7, eggs = 8;
const names = {
  sugar: 'Sugar',
  butter: 'Butter',
  flour: 'Flour',
  biscoff: 'Biscoff spread',
  whiteChoc: 'White chocolate',
  margarine: 'Margarine',
  vanilla: 'Vanilla',
  eggs: 'Eggs',
};

var _pos = 0;
VersionLine l(
  Op op,
  int ing, {
  double? amount,
  double? pct,
  int? replaces,
  String section = 'main',
  String? unit,
}) => VersionLine(
  position: _pos++,
  section: section,
  ingredientId: ing,
  ingredientName: names[ing]!,
  op: op,
  amount: amount,
  unit: unit,
  relativePct: pct,
  replacesIngredientId: replaces,
  replacesIngredientName: replaces == null ? null : names[replaces],
);

VersionStep s(StepOp op, String key, [String? text, String? after]) =>
    VersionStep(
      stepKey: key,
      op: op,
      text: text,
      afterStepKey: after,
      position: _pos++,
    );

VersionData v(
  int id,
  String recipe,
  int number, {
  int? basedOn,
  List<VersionLine> lines = const [],
  List<VersionStep> steps = const [],
}) => VersionData(
  id: id,
  recipeId: recipe.hashCode,
  recipeName: recipe,
  number: number,
  basedOnVersionId: basedOn,
  lines: lines,
  steps: steps,
);

final brownieV7 = v(
  70,
  'Brownie',
  7,
  lines: [
    l(Op.base, butter, amount: 150),
    l(Op.base, sugar, amount: 200),
    l(Op.base, flour, amount: 100),
    l(Op.base, eggs, amount: 3, unit: 'pcs'),
  ],
  steps: [
    s(StepOp.base, 'melt', 'Melt butter'),
    s(StepOp.base, 'mix', 'Mix in sugar'),
    s(StepOp.base, 'bake', 'Bake 25 min'),
  ],
);

final biscoffV3 = v(
  30,
  'Biscoff brownie',
  3,
  basedOn: 70,
  lines: [l(Op.adjust, sugar, pct: -20), l(Op.add, biscoff, amount: 100)],
);

final whiteChocV1 = v(
  11,
  'White choc Biscoff brownie',
  1,
  basedOn: 30,
  lines: [l(Op.adjust, sugar, pct: -10), l(Op.add, whiteChoc, amount: 80)],
);

double amountOf(ResolvedRecipe r, int ing, [String section = 'main']) =>
    r.lineFor(LineKey(section, ing))!.amount;

void main() {
  group('ChainBuilder', () {
    final all = {
      for (final x in [brownieV7, biscoffV3, whiteChocV1]) x.id: x,
    };

    test('walks to master and reverses', () {
      final chain = ChainBuilder.build(11, (id) => all[id]!);
      expect(chain.map((c) => c.id), [70, 30, 11]);
    });

    test('detects cycles', () {
      final a = v(1, 'A', 1, basedOn: 2);
      final b = v(2, 'B', 1, basedOn: 1);
      final m = {1: a, 2: b};
      expect(() => ChainBuilder.build(1, (id) => m[id]!), throwsStateError);
    });
  });

  group('Resolver', () {
    test('master only', () {
      final r = Resolver.resolve([brownieV7]);
      expect(r.lines.map((x) => x.ingredientId), [butter, sugar, flour, eggs]);
      expect(amountOf(r, sugar), 200);
      expect(r.lines.every((x) => x.depth == 0 && x.fixed), isTrue);
      expect(r.steps.map((x) => x.key), ['melt', 'mix', 'bake']);
      expect(r.warnings, isEmpty);
    });

    test('one variation: adjust and add', () {
      final r = Resolver.resolve([brownieV7, biscoffV3]);
      expect(amountOf(r, sugar), closeTo(160, 1e-9));
      expect(amountOf(r, biscoff), 100);
      final s = r.lineFor(const LineKey('main', sugar))!;
      expect(s.fixed, isFalse);
      expect(s.depth, 1);
      expect(s.lastPct, -20);
      expect(r.lineFor(const LineKey('main', butter))!.depth, 0);
    });

    test('three levels: relative ops compose', () {
      final r = Resolver.resolve([brownieV7, biscoffV3, whiteChocV1]);
      expect(amountOf(r, sugar), closeTo(144, 1e-9));
      expect(amountOf(r, whiteChoc), 80);
      expect(amountOf(r, biscoff), 100);
      expect(r.chain.map((c) => c.label), [
        'Brownie v7',
        'Biscoff brownie v3',
        'White choc Biscoff brownie v1',
      ]);
    });

    test('relative adjustments follow a master change', () {
      final brownieV9 = v(
        90,
        'Brownie',
        9,
        lines: [l(Op.base, sugar, amount: 250)],
      );
      final biscoffOnV9 = v(
        31,
        'Biscoff brownie',
        4,
        basedOn: 90,
        lines: [l(Op.adjust, sugar, pct: -20)],
      );
      final r = Resolver.resolve([brownieV9, biscoffOnV9]);
      expect(amountOf(r, sugar), closeTo(200, 1e-9));
    });

    test('set breaks the cascade until a lower level adjusts again', () {
      final mid = v(
        40,
        'Mid',
        1,
        basedOn: 70,
        lines: [l(Op.set, sugar, amount: 120)],
      );
      final leaf = v(
        41,
        'Leaf',
        1,
        basedOn: 40,
        lines: [l(Op.adjust, sugar, pct: 50)],
      );
      final r1 = Resolver.resolve([brownieV7, mid]);
      expect(amountOf(r1, sugar), 120);
      expect(r1.lineFor(const LineKey('main', sugar))!.fixed, isTrue);

      // Master doubles sugar: the set level does not follow.
      final bigMaster = v(
        71,
        'Brownie',
        8,
        lines: [l(Op.base, sugar, amount: 400)],
      );
      final midOnBig = v(
        42,
        'Mid',
        2,
        basedOn: 71,
        lines: [l(Op.set, sugar, amount: 120)],
      );
      expect(amountOf(Resolver.resolve([bigMaster, midOnBig]), sugar), 120);

      final r2 = Resolver.resolve([brownieV7, mid, leaf]);
      expect(amountOf(r2, sugar), closeTo(180, 1e-9));
      expect(r2.lineFor(const LineKey('main', sugar))!.fixed, isFalse);
    });

    test('replace keeps parent amount and position unless amount given', () {
      final variation = v(
        50,
        'Vegan',
        1,
        basedOn: 70,
        lines: [l(Op.replace, margarine, replaces: butter)],
      );
      final r = Resolver.resolve([brownieV7, variation]);
      expect(r.lineFor(const LineKey('main', butter)), isNull);
      expect(amountOf(r, margarine), 150);
      // Stays first, where butter was.
      expect(r.lines.first.ingredientId, margarine);

      final withAmount = v(
        51,
        'Vegan',
        2,
        basedOn: 70,
        lines: [l(Op.replace, margarine, replaces: butter, amount: 130)],
      );
      expect(
        amountOf(Resolver.resolve([brownieV7, withAmount]), margarine),
        130,
      );
    });

    test('child can adjust an ingredient its parent replaced', () {
      final mid = v(
        52,
        'Vegan',
        1,
        basedOn: 70,
        lines: [l(Op.replace, margarine, replaces: butter)],
      );
      final leaf = v(
        53,
        'Vegan lite',
        1,
        basedOn: 52,
        lines: [l(Op.adjust, margarine, pct: -10)],
      );
      final r = Resolver.resolve([brownieV7, mid, leaf]);
      expect(amountOf(r, margarine), closeTo(135, 1e-9));
    });

    test('remove deletes the line', () {
      final variation = v(
        54,
        'Eggless',
        1,
        basedOn: 70,
        lines: [l(Op.remove, eggs)],
      );
      final r = Resolver.resolve([brownieV7, variation]);
      expect(r.lineFor(const LineKey('main', eggs)), isNull);
      expect(r.lines, hasLength(3));
    });

    test('same ingredient in two sections is two lines', () {
      final master = v(
        60,
        'Cake',
        1,
        lines: [
          l(Op.base, sugar, amount: 200, section: 'batter'),
          l(Op.base, sugar, amount: 50, section: 'topping'),
        ],
      );
      final variation = v(
        61,
        'Less sweet',
        1,
        basedOn: 60,
        lines: [l(Op.adjust, sugar, pct: -50, section: 'topping')],
      );
      final r = Resolver.resolve([master, variation]);
      expect(amountOf(r, sugar, 'batter'), 200);
      expect(amountOf(r, sugar, 'topping'), 25);
      expect(r.sections, ['batter', 'topping']);
    });

    test('relative adjustments work on pieces', () {
      final variation = v(
        62,
        'Rich',
        1,
        basedOn: 70,
        lines: [l(Op.adjust, eggs, pct: 100)],
      );
      final r = Resolver.resolve([brownieV7, variation]);
      final e = r.lineFor(const LineKey('main', eggs))!;
      expect(e.amount, 6);
      expect(e.unit, 'pcs');
    });

    test('orphaned overrides are skipped with warnings', () {
      final variation = v(
        63,
        'Orphans',
        1,
        basedOn: 70,
        lines: [
          l(Op.adjust, vanilla, pct: 10),
          l(Op.remove, vanilla),
          l(Op.set, vanilla, amount: 5),
          l(Op.replace, margarine, replaces: vanilla),
          l(Op.adjust, sugar, pct: -20),
        ],
      );
      final r = Resolver.resolve([brownieV7, variation]);
      expect(r.warnings, hasLength(4));
      expect(r.warnings.every((w) => w.isOrphan && w.depth == 1), isTrue);
      expect(amountOf(r, sugar), closeTo(160, 1e-9));
    });

    test('add over an existing parent line warns and wins in place', () {
      final variation = v(
        64,
        'Vanilla',
        1,
        basedOn: 70,
        lines: [l(Op.add, sugar, amount: 210)],
      );
      final r = Resolver.resolve([brownieV7, variation]);
      expect(amountOf(r, sugar), 210);
      expect(r.lines.map((x) => x.ingredientId), [butter, sugar, flour, eggs]);
      expect(r.warnings.single.kind, WarningKind.shadowedAdd);
    });

    test('per-step overrides: replace, remove, insert', () {
      final variation = v(
        65,
        'Steps',
        1,
        basedOn: 70,
        steps: [
          s(StepOp.replace, 'mix', 'Whisk in sugar until pale'),
          s(StepOp.remove, 'melt'),
          s(StepOp.insert, 'swirl', 'Swirl in Biscoff', 'mix'),
          s(StepOp.insert, 'preheat', 'Preheat oven'),
        ],
      );
      final r = Resolver.resolve([brownieV7, variation]);
      expect(r.steps.map((x) => x.key), ['preheat', 'mix', 'swirl', 'bake']);
      expect(r.steps[1].text, 'Whisk in sugar until pale');
      expect(r.steps[1].depth, 1);
      expect(r.steps[3].depth, 0);
      expect(r.warnings, isEmpty);
    });

    test('step orphans and missing anchors warn', () {
      final variation = v(
        66,
        'Steps',
        1,
        basedOn: 70,
        steps: [
          s(StepOp.replace, 'gone', 'x'),
          s(StepOp.remove, 'gone'),
          s(StepOp.insert, 'end', 'Dust with sugar', 'gone'),
        ],
      );
      final r = Resolver.resolve([brownieV7, variation]);
      expect(r.warnings.map((w) => w.kind), [
        WarningKind.orphanStep,
        WarningKind.orphanStep,
        WarningKind.missingAnchor,
      ]);
      expect(r.steps.last.key, 'end');
    });

    test('snapshot JSON round-trips', () {
      final r = Resolver.resolve([brownieV7, biscoffV3, whiteChocV1]);
      final back = ResolvedRecipe.fromJson(r.toJson());
      expect(back.lines.map((x) => x.amount), r.lines.map((x) => x.amount));
      expect(back.steps.map((x) => x.text), r.steps.map((x) => x.text));
      expect(back.chain.map((c) => c.label), r.chain.map((c) => c.label));
      expect(VersionDiff.compare(r, back).hasChanges, isFalse);
    });
  });

  group('VersionDiff', () {
    test('finds added, removed and changed lines and steps', () {
      final a = Resolver.resolve([brownieV7]);
      final b = Resolver.resolve([brownieV7, biscoffV3]);
      final d = VersionDiff.compare(a, b);
      final kinds = {for (final c in d.lines) c.key.ingredientId: c.kind};
      expect(kinds[sugar], ChangeKind.changed);
      expect(kinds[biscoff], ChangeKind.added);
      expect(kinds[butter], ChangeKind.unchanged);
      final removed = VersionDiff.compare(b, a);
      expect(
        removed.lines.firstWhere((c) => c.key.ingredientId == biscoff).kind,
        ChangeKind.removed,
      );
    });
  });
}
