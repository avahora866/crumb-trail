import 'package:crumb_trail/domain/models.dart';
import 'package:crumb_trail/domain/resolver.dart';
import 'package:crumb_trail/domain/step_text.dart';
import 'package:flutter_test/flutter_test.dart';

const butter = 1, sugar = 2, margarine = 3;

VersionLine line(
  int pos,
  int id,
  String name,
  Op op, {
  double? amount,
  double? pct,
  String section = 'main',
  int? replaces,
}) => VersionLine(
  position: pos,
  section: section,
  ingredientId: id,
  ingredientName: name,
  op: op,
  amount: amount,
  unit: amount == null ? null : 'g',
  relativePct: pct,
  replacesIngredientId: replaces,
);

VersionData version(int id, String name, List<VersionLine> lines, {int? on}) =>
    VersionData(
      id: id,
      recipeId: id,
      recipeName: name,
      number: 1,
      basedOnVersionId: on,
      lines: lines,
      steps: const [],
    );

String fmt(double a, String u) => '${a.round()} $u';

void main() {
  final master = version(1, 'Brownie', [
    line(0, butter, 'Butter', Op.base, amount: 150),
    line(1, sugar, 'Sugar', Op.base, amount: 200),
    line(2, sugar, 'Sugar', Op.base, amount: 20, section: 'topping'),
  ]);
  final melt =
      'Melt ${StepText.token(const LineKey('main', butter), 'butter')} gently';

  test('render shows the resolved amount with the casing as written', () {
    final r = Resolver.resolve([master]);
    expect(StepText.render(melt, r, fmt), 'Melt 150 g butter gently');
  });

  test('render follows a variation that adjusts or replaces the line', () {
    final less = Resolver.resolve([
      master,
      version(2, 'Less', [
        line(0, butter, 'Butter', Op.adjust, pct: -20),
      ], on: 1),
    ]);
    expect(StepText.render(melt, less, fmt), 'Melt 120 g butter gently');

    final swapped = Resolver.resolve([
      master,
      version(3, 'Vegan', [
        line(0, margarine, 'Margarine', Op.replace, replaces: butter),
      ], on: 1),
    ]);
    expect(StepText.render(melt, swapped, fmt), 'Melt 150 g Margarine gently');
  });

  test('render names a removed line instead of failing', () {
    final r = Resolver.resolve([
      master,
      version(4, 'No butter', [line(0, butter, 'Butter', Op.remove)], on: 1),
    ]);
    expect(StepText.render(melt, r, fmt), 'Melt butter (removed) gently');
  });

  test('render adds the section when an ingredient is in several', () {
    final r = Resolver.resolve([master]);
    final text =
        'Sprinkle ${StepText.token(const LineKey('topping', sugar), 'Sugar')}';
    expect(StepText.render(text, r, fmt), 'Sprinkle 20 g Sugar (topping)');
  });

  test('editable text round-trips through {Name} links', () {
    final r = Resolver.resolve([master]);
    final topping =
        'Top with ${StepText.token(const LineKey('topping', sugar), 'Sugar')}';
    final both = '$melt. $topping';
    final editable = StepText.toEditable(both, r);
    expect(editable, 'Melt {Butter} gently. Top with {Sugar (topping)}');
    expect(
      StepText.mentions(StepText.fromEditable(editable, r)),
      StepText.mentions(both),
    );
  });

  test('fromEditable links names case-insensitively and leaves others', () {
    final r = Resolver.resolve([master]);
    final out = StepText.fromEditable('Add {butter} and {cocoa}', r);
    expect(StepText.mentions(out), {const LineKey('main', butter)});
    expect(out, endsWith(' and {cocoa}'));
  });

  test('token strips characters that would break the link syntax', () {
    final t = StepText.token(const LineKey('a|b', 7), 'Odd {name}|x');
    final parsed = StepText.parse(t).single as MentionSegment;
    expect(parsed.key, const LineKey('ab', 7));
    expect(parsed.fallbackName, 'Odd namex');
  });
}
