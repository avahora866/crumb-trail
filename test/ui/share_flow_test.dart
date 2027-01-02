import 'dart:io';

import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/main.dart';
import 'package:crumb_trail/state/providers.dart';
import 'package:crumb_trail/state/settings.dart';
import 'package:crumb_trail/ui/router.dart';
import 'package:crumb_trail/ui/share_receiver.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const channel = MethodChannel('crumb_trail/share');

  testWidgets('every share opens a new idea with the link filled in', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final docs = await tester.runAsync(
      () => Directory.systemTemp.createTemp('crumb_share'),
    );
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(
      () => tester.runAsync(() async {
        await db.close();
        await docs!.delete(recursive: true);
      }),
    );
    await tester.runAsync(
      () =>
          SettingsStore(docs!).save(AppSettings(lastExportAt: DateTime.now())),
    );
    // The app was launched by a share.
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'takeSharedText'
          ? 'https://www.instagram.com/reel/abc/?igsh=1'
          : null,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final router = buildRouter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appPathsProvider.overrideWithValue(
            AppPaths(docsDir: docs!, dbPath: p.join(docs.path, 'x.sqlite')),
          ),
          databaseOpenerProvider.overrideWithValue(() => db),
        ],
        child: CrumbTrailApp(router: router),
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

    String field(String label) => tester
        .widget<TextField>(find.widgetWithText(TextField, label))
        .controller!
        .text;

    await settle();
    await ShareReceiver(router).start();
    await settle();
    expect(field('Dish'), '');
    expect(
      field('Link (optional)'),
      'https://www.instagram.com/reel/abc/?igsh=1',
    );
    expect(field('Notes (optional)'), '');

    // The name is the user's to give.
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await settle();
    expect(find.text('Give the idea a name'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Dish'), 'Ramen');
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await settle();

    // Shared while the app is open: a whole recipe is an idea too.
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(
        const MethodCall('sharedText', 'Brownie\nINGREDIENTS\n200 g sugar'),
      ),
      (_) {},
    );
    await settle();
    expect(find.text('New idea'), findsOneWidget);
    expect(field('Link (optional)'), '');
    expect(field('Notes (optional)'), 'Brownie\nINGREDIENTS\n200 g sugar');
    await tester.enterText(find.widgetWithText(TextField, 'Dish'), 'Brownie');
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await settle();

    final ideas = await tester.runAsync(() => db.ideaDao.listIdeas());
    expect(
      {for (final i in ideas!) i.row.name: i.row.link},
      {'Ramen': 'https://www.instagram.com/reel/abc/?igsh=1', 'Brownie': null},
    );
    expect(await tester.runAsync(() => db.recipeDao.allRecipes()), isEmpty);
  });
}
