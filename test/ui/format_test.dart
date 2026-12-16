import 'package:crumb_trail/domain/models.dart';
import 'package:crumb_trail/domain/resolver.dart';
import 'package:crumb_trail/state/settings.dart';
import 'package:crumb_trail/ui/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('metric amounts round to one decimal and drop ".0"', () {
    expect(formatAmount(150, 'g'), '150 g');
    expect(formatAmount(12.34, 'ml'), '12.3 ml');
    expect(formatAmount(2.96, 'g'), '3 g');
    expect(formatAmount(3, 'pcs'), '3 pcs');
  });

  test('imperial converts grams and millilitres only', () {
    expect(formatAmount(283.495, 'g', UnitSystem.imperial), '10.00 oz');
    expect(formatAmount(29.5735, 'ml', UnitSystem.imperial), '1.00 fl oz');
    expect(formatAmount(2, 'pcs', UnitSystem.imperial), '2 pcs');
    expect(formatAmount(0.5, 'tsp', UnitSystem.imperial), '½ tsp');
  });

  test('spoon amounts read as fractions', () {
    expect(formatSpoon(0.5), '½');
    expect(formatSpoon(1.25), '1¼');
    expect(formatSpoon(1 / 3), '⅓');
    expect(formatSpoon(2), '2');
    expect(formatSpoon(1.4), '1.4');
  });

  test('percentages carry a sign', () {
    expect(formatPct(20), '+20%');
    expect(formatPct(-12.5), '−12.5%');
    expect(formatPct(0), '0%');
  });

  test('line tags describe where a line comes from', () {
    VersionData v(int id, String name, List<VersionLine> lines, [int? on]) =>
        VersionData(
          id: id,
          recipeId: id,
          recipeName: name,
          number: 1,
          basedOnVersionId: on,
          lines: lines,
          steps: const [],
        );
    VersionLine l(int pos, int id, Op op, {double? amount, double? pct}) =>
        VersionLine(
          position: pos,
          ingredientId: id,
          ingredientName: 'I$id',
          op: op,
          amount: amount,
          unit: amount == null ? null : 'g',
          relativePct: pct,
        );
    final master = v(1, 'Master', [
      l(0, 1, Op.base, amount: 100),
      l(1, 2, Op.base, amount: 100),
      l(2, 3, Op.base, amount: 100),
    ]);
    final r = Resolver.resolve([
      master,
      v(2, 'Child', [
        l(0, 1, Op.adjust, pct: -10),
        l(1, 2, Op.set, amount: 50),
        l(2, 4, Op.add, amount: 5),
      ], 1),
    ]);
    String? tag(int id) => lineTag(r.lineFor(LineKey('main', id))!, r);
    expect(tag(1), 'adjusted −10%');
    expect(tag(2), 'fixed – not following Master');
    expect(tag(3), 'inherited');
    expect(tag(4), 'added');
    final alone = Resolver.resolve([master]);
    expect(lineTag(alone.lines.first, alone), isNull); // a master's own line
  });

  test('overrideSummary says what a variation changes', () {
    VersionLine line(
      Op op,
      String name, {
      double? amount,
      double? pct,
      String? replaces,
    }) => VersionLine(
      position: 0,
      ingredientId: name.hashCode,
      ingredientName: name,
      op: op,
      amount: amount,
      unit: amount == null ? null : 'g',
      relativePct: pct,
      replacesIngredientId: replaces?.hashCode,
      replacesIngredientName: replaces,
    );
    final own = VersionData(
      id: 1,
      recipeId: 2,
      recipeName: 'Oat brownie',
      number: 3,
      basedOnVersionId: 9,
      lines: [
        line(Op.adjust, 'Sugar', pct: -20),
        line(Op.replace, 'Oat flour', amount: 120, replaces: 'Flour'),
        line(Op.set, 'Salt', amount: 2),
        line(Op.add, 'Walnuts', amount: 50),
        line(Op.remove, 'Eggs'),
      ],
      steps: const [
        VersionStep(stepKey: 'a', op: StepOp.replace, text: 'x', position: 0),
        VersionStep(stepKey: 'b', op: StepOp.insert, text: 'y', position: 1),
      ],
    );
    expect(overrideSummary(own), [
      'Sugar −20%',
      'Flour → Oat flour',
      'Salt 2 g',
      '+Walnuts',
      '−Eggs',
      '2 steps changed',
    ]);
    final empty = VersionData(
      id: 1,
      recipeId: 2,
      recipeName: 'Copy',
      number: 1,
      basedOnVersionId: 9,
      lines: const [],
      steps: const [],
    );
    expect(overrideSummaryText(empty, 'Brownie'), 'Same as Brownie');
  });
}
