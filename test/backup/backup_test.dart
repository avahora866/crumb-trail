import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crumb_trail/backup/backup_service.dart';
import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/domain/models.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory tmp;

  setUp(() async => tmp = await Directory.systemTemp.createTemp('crumb'));
  tearDown(() async => tmp.delete(recursive: true));

  test('export, unpack and install round-trip with photos', () async {
    final docs = await Directory(p.join(tmp.path, 'docs')).create();
    final photo = await File(
      p.join(docs.path, 'photos', '1', '0.jpg'),
    ).create(recursive: true);
    await photo.writeAsBytes([1, 2, 3]);

    final db = AppDatabase(NativeDatabase.memory());
    final sugar = await db.recipeDao.getOrCreateIngredient('Sugar');
    final id = await db.recipeDao.createMaster(
      name: 'Brownie',
      lines: [
        VersionLine(
          position: 0,
          ingredientId: sugar.id,
          ingredientName: 'Sugar',
          op: Op.base,
          amount: 200,
          unit: 'g',
        ),
      ],
    );
    await db.bakeDao.logBake(
      leafVersionId: (await db.versionDao.mainHead(id))!.id,
      rating: 9,
    );

    final zip = await BackupService.export(db: db, docsDir: docs, outDir: tmp);
    await db.close();
    expect(p.basename(zip.path), startsWith('crumb-trail-backup-'));

    // Wipe the live photos, then restore everything into a new live file.
    await Directory(p.join(docs.path, 'photos')).delete(recursive: true);
    final unpacked = await BackupService.unpack(await zip.readAsBytes(), tmp);
    final live = p.join(docs.path, 'crumb_trail.sqlite');
    await BackupService.install(
      unpacked: unpacked,
      liveDbPath: live,
      docsDir: docs,
    );

    expect(File(p.join(docs.path, 'photos', '1', '0.jpg')).readAsBytesSync(), [
      1,
      2,
      3,
    ]);
    final restored = AppDatabase(NativeDatabase(File(live)));
    final recipes = await restored.recipeDao.allRecipes();
    expect(recipes.single.name, 'Brownie');
    expect(
      (await restored.bakeDao.bakesForRecipe(
        recipes.single.id,
      )).single.row.rating,
      9,
    );
    await restored.close();
  });

  test(
    'rejects files that are not backups or are from a newer schema',
    () async {
      await expectLater(
        BackupService.unpack(utf8.encode('hello'), tmp),
        throwsA(isA<BackupException>()),
      );

      List<int> zipWith(Map<String, Object?> manifest, List<int> db) {
        final a = Archive();
        final m = utf8.encode(jsonEncode(manifest));
        a.addFile(ArchiveFile('manifest.json', m.length, m));
        a.addFile(ArchiveFile('crumb_trail.sqlite', db.length, db));
        return ZipEncoder().encode(a);
      }

      final newer = zipWith({'app': 'crumb_trail', 'schemaVersion': 999}, [0]);
      await expectLater(
        BackupService.unpack(Uint8List.fromList(newer), tmp),
        throwsA(
          isA<BackupException>().having(
            (e) => e.message,
            'message',
            contains('newer'),
          ),
        ),
      );

      final garbage = zipWith({
        'app': 'crumb_trail',
        'schemaVersion': 1,
      }, utf8.encode('not sqlite'));
      await expectLater(
        BackupService.unpack(Uint8List.fromList(garbage), tmp),
        throwsA(isA<BackupException>()),
      );
    },
  );

  test('a rejected backup leaves no unpacked copy behind', () async {
    final a = Archive();
    final m = utf8.encode(
      jsonEncode({'app': 'crumb_trail', 'schemaVersion': 1}),
    );
    a.addFile(ArchiveFile('manifest.json', m.length, m));
    final junk = utf8.encode('not sqlite');
    a.addFile(ArchiveFile('crumb_trail.sqlite', junk.length, junk));
    final work = await Directory(p.join(tmp.path, 'work')).create();

    await expectLater(
      BackupService.unpack(Uint8List.fromList(ZipEncoder().encode(a)), work),
      throwsA(isA<BackupException>()),
    );
    expect(work.listSync(), isEmpty);
  });

  test('each export replaces the previous export folder', () async {
    final docs = await Directory(p.join(tmp.path, 'docs')).create();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    for (var i = 0; i < 3; i++) {
      final out = await BackupService.freshShareDir(docs);
      await BackupService.export(db: db, docsDir: docs, outDir: out);
    }
    final folders = docs.listSync().whereType<Directory>().toList();
    expect(folders, hasLength(1));
    expect(folders.single.listSync(), hasLength(1)); // one zip
  });
}
