import 'package:crumb_trail/data/database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('a source link is cleaned, changed and cleared', () async {
    final id = await db.recipeDao.createMaster(
      name: 'Toast',
      sourceLink: ' instagram.com/p/abc ',
    );
    Future<String?> link() async => (await db.recipeDao.recipe(id)).sourceLink;
    expect(await link(), 'https://instagram.com/p/abc');
    await db.recipeDao.setSourceLink(id, 'https://example.com/x');
    expect(await link(), 'https://example.com/x');
    await db.recipeDao.setSourceLink(id, '  ');
    expect(await link(), isNull);
  });

  test('a variation has no source link of its own', () async {
    final master = await db.recipeDao.createMaster(
      name: 'Toast',
      sourceLink: 'https://example.com',
    );
    final child = await db.recipeDao.createVariation(
      parentRecipeId: master,
      name: 'Garlic toast',
    );
    expect((await db.recipeDao.recipe(child)).sourceLink, isNull);
    await expectLater(
      db.recipeDao.setSourceLink(child, 'https://example.com'),
      throwsStateError,
    );
  });
}
