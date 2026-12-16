import 'package:crumb_trail/data/daos/recipe_dao.dart';
import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/state/recipe_groups.dart';
import 'package:flutter_test/flutter_test.dart';

RecipeNode node(
  String name, {
  String? category,
  List<String> tags = const [],
}) => RecipeNode(
  recipe: RecipeRow(
    id: name.hashCode,
    name: name,
    createdAt: 0,
    archived: false,
    category: category,
  ),
  depth: 0,
  headNumber: 1,
  lastRating: null,
  behindLabel: null,
  children: const [],
  tags: tags,
);

List<String> shape(List<RecipeGroup> groups) => [
  for (final g in groups)
    '${g.title}: ${g.nodes.map((n) => n.recipe.name).join(', ')}',
];

void main() {
  test('category groups follow the fixed order, uncategorised last', () {
    final groups = groupByCategory([
      node('Latte', category: 'beverage'),
      node('Plain'),
      node('Brownie', category: 'dessert'),
      node('Pancakes', category: 'breakfast'),
      node('Future', category: 'brunch'),
      node('Tiramisu', category: 'dessert'),
      node('Chicken rice bowls', category: 'mealPrepLunch'),
      node('Overnight oats', category: 'mealPrepBreakfast'),
    ]);
    expect(shape(groups), [
      'Breakfast: Pancakes',
      'Meal prep breakfast: Overnight oats',
      'Meal prep lunch: Chicken rice bowls',
      'Dessert: Brownie, Tiramisu',
      'Beverage: Latte',
      'Uncategorised: Plain, Future',
    ]);
  });

  test('tag groups are A–Z, a recipe shows under each tag, untagged last', () {
    final groups = groupByTag([
      node('Mocha cake', tags: ['cake', 'Coffee']),
      node('Risotto', tags: ['Rice']),
      node('Toast'),
      node('Latte', tags: ['Coffee']),
    ]);
    expect(shape(groups), [
      'cake: Mocha cake',
      'Coffee: Mocha cake, Latte',
      'Rice: Risotto',
      'Untagged: Toast',
    ]);
  });

  test('no recipes gives no groups', () {
    expect(groupByCategory([]), isEmpty);
    expect(groupByTag([]), isEmpty);
  });
}
