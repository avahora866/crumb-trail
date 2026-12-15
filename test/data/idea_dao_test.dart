import 'package:crumb_trail/data/database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  var t = 1000;

  setUp(() {
    t = 1000;
    db = AppDatabase(NativeDatabase.memory(), clock: () => t++);
  });
  tearDown(() => db.close());

  test('ideas are listed newest first with sorted tags', () async {
    final dao = db.ideaDao;
    await dao.addIdea(name: 'Miso salmon', tags: ['Meal', 'Fish']);
    await dao.addIdea(
      name: '  Basque cheesecake ',
      notes: ' Saw it at the café\n',
      tags: ['Dessert'],
    );
    final list = await dao.listIdeas();
    expect(
      [for (final i in list) i.row.name],
      ['Basque cheesecake', 'Miso salmon'],
    );
    expect(list.first.row.notes, 'Saw it at the café');
    expect(list.last.tags, ['Fish', 'Meal']);
  });

  test('filtering by tag', () async {
    final dao = db.ideaDao;
    await dao.addIdea(name: 'Ramen', tags: ['Meal']);
    await dao.addIdea(name: 'Tiramisu', tags: ['Dessert']);
    await dao.addIdea(name: 'Toast');
    expect(
      [for (final i in await dao.listIdeas(tag: 'Dessert')) i.row.name],
      ['Tiramisu'],
    );
    expect(await dao.listIdeas(tag: 'Snack'), isEmpty);
    expect((await dao.listIdeas()).length, 3);
  });

  test('tags are trimmed and merged without case', () async {
    final dao = db.ideaDao;
    expect(await dao.allTags(), [
      'Dessert',
      'Meal',
      'Meal prep breakfast',
      'Meal prep lunch',
    ]);
    final id = await dao.addIdea(
      name: 'Brownie',
      tags: ['dessert', ' DESSERT', '', '  Quick   bake '],
    );
    expect((await dao.idea(id)).tags, ['Dessert', 'Quick bake']);
    await dao.addIdea(name: 'Cookie', tags: ['quick bake']);
    expect(await dao.allTags(), [
      'Dessert',
      'Meal',
      'Meal prep breakfast',
      'Meal prep lunch',
      'Quick bake',
    ]);
  });

  test('update replaces name, notes and tags; delete removes them', () async {
    final dao = db.ideaDao;
    final id = await dao.addIdea(name: 'Pho', notes: 'x', tags: ['Meal']);
    await dao.updateIdea(id, name: 'Beef pho', notes: '  ', tags: ['Soup']);
    final e = await dao.idea(id);
    expect((e.row.name, e.row.notes), ('Beef pho', null));
    expect(e.tags, ['Soup']);
    await dao.deleteIdea(id);
    expect(await dao.listIdeas(), isEmpty);
    expect(await dao.allTags(), [
      'Dessert',
      'Meal',
      'Meal prep breakfast',
      'Meal prep lunch',
    ]);
  });

  test('links are optional, trimmed and given https', () async {
    final dao = db.ideaDao;
    final a = await dao.addIdea(name: 'A', link: ' bbc.co.uk/food/x ');
    final b = await dao.addIdea(name: 'B', link: 'http://example.com');
    final c = await dao.addIdea(name: 'C', link: '   ');
    expect((await dao.idea(a)).row.link, 'https://bbc.co.uk/food/x');
    expect((await dao.idea(b)).row.link, 'http://example.com');
    expect((await dao.idea(c)).row.link, isNull);
    await dao.updateIdea(a, name: 'A', link: '', tags: []);
    expect((await dao.idea(a)).row.link, isNull);
  });

  test('an idea needs a name', () async {
    expect(() => db.ideaDao.addIdea(name: '  '), throwsStateError);
  });
}
