import 'dart:io';

import 'package:crumb_trail/domain/recipe_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads the Biscoff oats example', () {
    final p = RecipeParser.parse(
      File('test/fixtures/biscoff_oats.txt').readAsStringSync(),
    );
    expect(p.name, 'Biscoff Cheesecake Overnight Oats (Chia)');
    expect(p.description, startsWith('Rolled oats with chia'));
    expect(p.lines, hasLength(12));
    expect(p.steps, hasLength(8));
    expect(p.notes, startsWith('The oat base'));

    final cinnamon = p.lines.firstWhere((l) => l.name == 'Cinnamon');
    expect((cinnamon.amount, cinnamon.unit), (0.5, 'tsp'));
    final salt = p.lines.firstWhere((l) => l.name == 'Salt');
    expect((salt.amount, salt.unit), (1.0, 'pinch'));
    final milk = p.lines.firstWhere((l) => l.name == 'Milk');
    expect((milk.amount, milk.unit, milk.section), (65.0, 'ml', 'oat base'));
    expect(
      p.lines.where((l) => l.section == 'cream layer').map((l) => l.name),
      ['Greek yoghurt', 'Maple syrup'],
    );
    expect(p.steps.map((s) => s.mentionCount), [8, 0, 0, 2, 0, 2, 0, 0]);
    expect(p.steps[1].parts.join(), contains('⏱ 5m'));
  });

  test('converts units and keeps unknown words in the name', () {
    final p = RecipeParser.parse('''
Test

Ingredients
- 1.5 kg flour
- 1/2 l water
- 2 large eggs
- 1 1/2 tbsp sugar
- 2-3 tsp salt
- 1 cup milk

Steps
1. Mix.
''');
    String show(ParsedLine l) => '${l.amount} ${l.unit} ${l.name}';
    expect(p.lines.map(show), [
      '1500.0 g Flour',
      '500.0 ml Water',
      '2.0 pcs Large eggs',
      '1.5 tbsp Sugar',
      '2.0 tsp Salt',
      '240.0 ml Milk',
    ]);
    expect(p.warnings.any((w) => w.contains('2-3')), isTrue);
    expect(p.warnings.any((w) => w.contains('cup')), isTrue);
  });

  test('an ingredient without an amount is flagged', () {
    final p = RecipeParser.parse('''
Soup

INGREDIENTS
• 200 g carrots
• salt to taste

STEPS
1. Cook the carrots.
''');
    expect(p.lines.last.amount, isNull);
    expect(p.warnings, isNotEmpty);
  });

  test('text without headers still finds amount lines', () {
    final p = RecipeParser.parse('''
Quick dough
500 g flour
300 ml water
1. Mix 500 g flour with 300 ml water.
2. Knead.
''');
    expect(p.name, 'Quick dough');
    expect(p.lines.map((l) => l.name), ['Flour', 'Water']);
    expect(p.steps, hasLength(2));
    expect(p.steps.first.mentionCount, 2);
  });

  test('a blank section header or label never makes an empty section', () {
    // The recipe view capitalises section names, so an empty one crashes it.
    final header = RecipeParser.parse('''
Cake
INGREDIENTS
:
• 100 g flour
• 50 g sugar
STEPS
1. Mix.
''');
    expect(header.lines.map((l) => l.section), ['main', 'main']);

    final label = RecipeParser.parse('''
Cake
INGREDIENTS
• 100 g flour ( )
• 50 g sugar ( )
STEPS
1. Mix.
''');
    expect(label.lines.map((l) => l.section), ['main', 'main']);
    expect(label.lines.map((l) => l.name), ['Flour', 'Sugar']);
  });

  test('a fraction with a zero denominator is not read as an amount', () {
    final p = RecipeParser.parse('''
Cake
INGREDIENTS
• 1/0 cup flour
• 0/0 g sugar
STEPS
1. Mix.
''');
    expect(p.lines, hasLength(2));
    for (final l in p.lines) {
      expect(l.amount == null || l.amount!.isFinite, isTrue);
    }
  });

  test('a comma before three digits groups thousands', () {
    final p = RecipeParser.parse('''
Bread
INGREDIENTS
• 1,000 g flour
• 1,250.5 ml water
• 1,5 kg potatoes
• 2,000,000 mg salt
STEPS
1. Mix.
''');
    expect(p.lines.map((l) => l.amount), [1000, 1250.5, 1500, 2000]);
  });

  group('nutrition', () {
    test('a nutrition-only line is read and dropped from the description', () {
      final p = RecipeParser.parse('''
Chicken bowl
Quick and filling.
Per serving: 520 kcal · 41 g protein

Ingredients
- 200 g chicken

Method
1. Cook it.
''');
      expect((p.calories, p.protein), (520, 41.0));
      expect(p.description, 'Quick and filling.');
    });

    test('nutrition inside prose is read and the prose kept', () {
      final p = RecipeParser.parse('''
Oats
Creamy oats, about 410 calories and 22g of protein per serving.

Ingredients
- 50 g oats

Method
1. Soak.
''');
      expect((p.calories, p.protein), (410, 22.0));
      expect(p.description, startsWith('Creamy oats'));
    });

    test('labelled values in notes, thousands and decimals', () {
      final p = RecipeParser.parse('''
Big lasagne

Ingredients
- 500 g pasta

Method
1. Bake.

Notes
Calories: 1,200
Protein: 55.5 g
Freezes well.
''');
      expect((p.calories, p.protein), (1200, 55.5));
      expect(p.notes, 'Freezes well.');
    });

    test('without headers a nutrition line is not an ingredient', () {
      final p = RecipeParser.parse('''
Toast
300 kcal, 10 g protein
2 slices bread
1. Toast the bread.
''');
      expect((p.calories, p.protein), (300, 10.0));
      expect(p.lines.map((l) => l.name), ['Slices bread']);
    });

    test('no nutrition leaves both null', () {
      final p = RecipeParser.parse('Plain\n\nIngredients\n- 1 egg\n');
      expect((p.calories, p.protein), (null, null));
    });
  });
}
