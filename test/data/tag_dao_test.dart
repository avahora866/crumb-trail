import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/domain/category.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('a new database has the schema 5 column and tables', () async {
    await db.customSelect('SELECT category FROM recipe').get();
    await db.customSelect('SELECT id, name FROM recipe_tag_name').get();
    await db.customSelect('SELECT recipe_id, tag_id FROM recipe_tag').get();
  });

  test('addTag trims and reuses a tag that differs only by case', () async {
    final a = await db.tagDao.addTag('  Coffee ');
    final b = await db.tagDao.addTag('coffee');
    await db.tagDao.addTag('apple  pie');
    expect(b, a);
    expect((await db.tagDao.allTags()).map((t) => t.name), [
      'apple pie',
      'Coffee',
    ]);
    await expectLater(db.tagDao.addTag('  '), throwsArgumentError);
  });

  test('renameTag refuses a name another tag has', () async {
    final rice = await db.tagDao.addTag('Rice');
    await db.tagDao.addTag('Pasta');
    await expectLater(db.tagDao.renameTag(rice, 'pasta'), throwsStateError);
    await db.tagDao.renameTag(rice, 'rice');
    expect((await db.tagDao.allTags()).map((t) => t.name), ['Pasta', 'rice']);
  });

  test('labels set on a variation are stored on its master', () async {
    final master = await db.recipeDao.createMaster(name: 'Brownie');
    final variation = await db.recipeDao.createVariation(
      parentRecipeId: master,
      name: 'Mocha brownie',
    );
    final coffee = await db.tagDao.addTag('Coffee');
    await db.tagDao.setLabels(
      variation,
      category: RecipeCategory.dessert,
      tagIds: [coffee],
    );

    expect((await db.recipeDao.recipe(master)).category, 'dessert');
    expect((await db.recipeDao.recipe(variation)).category, isNull);
    final (cat, tags) = await db.tagDao.labelsFor(variation);
    expect(cat, RecipeCategory.dessert);
    expect(tags.map((t) => t.name), ['Coffee']);
    expect(await db.tagDao.tagNamesByRecipe(), {
      master: ['Coffee'],
    });

    await db.tagDao.setLabels(master, category: null, tagIds: []);
    final (cat2, tags2) = await db.tagDao.labelsFor(master);
    expect(cat2, isNull);
    expect(tags2, isEmpty);
  });

  test('deleting a tag removes it from recipes', () async {
    final r = await db.recipeDao.createMaster(name: 'Carbonara');
    final pasta = await db.tagDao.addTag('Pasta');
    await db.tagDao.setLabels(r, tagIds: [pasta]);
    await db.tagDao.deleteTag(pasta);
    expect(await db.tagDao.allTags(), isEmpty);
    expect(await db.tagDao.tagNamesByRecipe(), isEmpty);
  });

  test('a tagged recipe can still be deleted', () async {
    final r = await db.recipeDao.createMaster(name: 'Latte');
    await db.tagDao.setLabels(
      r,
      category: RecipeCategory.beverage,
      tagIds: [await db.tagDao.addTag('Coffee')],
    );
    await db.recipeDao.deleteRecipe(r);
    expect(await db.recipeDao.allRecipes(), isEmpty);
    expect(await db.tagDao.tagNamesByRecipe(), isEmpty);
  });
}
