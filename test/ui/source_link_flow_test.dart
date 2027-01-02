import 'dart:io';

import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/main.dart';
import 'package:crumb_trail/state/providers.dart';
import 'package:crumb_trail/state/settings.dart';
import 'package:crumb_trail/ui/router.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Starts the app on an in-memory database filled by [seed].
Future<(AppDatabase, GoRouter)> _start(
  WidgetTester tester,
  Future<void> Function(AppDatabase db) seed,
) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final docs = (await tester.runAsync(
    () => Directory.systemTemp.createTemp('crumb_link'),
  ))!;
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(
    () => tester.runAsync(() async {
      await db.close();
      await docs.delete(recursive: true);
    }),
  );
  await tester.runAsync(() async {
    await SettingsStore(docs).save(AppSettings(lastExportAt: DateTime.now()));
    await seed(db);
  });
  final router = buildRouter();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appPathsProvider.overrideWithValue(
          AppPaths(docsDir: docs, dbPath: p.join(docs.path, 'x.sqlite')),
        ),
        databaseOpenerProvider.overrideWithValue(() => db),
      ],
      child: CrumbTrailApp(router: router),
    ),
  );
  await _settle(tester);
  return (db, router);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<void> addStepAndSave(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Add step'));
    await tester.tap(find.text('Add step'));
    await _settle(tester);
    await tester.enterText(find.byType(TextField).last, 'Glaze and grill.');
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await _settle(tester);
    await tester.tap(find.text('Save'));
    await _settle(tester);
  }

  testWidgets("a recipe started from an idea keeps the idea's link", (
    tester,
  ) async {
    final (db, _) = await _start(
      tester,
      (db) => db.ideaDao.addIdea(
        name: 'Miso salmon',
        link: 'https://www.instagram.com/reel/abc/',
      ),
    );
    await tester.tap(find.byTooltip('Meal ideas'));
    await _settle(tester);
    await tester.tap(find.byTooltip('Idea actions'));
    await _settle(tester);
    await tester.tap(find.text('Start recipe'));
    await _settle(tester);
    await addStepAndSave(tester);

    expect(find.text('Start cooking'), findsOneWidget);
    expect(find.text('instagram.com'), findsOneWidget);
    final recipes = await tester.runAsync(() => db.recipeDao.allRecipes());
    expect(recipes!.single.sourceLink, 'https://www.instagram.com/reel/abc/');
    expect(await tester.runAsync(() => db.ideaDao.listIdeas()), isEmpty);
  });

  testWidgets('a recipe still saves if its idea is already gone', (
    tester,
  ) async {
    final (db, router) = await _start(tester, (_) async {});
    router.push('/new?name=Toast&idea=99');
    await _settle(tester);
    await addStepAndSave(tester);
    final recipes = await tester.runAsync(() => db.recipeDao.allRecipes());
    expect(recipes!.single.name, 'Toast');
  });

  testWidgets('add and clear the link on a main recipe, not a variation', (
    tester,
  ) async {
    late int master;
    late int child;
    final (_, router) = await _start(tester, (db) async {
      master = await db.recipeDao.createMaster(name: 'Brownie');
      child = await db.recipeDao.createVariation(
        parentRecipeId: master,
        name: 'Mint brownie',
      );
    });

    Future<void> editLink(String link) async {
      await tester.tap(find.byType(PopupMenuButton<String>).last);
      await _settle(tester);
      await tester.tap(find.text('Edit source link'));
      await _settle(tester);
      await tester.enterText(find.widgetWithText(TextField, 'Link'), link);
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await _settle(tester);
    }

    router.push('/recipe/$master');
    await _settle(tester);
    expect(find.byIcon(Icons.link), findsNothing);
    await editLink('www.instagram.com/p/abc');
    expect(find.text('instagram.com'), findsOneWidget);

    router.pushReplacement('/recipe/$child');
    await _settle(tester);
    expect(find.text('Variation of Brownie'), findsOneWidget);
    expect(find.byIcon(Icons.link), findsNothing);
    await tester.tap(find.byType(PopupMenuButton<String>).last);
    await _settle(tester);
    expect(find.text('Edit description'), findsOneWidget);
    expect(find.text('Edit source link'), findsNothing);
    await tester.tapAt(const Offset(5, 900));
    await _settle(tester);

    router.pushReplacement('/recipe/$master');
    await _settle(tester);
    await editLink('');
    expect(find.byIcon(Icons.link), findsNothing);
  });
}
