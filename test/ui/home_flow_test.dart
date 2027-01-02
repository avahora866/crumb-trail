import 'dart:io';
import 'dart:ui' as ui;

import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/domain/category.dart';
import 'package:crumb_trail/main.dart';
import 'package:crumb_trail/state/providers.dart';
import 'package:crumb_trail/state/settings.dart';
import 'package:crumb_trail/ui/router.dart';
import 'package:crumb_trail/ui/widgets.dart';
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

/// [text] as a label on a row, not on a chip.
Finder _label(String text) => find.widgetWithText(Badge2, text);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('search, favourite, filter and sort the recipe list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (_shotDir != null) await tester.runAsync(_loadFonts);

    final docs = await tester.runAsync(
      () => Directory.systemTemp.createTemp('crumb_home'),
    );
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(
      () => tester.runAsync(() async {
        await db.close();
        await docs!.delete(recursive: true);
      }),
    );
    late int latte;
    late int mint;
    await tester.runAsync(() async {
      await SettingsStore(
        docs!,
      ).save(AppSettings(lastExportAt: DateTime.now()));
      final brownie = await db.recipeDao.createMaster(name: 'Brownie');
      mint = await db.recipeDao.createVariation(
        parentRecipeId: brownie,
        name: 'Mint brownie',
      );
      await db.recipeDao.createVariation(
        parentRecipeId: mint,
        name: 'Mint choc chip',
      );
      final choc = await db.tagDao.addTag('Chocolate');
      await db.tagDao.setLabels(
        brownie,
        category: RecipeCategory.dessert,
        tagIds: [choc],
      );
      latte = await db.recipeDao.createMaster(name: 'Latte');
      await db.tagDao.setLabels(
        latte,
        category: RecipeCategory.beverage,
        tagIds: [],
      );
      await db.recipeDao.createMaster(name: 'Toast');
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
    // Sections by category; variations behind a pill.
    expect(find.text('3 recipes'), findsOneWidget);
    expect(find.text('Dessert'), findsWidgets);
    expect(find.text('Uncategorised'), findsWidgets);
    expect(find.text('Mint brownie'), findsNothing);
    await _shot(tester, 'home-1-list');

    // The pill opens a sheet with every variation and what it changes.
    await tester.tap(find.byTooltip('2 variations'));
    await settle();
    expect(find.text('Brownie variations'), findsOneWidget);
    expect(find.text('Mint brownie'), findsOneWidget);
    expect(find.text('Mint choc chip'), findsOneWidget);
    expect(find.text('Same as Brownie'), findsOneWidget);
    expect(find.text('of Mint brownie · Same as Mint brownie'), findsOneWidget);
    // Star a variation in the sheet; the star updates in place.
    await tester.tap(find.byTooltip('Add Mint choc chip to favourites'));
    await settle();
    expect(
      find.byTooltip('Remove Mint choc chip from favourites'),
      findsOneWidget,
    );
    await _shot(tester, 'home-1b-sheet');
    await tester.tapAt(const Offset(200, 60)); // dismiss
    await settle();
    expect(find.text('Brownie variations'), findsNothing);

    // A search hit on a grand-child shows its master with the match below.
    await tester.enterText(find.byType(SearchBar), '  CHOC CHIP ');
    await settle();
    expect(find.text('1 recipe'), findsOneWidget);
    expect(find.text('Latte'), findsNothing);
    expect(find.text('Mint choc chip'), findsOneWidget);
    expect(find.text('Mint brownie'), findsNothing);
    await tester.enterText(find.byType(SearchBar), 'mint');
    await settle();
    expect(find.text('Mint brownie'), findsOneWidget);
    expect(find.text('Mint choc chip'), findsOneWidget);
    await tester.enterText(find.byType(SearchBar), 'pizza');
    await settle();
    expect(find.text('No recipes match "pizza".'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await settle();
    expect(find.text('3 recipes'), findsOneWidget);

    // Star Latte, then show favourites only.
    await tester.tap(
      find
          .descendant(
            of: find.ancestor(
              of: find.text('Latte'),
              matching: find.byType(Row),
            ),
            matching: find.byTooltip('Add Latte to favourites'),
          )
          .first,
    );
    await settle();
    expect(
      (await tester.runAsync(() => db.recipeDao.recipe(latte)))!.favourite,
      isTrue,
    );
    await tester.tap(find.text('Favourites'));
    await settle();
    // Starred variations are rows of their own.
    expect(find.text('2 recipes'), findsOneWidget);
    expect(find.text('Latte'), findsOneWidget);
    expect(find.text('Mint choc chip'), findsOneWidget);
    expect(
      find.text('Variation of Mint brownie: Same as Mint brownie'),
      findsOneWidget,
    );
    expect(find.text('Brownie'), findsNothing);
    await _shot(tester, 'home-2-favourites');
    await tester.tap(find.byTooltip('Remove Latte from favourites'));
    await settle();
    await tester.tap(find.byTooltip('Remove Mint choc chip from favourites'));
    await settle();
    expect(
      find.text('Tap the star on a recipe or variation to add it here.'),
      findsOneWidget,
    );

    // A category chip, then sort by recently cooked (saved in settings).
    await tester.dragUntilVisible(
      find.text('Beverage'),
      find.text('Favourites'),
      const Offset(-120, 0),
    );
    await settle();
    await tester.tap(find.text('Beverage'));
    await settle();
    expect(find.text('Latte'), findsOneWidget);
    expect(find.text('Toast'), findsNothing);
    await tester.dragUntilVisible(
      find.text('All'),
      find.text('Beverage'),
      const Offset(120, 0),
    );
    await settle();
    await tester.tap(find.text('All'));
    await settle();
    await tester.tap(find.byTooltip('View'));
    await settle();
    await tester.tap(find.text('Recently cooked'));
    await settle();
    expect(find.text('Dessert'), findsOneWidget); // the chip; no header
    expect(find.textContaining('Not cooked'), findsNothing);
    expect(_label('Not tried'), findsNWidgets(3));
    final saved = await tester.runAsync(() => SettingsStore(docs).load());
    expect(saved!.homeSort, HomeSort.recent);

    /// Scrolls the chip row from its start to the chip, then taps it.
    Future<void> tapChip(String t) async {
      final row = find
          .ancestor(
            of: find.byType(FilterChip),
            matching: find.byType(ListView),
          )
          .first;
      await tester.drag(row, const Offset(2000, 0));
      await settle();
      final chip = find.widgetWithText(FilterChip, t);
      await tester.dragUntilVisible(chip, row, const Offset(-60, 0));
      await tester.ensureVisible(chip);
      await settle();
      await tester.tap(chip);
      await settle();
    }

    Future<void> bake(int recipe) async {
      await tester.runAsync(() async {
        final head = await db.versionDao.mainHead(recipe);
        await db.bakeDao.logBake(leafVersionId: head!.id);
      });
      await settle();
    }

    // Cooking a recipe takes its label off.
    await bake(latte);
    expect(_label('Not tried'), findsNWidgets(2));
    expect(find.textContaining('Cooked today'), findsOneWidget);

    // The toggle combines with the other chips.
    await tapChip('Not tried');
    expect(find.text('2 recipes'), findsOneWidget);
    expect(find.text('Latte'), findsNothing);
    await _shot(tester, 'home-3-not-tried');
    await tapChip('Dessert');
    expect(find.text('1 recipe'), findsOneWidget);
    expect(find.text('Brownie'), findsOneWidget);
    expect(find.text('Toast'), findsNothing);

    // Cooking a variation tries its master; the last one leaves a message.
    await bake(mint);
    expect(find.text('Brownie'), findsNothing);
    expect(find.text("You've tried everything here."), findsOneWidget);

    // Sections (A–Z) hold only untried recipes too.
    await tapChip('All');
    await tester.tap(find.byTooltip('View'));
    await settle();
    await tester.tap(find.text('Sort A–Z'));
    await settle();
    expect(find.text('1 recipe'), findsOneWidget);
    expect(find.text('Toast'), findsOneWidget);
    expect(find.text('Brownie'), findsNothing);
    expect(find.text('Latte'), findsNothing);

    // Off again: everything is back; the sheet labels the untried variation.
    await tapChip('Not tried');
    expect(find.text('3 recipes'), findsOneWidget);
    await _shot(tester, 'home-4-mixed');
    await tester.tap(find.byTooltip('2 variations'));
    await settle();
    // Toast behind the sheet, and Mint choc chip in it.
    expect(_label('Not tried'), findsNWidgets(2));
    await _shot(tester, 'home-5-sheet');
  });
}
