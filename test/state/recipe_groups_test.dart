import 'package:crumb_trail/data/daos/recipe_dao.dart';
import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/state/recipe_groups.dart';
import 'package:crumb_trail/state/settings.dart';
import 'package:flutter_test/flutter_test.dart';

RecipeNode node(
  String name, {
  String? category,
  List<String> tags = const [],
  String? description,
  bool favourite = false,
  int? lastRating,
  int? lastBakedAt,
  List<RecipeNode> children = const [],
  int depth = 0,
}) => RecipeNode(
  recipe: RecipeRow(
    id: name.hashCode,
    name: name,
    createdAt: 0,
    archived: false,
    category: category,
    description: description,
    favourite: favourite,
  ),
  depth: depth,
  headNumber: 1,
  lastRating: lastRating,
  behindLabel: null,
  children: children,
  tags: tags,
  lastBakedAt: lastBakedAt,
);

List<String> names(List<RecipeNode> ns) => [for (final n in ns) n.recipe.name];

List<String> shape(List<RecipeGroup> groups) => [
  for (final g in groups)
    '${g.title}: ${g.nodes.map((n) => n.recipe.name).join(', ')}',
];

void main() {
  test('untriedOnly keeps rows without a bake, on top of any filter', () {
    final masters = [
      node(
        'Brownie',
        category: 'dessert',
        lastBakedAt: 5,
        children: [node('Mint', favourite: true, depth: 1)],
      ),
      node('Cake', category: 'dessert'),
      node('Latte', category: 'beverage', favourite: true, lastBakedAt: 9),
      node('Toast'),
    ];
    final groups = groupByCategory(masters);
    List<String> untried(HomeFilter f) =>
        names(untriedOnly(applyFilter(groups, masters, f)));
    expect(untried(const AllFilter()), ['Cake', 'Toast']);
    expect(untried(const GroupFilter('Dessert')), ['Cake']);
    expect(untried(const FavouritesFilter()), ['Mint']);
  });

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

  group('home list', () {
    final chip = node('Mint choc chip', depth: 2);
    final mint = node('Mint brownie', depth: 1, children: [chip]);
    final brownie = node(
      'Brownie',
      category: 'dessert',
      tags: ['Chocolate'],
      children: [mint],
      favourite: true,
      lastRating: 9,
      lastBakedAt: 100,
    );
    final risotto = node(
      'Risotto',
      category: 'lunchDinner',
      tags: ['Rice'],
      description: 'Creamy mushroom',
      lastRating: 7,
      lastBakedAt: 300,
    );
    final toast = node('toast');
    final all = [brownie, risotto, toast];

    test('search trims and ignores case', () {
      expect(names(searchMasters(all, '  RICE ')), ['Risotto']);
      expect(names(searchMasters(all, '   ')), names(all));
    });

    test('search matches description and category label', () {
      expect(names(searchMasters(all, 'mushroom')), ['Risotto']);
      expect(names(searchMasters(all, 'lunch/dinner')), ['Risotto']);
      expect(nodeMatches(brownie, 'dessert'), isTrue);
      expect(nodeMatches(brownie, 'mint'), isFalse);
    });

    test('search finds a master through a grand-child variation', () {
      expect(names(searchMasters(all, 'choc chip')), ['Brownie']);
      expect(names(matchingVariations(brownie, 'choc chip')), [
        'Mint choc chip',
      ]);
      expect(names(matchingVariations(brownie, 'mint')), [
        'Mint brownie',
        'Mint choc chip',
      ]);
      expect(matchingVariations(brownie, ''), isEmpty);
    });

    test('recent sort puts unbaked last by name', () {
      final apple = node('apple');
      expect(
        names(sortMasters([toast, brownie, apple, risotto], HomeSort.recent)),
        ['Risotto', 'Brownie', 'apple', 'toast'],
      );
    });

    test('rating sort, then a–z sort', () {
      expect(names(sortMasters([toast, risotto, brownie], HomeSort.rating)), [
        'Brownie',
        'Risotto',
        'toast',
      ]);
      expect(names(sortMasters([toast, risotto, brownie], HomeSort.az)), [
        'Brownie',
        'Risotto',
        'toast',
      ]);
    });

    test('favourites filter and group filter', () {
      final groups = groupByCategory(all);
      expect(names(applyFilter(groups, all, const AllFilter())), names(all));
      expect(names(applyFilter(groups, all, const FavouritesFilter())), [
        'Brownie',
      ]);
      expect(
        names(applyFilter(groups, all, const GroupFilter('Lunch/Dinner'))),
        ['Risotto'],
      );
      expect(applyFilter(groups, all, const GroupFilter('Gone')), isEmpty);
    });

    test('favourites list starred variations as rows of their own', () {
      final masters = [
        node(
          'Brownie',
          children: [
            node('Oat brownie', depth: 1, favourite: true),
            node(
              'Plain',
              depth: 1,
              children: [node('Plain vegan', depth: 2, favourite: true)],
            ),
          ],
        ),
        node('Toast', favourite: true),
      ];
      expect(names(favouriteNodes(masters)), [
        'Oat brownie',
        'Plain vegan',
        'Toast',
      ]);
      expect(names(applyFilter(const [], masters, const FavouritesFilter())), [
        'Oat brownie',
        'Plain vegan',
        'Toast',
      ]);
    });
  });
}
