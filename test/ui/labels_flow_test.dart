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

/// Set SCREENSHOT_DIR to write PNGs of each screen (real fonts are loaded).
final _shotDir = Platform.environment['SCREENSHOT_DIR'];

Future<void> _loadFonts() async {
  final fonts = p.join(
    Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter-sdk/flutter',
    'bin/cache/artifacts/material_fonts',
  );
  Future<void> load(String family, List<String> files) async {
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

  await load('Roboto', [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

Future<void> _shot(WidgetTester tester, String name) async {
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

final _shotKey = GlobalKey();

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'categorise and tag recipes, group the home screen, manage tags',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      if (_shotDir != null) await tester.runAsync(_loadFonts);

      final docs = await tester.runAsync(
        () => Directory.systemTemp.createTemp('crumb_labels'),
      );
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(
        () => tester.runAsync(() async {
          await db.close();
          await docs!.delete(recursive: true);
        }),
      );
      late int brownie;
      await tester.runAsync(() async {
        await SettingsStore(
          docs!,
        ).save(AppSettings(lastExportAt: DateTime.now()));
        brownie = await db.recipeDao.createMaster(name: 'Brownie');
        await db.recipeDao.createVariation(
          parentRecipeId: brownie,
          name: 'Mocha brownie',
        );
        await db.recipeDao.createMaster(name: 'Latte');
      });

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
            child: CrumbTrailApp(router: buildRouter()),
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

      await settle();
      await tester.drag(find.byType(FilterChip).first, const Offset(-600, 0));
      await settle();
      expect(find.text('Uncategorised'), findsNWidgets(2)); // chip, header

      // Labels set from the variation are stored on the master.
      await tester.tap(find.byTooltip('1 variation'));
      await settle();
      await tester.tap(find.text('Mocha brownie'));
      await settle();
      await tester.tap(find.byType(PopupMenuButton<String>));
      await settle();
      await tester.tap(find.text('Category & tags'));
      await settle();
      expect(
        find.text('Shared with Brownie and all its variations.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'Dessert'));
      await tester.tap(find.text('New tag'));
      await settle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Tag'),
        'Chocolate',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await settle();
      expect(
        tester.widget<FilterChip>(find.widgetWithText(FilterChip, 'Chocolate')),
        isA<FilterChip>().having((c) => c.selected, 'selected', true),
      );
      await _shot(tester, 'labels-1-dialog');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await settle();
      final master = await tester.runAsync(() => db.recipeDao.recipe(brownie));
      expect(master!.category, 'dessert');

      // Category view: Brownie under Dessert, Latte uncategorised.
      await tester.pageBack();
      await settle();
      expect(find.text('Dessert'), findsWidgets);
      expect(find.text('Chocolate'), findsNothing); // no tag chips here
      final header = find.text('Uncategorised').last;
      expect(
        tester.getTopLeft(find.text('Brownie')).dy,
        lessThan(tester.getTopLeft(header).dy),
      );
      expect(
        tester.getTopLeft(find.text('Latte')).dy,
        greaterThan(tester.getTopLeft(header).dy),
      );

      await _shot(tester, 'labels-2-home-category');

      // Tag view, remembered in settings.
      await tester.tap(find.byTooltip('View'));
      await settle();
      await tester.tap(find.text('Group by tag'));
      await settle();
      await tester.drag(find.byType(FilterChip).first, const Offset(-600, 0));
      await settle();
      expect(find.text('Chocolate'), findsNWidgets(2)); // chip, header
      expect(find.text('Untagged'), findsWidgets); // chip may be off-screen
      final saved = await tester.runAsync(() => SettingsStore(docs).load());
      expect(saved!.homeGrouping, HomeGrouping.tag);
      await _shot(tester, 'labels-3-home-tag');

      // Rename the tag in Settings → Manage tags.
      await tester.tap(find.byTooltip('Settings'));
      await settle();
      await tester.tap(find.text('Manage tags'));
      await settle();
      await tester.tap(find.byTooltip('Rename Chocolate'));
      await settle();
      await tester.enterText(find.widgetWithText(TextField, 'Tag'), 'Choc');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await settle();
      expect(find.text('Choc'), findsOneWidget);
      await _shot(tester, 'labels-4-manage-tags');
      await tester.pageBack();
      await settle();
      await tester.pageBack();
      await settle();
      await tester.drag(find.byType(FilterChip).first, const Offset(-600, 0));
      await settle();
      expect(find.text('Choc'), findsNWidgets(2));
      expect(find.text('Chocolate'), findsNothing);
    },
  );
}
