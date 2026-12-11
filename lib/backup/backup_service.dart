import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../data/database.dart';

/// Thrown when a backup file cannot be imported.
class BackupException implements Exception {
  final String message;
  const BackupException(this.message);
  @override
  String toString() => message;
}

/// Export and import of a single zip holding a consistent copy of the
/// database (made with VACUUM INTO) and the photos folder.
class BackupService {
  static const dbEntry = 'crumb_trail.sqlite';
  static const manifestEntry = 'manifest.json';
  static const photosDir = 'photos';
  static const appId = 'crumb_trail';

  static const _shareDirPrefix = 'share';

  /// An empty folder under [docsDir] to export into for sharing. Folders
  /// left by earlier exports are deleted first: each holds a full copy of
  /// the database and photos, and nothing else ever removes them.
  static Future<Directory> freshShareDir(Directory docsDir) async {
    await for (final e in docsDir.list()) {
      if (e is Directory && p.basename(e.path).startsWith(_shareDirPrefix)) {
        await e.delete(recursive: true);
      }
    }
    return docsDir.createTemp(_shareDirPrefix);
  }

  /// Writes a backup zip into [outDir] and returns it. [docsDir] is the app
  /// documents directory, whose `photos/` folder is included if present.
  static Future<File> export({
    required AppDatabase db,
    required Directory docsDir,
    required Directory outDir,
    DateTime? now,
  }) async {
    final when = now ?? DateTime.now();
    final tmp = await Directory(outDir.path).createTemp('export');
    try {
      final copy = p.join(tmp.path, dbEntry);
      // VACUUM INTO writes a consistent, compacted copy while the app keeps
      // its connection open.
      await db.customStatement('VACUUM INTO ${_sqlString(copy)}');

      final archive = Archive();
      final manifest = utf8.encode(
        jsonEncode({
          'app': appId,
          'schemaVersion': AppDatabase.currentSchemaVersion,
          'exportedAt': when.toIso8601String(),
        }),
      );
      archive.addFile(ArchiveFile(manifestEntry, manifest.length, manifest));
      final dbBytes = await File(copy).readAsBytes();
      archive.addFile(ArchiveFile(dbEntry, dbBytes.length, dbBytes));

      final photos = Directory(p.join(docsDir.path, photosDir));
      if (await photos.exists()) {
        await for (final f in photos.list(recursive: true)) {
          if (f is! File) continue;
          final rel = p.posix.joinAll(
            p.split(p.relative(f.path, from: docsDir.path)),
          );
          final bytes = await f.readAsBytes();
          archive.addFile(ArchiveFile(rel, bytes.length, bytes));
        }
      }

      final stamp = when
          .toIso8601String()
          .substring(0, 16)
          .replaceAll(RegExp('[:T]'), '-');
      final out = File(p.join(outDir.path, 'crumb-trail-backup-$stamp.zip'));
      await out.writeAsBytes(ZipEncoder().encode(archive), flush: true);
      return out;
    } finally {
      await tmp.delete(recursive: true);
    }
  }

  /// Validates a backup and unpacks it into a new folder under [workDir].
  /// Returns that folder, holding the database file and photos. Nothing in
  /// the live app is touched; call [install] afterwards.
  static Future<Directory> unpack(Uint8List zipBytes, Directory workDir) async {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(zipBytes);
    } catch (_) {
      throw const BackupException('Not a backup file (not a zip archive).');
    }
    final manifestFile = archive.findFile(manifestEntry);
    final dbFile = archive.findFile(dbEntry);
    if (manifestFile == null || dbFile == null) {
      throw const BackupException('Not a Crumb Trail backup.');
    }
    final Map<String, Object?> manifest;
    try {
      manifest = (jsonDecode(utf8.decode(manifestFile.content)) as Map)
          .cast<String, Object?>();
    } catch (_) {
      throw const BackupException('The backup manifest is unreadable.');
    }
    if (manifest['app'] != appId) {
      throw const BackupException('Not a Crumb Trail backup.');
    }
    final version = manifest['schemaVersion'];
    if (version is! int || version < 1) {
      throw const BackupException('The backup has no schema version.');
    }
    if (version > AppDatabase.currentSchemaVersion) {
      throw BackupException(
        'This backup is from a newer version of the app (schema $version). '
        'Update the app first.',
      );
    }

    final dir = await workDir.createTemp('import');
    try {
      final dbPath = p.join(dir.path, dbEntry);
      await File(dbPath).writeAsBytes(dbFile.content, flush: true);
      _checkDatabase(dbPath, version);

      for (final f in archive.files) {
        if (!f.isFile || !f.name.startsWith('$photosDir/')) continue;
        final target = p.normalize(p.join(dir.path, f.name));
        if (!p.isWithin(dir.path, target)) continue; // no path traversal
        await File(target).create(recursive: true);
        await File(target).writeAsBytes(f.content);
      }
      return dir;
    } catch (_) {
      await dir.delete(recursive: true);
      rethrow;
    }
  }

  static void _checkDatabase(String path, int expectedVersion) {
    sqlite.Database? db;
    try {
      db = sqlite.sqlite3.open(path, mode: sqlite.OpenMode.readOnly);
      final userVersion =
          db.select('PRAGMA user_version').first.columnAt(0) as int;
      if (userVersion != expectedVersion) {
        throw BackupException(
          'The database schema ($userVersion) does not match the manifest '
          '($expectedVersion).',
        );
      }
      final tables = {
        for (final r in db.select(
          "SELECT name FROM sqlite_master WHERE type = 'table'",
        ))
          r['name'] as String,
      };
      const required = {
        'ingredient',
        'recipe',
        'branch',
        'recipe_version',
        'version_line',
        'version_step',
        'bake',
        'bake_chain',
      };
      final missing = required.difference(tables);
      if (missing.isNotEmpty) {
        throw BackupException('The backup is missing tables: $missing');
      }
      final check = db.select('PRAGMA integrity_check').first.columnAt(0);
      if (check != 'ok') {
        throw BackupException('The backup database is damaged: $check');
      }
    } on BackupException {
      rethrow;
    } catch (e) {
      throw BackupException('The backup database cannot be opened: $e');
    } finally {
      db?.close();
    }
  }

  /// Replaces the live database file and photos folder with an unpacked
  /// backup. The live database must be closed first.
  static Future<void> install({
    required Directory unpacked,
    required String liveDbPath,
    required Directory docsDir,
  }) async {
    // Copy next to the live file first, then rename over it: a copy that
    // fails part-way (e.g. a full disk) leaves the live database untouched.
    final staged = await File(
      p.join(unpacked.path, dbEntry),
    ).copy('$liveDbPath.importing');
    for (final suffix in ['-journal', '-wal', '-shm']) {
      final f = File('$liveDbPath$suffix');
      if (await f.exists()) await f.delete();
    }
    await staged.rename(liveDbPath);

    final livePhotos = Directory(p.join(docsDir.path, photosDir));
    if (await livePhotos.exists()) await livePhotos.delete(recursive: true);
    final newPhotos = Directory(p.join(unpacked.path, photosDir));
    if (await newPhotos.exists()) {
      await for (final f in newPhotos.list(recursive: true)) {
        if (f is! File) continue;
        final rel = p.relative(f.path, from: unpacked.path);
        final target = File(p.join(docsDir.path, rel));
        await target.parent.create(recursive: true);
        await f.copy(target.path);
      }
    }
    await unpacked.delete(recursive: true);
  }

  static String _sqlString(String s) => "'${s.replaceAll("'", "''")}'";
}
