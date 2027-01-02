import 'dart:io';
import 'dart:ui' as ui;

import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/main.dart';
import 'package:crumb_trail/state/providers.dart';
import 'package:crumb_trail/state/settings.dart';
import 'package:crumb_trail/ui/router.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

final _shotDir = Platform.environment['SCREENSHOT_DIR'];
final _shotKey = GlobalKey();

Future<void> _loadFonts() async {
  final fonts = p.join(
    Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter-sdk/flutter',
    'bin/cache/artifacts/material_fonts',
  );
  for (final (family, files) in [
    ('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf']),
    ('MaterialIcons', ['MaterialIcons-Regular.otf']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      final file = File(p.join(fonts, f));
      if (!file.existsSync()) return;
      loader.addFont(
        Future.value(ByteData.sublistView(file.readAsBytesSync())),
      );
    }
    await loader.load();
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('paste a recipe, review it, save, paste a new version', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(_loadFonts);

    final docs = await tester.runAsync(
      () => Directory.systemTemp.createTemp('crumb_import'),
    );
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    addTearDown(() => tester.runAsync(() => docs!.delete(recursive: true)));
    await tester.runAsync(
      () =>
          SettingsStore(docs!).save(AppSettings(lastExportAt: DateTime.now())),
    );
    final oats = File('test/fixtures/biscoff_oats.txt').readAsStringSync();

    final router = buildRouter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appPathsProvider.overrideWithValue(
            AppPaths(docsDir: docs!, dbPath: p.join(docs.path, 'x.sqlite')),
          ),
          databaseOpenerProvider.overrideWithValue(() => db),
        ],
        child: RepaintBoundary(
          key: _shotKey,
          child: CrumbTrailApp(router: router),
        ),
      ),
    );

    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> shot(String name) async {
      final dir = _shotDir;
      if (dir == null) return;
      await tester.runAsync(() async {
        final image = await captureImage(tester.element(find.byKey(_shotKey)));
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          p.join(dir, '$name.png'),
        ).writeAsBytes(bytes!.buffer.asUint8List());
      });
    }

    await settle();
    expect(find.text('Paste a recipe'), findsOneWidget);

    router.push('/import');
    await settle();
    await tester.enterText(find.byKey(const Key('pasteBox')), oats);
    await tester.tap(find.text('Read recipe'));
    await settle();
    expect(find.text('Review'), findsOneWidget);
    expect(find.text('oat base'), findsOneWidget);
    expect(find.text('cream layer'), findsOneWidget);
    expect(find.text('½ tsp'), findsWidgets);
    await shot('import-1-review');
    final list = find
        .descendant(
          of: find.byKey(const Key('importReview')),
          matching: find.byType(Scrollable),
        )
        .first;

    await tester.scrollUntilVisible(find.text('Steps'), 300, scrollable: list);
    await tester.drag(list, const Offset(0, -150));
    await settle();
    await shot('import-1b-steps');
    expect(find.text('8 linked amounts'), findsOneWidget);
    expect(
      find.textContaining('stir together 32 g rolled oats'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Version message'),
      300,
      scrollable: list,
    );
    await settle();
    await shot('import-2-review-bottom');

    await tester.tap(find.byKey(const Key('saveImport')));
    await settle();
    expect(
      find.text('Biscoff Cheesecake Overnight Oats (Chia)'),
      findsOneWidget,
    );
    expect(find.textContaining('Rolled oats with chia'), findsOneWidget);
    await tester.tap(find.text('Method'));
    await settle();
    expect(
      find.textContaining('stir together 32 g rolled oats'),
      findsOneWidget,
    );
    await shot('import-3-detail');

    // Paste a changed copy as a new version of the same recipe.
    await tester.tap(find.byType(PopupMenuButton<String>));
    await settle();
    await tester.tap(find.text('Paste new version…'));
    await settle();
    await tester.enterText(
      find.byKey(const Key('pasteBox')),
      oats.replaceAll('32 g rolled oats', '40 g rolled oats'),
    );
    await tester.tap(find.text('Read recipe'));
    await settle();
    await tester.scrollUntilVisible(
      find.text('What changes'),
      300,
      scrollable: list,
    );
    await settle();
    await shot('import-4-new-version');
    expect(
      find.text('1 ingredient and 0 steps differ from v1.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Compare'));
    await settle();
    await shot('import-5-compare');
    await tester.pageBack();
    await settle();
    await tester.tap(find.byKey(const Key('saveImport')));
    await settle();
    await tester.tap(find.text('Method'));
    await settle();
    expect(
      find.textContaining('stir together 40 g rolled oats'),
      findsOneWidget,
    );
    expect(find.textContaining('v2'), findsWidgets);
  });
}
