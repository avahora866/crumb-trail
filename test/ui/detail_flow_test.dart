import 'dart:io';
import 'dart:ui' as ui;

import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/domain/category.dart';
import 'package:crumb_trail/domain/models.dart';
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

  testWidgets('recipe detail: favourite, actions, variations, method switch', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (_shotDir != null) await tester.runAsync(_loadFonts);

    final docs = await tester.runAsync(
      () => Directory.systemTemp.createTemp('crumb_detail'),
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
      final butter = await db.recipeDao.getOrCreateIngredient('Butter');
      brownie = await db.recipeDao.createMaster(
        name: 'Brownie',
        description: 'Fudgy and dark.',
        calories: 310,
        protein: 4,
        lines: [
          VersionLine(
            position: 0,
            ingredientId: butter.id,
            ingredientName: 'Butter',
            op: Op.base,
            amount: 150,
            unit: 'g',
          ),
        ],
        steps: const [
          VersionStep(
            stepKey: 'melt',
            op: StepOp.base,
            text: 'Melt the butter slowly.',
            position: 0,
          ),
        ],
      );
      final choc = await db.tagDao.addTag('Chocolate');
      await db.tagDao.setLabels(
        brownie,
        category: RecipeCategory.dessert,
        tagIds: [choc],
      );
      await db.bakeDao.logBake(
        leafVersionId: (await db.versionDao.mainHead(brownie))!.id,
        rating: 9,
      );
      await db.recipeDao.createVariation(
        parentRecipeId: brownie,
        name: 'Mint brownie',
      );
      // Brownie v2, so Mint brownie is Behind.
      final head = await db.versionDao.loadVersion(
        (await db.versionDao.mainHead(brownie))!.id,
      );
      await db.versionDao.saveEdit(
        branchId: (await db.recipeDao.recipe(brownie)).mainBranchId!,
        lines: head.lines,
        steps: head.steps,
        message: 'Same again',
      );
    });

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

    await settle();
    router.push('/recipe/$brownie');
    await settle();

    expect(find.text('Dessert · #Chocolate'), findsOneWidget);
    expect(find.text('Fudgy and dark.'), findsOneWidget);
    expect(find.text('main · v2'), findsOneWidget);
    expect(find.text('★ 9'), findsOneWidget);
    expect(find.text('310 kcal'), findsOneWidget);
    expect(find.text('4 g protein'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Start cooking'), findsOneWidget);
    for (final a in [
      'I made this',
      'Edit',
      'Variation',
      'Bake log',
      'History',
    ]) {
      expect(find.text(a), findsOneWidget, reason: a);
    }
    expect(find.text('Variations (1)'), findsOneWidget);

    // Ingredients first; the switch shows the method instead.
    expect(find.text('150 g'), findsOneWidget);
    expect(find.text('Melt the butter slowly.'), findsNothing);
    await _shot(tester, 'detail-1');
    await tester.tap(find.text('Method'));
    await settle();
    expect(find.text('Melt the butter slowly.'), findsOneWidget);
    expect(find.text('150 g'), findsNothing);

    // Favourite from the detail screen.
    await tester.tap(find.byTooltip('Add Brownie to favourites'));
    await settle();
    expect(
      (await tester.runAsync(() => db.recipeDao.recipe(brownie)))!.favourite,
      isTrue,
    );
    expect(find.byTooltip('Remove Brownie from favourites'), findsOneWidget);

    // Branch chip opens the branch sheet.
    await tester.tap(find.text('main · v2'));
    await settle();
    expect(find.text('Branch'), findsOneWidget);
    await tester.tapAt(const Offset(200, 40)); // dismiss
    await settle();

    // The Variations tab lists them with what they change.
    await tester.ensureVisible(find.text('Variations (1)'));
    await tester.tap(find.text('Variations (1)'));
    await settle();
    expect(find.text('Same as Brownie'), findsOneWidget);
    expect(find.text('Behind Brownie v1 → v2'), findsOneWidget);
    expect(find.text('New variation of Brownie'), findsOneWidget);
    await _shot(tester, 'detail-2-variations');

    // Star a variation from its tile.
    await tester.tap(find.byTooltip('Add Mint brownie to favourites'));
    await settle();
    final mint = (await tester.runAsync(
      () async => (await db.recipeDao.childrenOf(brownie)).single,
    ))!;
    expect(mint.favourite, isTrue);

    // A variation page: star, link to its parent, Preview with… in the menu.
    await tester.tap(find.text('Mint brownie'));
    await settle();
    expect(find.text('Brownie v1 → Mint brownie v1'), findsOneWidget);
    expect(find.text('Variation of Brownie'), findsOneWidget);
    expect(
      find.byTooltip('Remove Mint brownie from favourites'),
      findsOneWidget,
    );
    expect(find.textContaining('Variations ('), findsNothing);

    // Reject the parent update: the card goes; Undo in the snackbar.
    Future<void> reject() async {
      expect(find.text('Behind Brownie v1 → v2'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Reject'));
      await settle();
      expect(find.text('Reject Brownie v2?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Reject'));
      await settle();
    }

    expect(find.byType(PopupMenuButton<String>), findsOneWidget);
    await reject();
    expect(find.text('Rejected Brownie v2'), findsOneWidget); // snackbar
    expect(find.text('Behind Brownie v1 → v2'), findsNothing);
    expect(find.text('Undo reject'), findsNothing);
    expect(
      (await tester.runAsync(() => db.versionDao.behindInfo(mint.id))),
      isNull,
    );
    await _shot(tester, 'detail-3-rejected');
    await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
    await settle();
    expect(find.text('Behind Brownie v1 → v2'), findsOneWidget);

    // Reject again; the snackbar goes by itself, and the ⋮ menu offers
    // the rejected update for review.
    await reject();
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await settle();
    expect(find.text('Rejected Brownie v2'), findsNothing);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await settle();
    expect(find.text('Review rejected update'), findsOneWidget);
    expect(find.text('Preview with…'), findsOneWidget);
    await _shot(tester, 'detail-4-menu');
    await tester.tap(find.text('Review rejected update'));
    await settle();
    expect(find.text('Parent update'), findsOneWidget);
    expect(find.text('Keep rejected'), findsOneWidget);
  });
}
