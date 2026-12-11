import 'dart:io';

import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/domain/models.dart';
import 'package:crumb_trail/main.dart';
import 'package:crumb_trail/state/providers.dart';
import 'package:crumb_trail/state/settings.dart';
import 'package:crumb_trail/ui/router.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'Remove on a warning drops an override made in this editing session',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final docs = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('crumb_editor'),
      ))!;
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(
        () => tester.runAsync(() async {
          await db.close();
          await docs.delete(recursive: true);
        }),
      );
      late int child;
      await tester.runAsync(() async {
        await SettingsStore(
          docs,
        ).save(AppSettings(lastExportAt: DateTime.now()));
        final butter = await db.recipeDao.getOrCreateIngredient('Butter');
        final sugar = await db.recipeDao.getOrCreateIngredient('Sugar');
        final brownie = await db.recipeDao.createMaster(
          name: 'Brownie',
          lines: [
            for (final (i, ing, g) in [(0, butter, 150.0), (1, sugar, 200.0)])
              VersionLine(
                position: i,
                ingredientId: ing.id,
                ingredientName: ing.name,
                op: Op.base,
                amount: g,
                unit: 'g',
              ),
          ],
        );
        child = await db.recipeDao.createVariation(
          parentRecipeId: brownie,
          name: 'Child',
        );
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
      Future<void> settle() async {
        for (var i = 0; i < 8; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      router.push('/recipe/$child/edit');
      await settle();
      expect(find.textContaining('Built on Brownie v1'), findsOneWidget);

      // Replace Butter with Sugar, which the parent already has: the
      // editor warns that the existing Sugar line is dropped.
      await tester.tap(find.text('Butter'));
      await settle();
      await tester.tap(find.text('Replace'));
      await settle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Ingredient'),
        'Sugar',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'OK'));
      await settle();
      expect(find.text('1 override needs review'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Remove'));
      await settle();
      expect(find.text('1 override needs review'), findsNothing);
      expect(find.text('Butter'), findsOneWidget);
    },
  );
}
