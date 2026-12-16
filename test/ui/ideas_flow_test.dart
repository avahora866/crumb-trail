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
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('add, tag, filter, edit and turn an idea into a recipe', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final docs = await tester.runAsync(
      () => Directory.systemTemp.createTemp('crumb_ideas'),
    );
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(
      () => tester.runAsync(() async {
        await db.close();
        await docs!.delete(recursive: true);
      }),
    );
    await tester.runAsync(() async {
      await SettingsStore(
        docs!,
      ).save(AppSettings(lastExportAt: DateTime.now()));
      await db.ideaDao.addIdea(name: 'Miso salmon', tags: ['Meal']);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appPathsProvider.overrideWithValue(
            AppPaths(docsDir: docs!, dbPath: p.join(docs.path, 'x.sqlite')),
          ),
          databaseOpenerProvider.overrideWithValue(() => db),
        ],
        child: CrumbTrailApp(router: buildRouter()),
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
    await tester.tap(find.byTooltip('Meal ideas'));
    await settle();
    expect(find.text('Miso salmon'), findsOneWidget);

    // Add a dessert idea with a new tag.
    await tester.tap(find.text('New idea'));
    await settle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Dish'),
      'Basque cheesecake',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Notes (optional)'),
      'From the Sunday market',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Link (optional)'),
      'www.example.com/basque',
    );
    await tester.tap(find.widgetWithText(FilterChip, 'Dessert'));
    await tester.tap(find.text('New tag'));
    await settle();
    await tester.enterText(find.widgetWithText(TextField, 'Tag'), 'Weekend');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle();
    expect(
      tester.widget<FilterChip>(find.widgetWithText(FilterChip, 'Weekend')),
      isA<FilterChip>().having((c) => c.selected, 'selected', true),
    );
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await settle();
    expect(find.text('Basque cheesecake'), findsOneWidget);
    expect(find.text('From the Sunday market'), findsOneWidget);
    expect(find.text('example.com'), findsOneWidget);

    // Filter by tag.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Dessert'));
    await settle();
    expect(find.text('Basque cheesecake'), findsOneWidget);
    expect(find.text('Miso salmon'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Meal'));
    await settle();
    expect(find.text('Basque cheesecake'), findsNothing);
    expect(find.text('Miso salmon'), findsOneWidget);

    // Edit: rename.
    await tester.tap(find.text('Miso salmon'));
    await settle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Dish'),
      'Miso-glazed salmon',
    );
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await settle();
    expect(find.text('Miso-glazed salmon'), findsOneWidget);

    // Start a recipe from it; the idea goes once the recipe is saved.
    await tester.tap(find.byTooltip('Idea actions'));
    await settle();
    await tester.tap(find.text('Start recipe'));
    await settle();
    expect(find.text('New: Miso-glazed salmon'), findsOneWidget);
    await tester.ensureVisible(find.text('Add step'));
    await tester.tap(find.text('Add step'));
    await settle();
    await tester.enterText(find.byType(TextField).last, 'Glaze and grill.');
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await settle();
    await tester.tap(find.text('Save'));
    await settle();
    await tester.tap(find.text('Method'));
    await settle();
    expect(find.text('Glaze and grill.'), findsOneWidget);

    final ideas = await tester.runAsync(() => db.ideaDao.listIdeas());
    expect([for (final i in ideas!) i.row.name], ['Basque cheesecake']);
    expect(ideas.single.tags, ['Dessert', 'Weekend']);
    expect(ideas.single.row.link, 'https://www.example.com/basque');
    final recipes = await tester.runAsync(() => db.recipeDao.allRecipes());
    expect(recipes!.single.name, 'Miso-glazed salmon');
  });
}
