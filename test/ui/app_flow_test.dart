import 'dart:io';
import 'dart:ui' as ui;

import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/domain/models.dart';
import 'package:crumb_trail/main.dart';
import 'package:crumb_trail/state/providers.dart';
import 'package:crumb_trail/state/settings.dart';
import 'package:crumb_trail/state/timer_alerts.dart';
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

VersionLine base(
  int pos,
  IngredientRow i,
  double amount, [
  String unit = 'g',
]) => VersionLine(
  position: pos,
  ingredientId: i.id,
  ingredientName: i.name,
  op: Op.base,
  amount: amount,
  unit: unit,
);

/// Records the notifications cooking mode schedules and cancels.
class _FakeAlerts implements TimerAlerts {
  final scheduled = <int, (DateTime, String, String)>{};
  final cancelled = <int>[];
  final clockTimers = <(Duration, String)>[];
  var permissionAsked = false;

  /// Whether a Clock app takes the timers.
  var clockWorks = false;

  @override
  Future<void> requestPermission() async => permissionAsked = true;
  @override
  Future<void> schedule(int id, DateTime at, String title, String body) async =>
      scheduled[id] = (at, title, body);
  @override
  Future<void> cancel(int id) async => cancelled.add(id);
  @override
  Future<bool> startClockTimer(Duration length, String label) async {
    clockTimers.add((length, label));
    return clockWorks;
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('tree, detail, editor, history, accept, bakes, compare', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(_loadFonts);

    final docs = await tester.runAsync(
      () => Directory.systemTemp.createTemp('crumb_ui'),
    );
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(
      () => tester.runAsync(() async {
        await db.close();
        await docs!.delete(recursive: true);
      }),
    );
    late int brownie, biscoff;
    await tester.runAsync(() async {
      // Mark the backup as recent so the reminder card stays out of the way.
      await SettingsStore(
        docs!,
      ).save(AppSettings(lastExportAt: DateTime.now()));
      final dao = db.recipeDao;
      final butter = await dao.getOrCreateIngredient('Butter');
      final sugar = await dao.getOrCreateIngredient('Caster sugar');
      final flour = await dao.getOrCreateIngredient('Flour');
      final eggs = await dao.getOrCreateIngredient('Eggs', defaultUnit: 'pcs');
      final spread = await dao.getOrCreateIngredient('Biscoff spread');
      brownie = await dao.createMaster(
        name: 'Brownie',
        lines: [
          base(0, butter, 150),
          base(1, sugar, 200),
          base(2, flour, 100),
          base(3, eggs, 3, 'pcs'),
        ],
        steps: const [
          VersionStep(
            stepKey: 'melt',
            op: StepOp.base,
            text: 'Melt the butter and chocolate.',
            position: 0,
          ),
          VersionStep(
            stepKey: 'mix',
            op: StepOp.base,
            text: 'Whisk in sugar and eggs.',
            position: 1,
          ),
          VersionStep(
            stepKey: 'bake',
            op: StepOp.base,
            text: 'Bake 25 min at 180°C.',
            position: 2,
          ),
        ],
      );
      biscoff = await dao.createVariation(
        parentRecipeId: brownie,
        name: 'Biscoff brownie',
      );
      final biscoffMain = (await dao.recipe(biscoff)).mainBranchId!;
      await db.versionDao.saveEdit(
        branchId: biscoffMain,
        message: 'Sugar −20%, add Biscoff',
        lines: [
          VersionLine(
            position: 0,
            ingredientId: sugar.id,
            ingredientName: sugar.name,
            op: Op.adjust,
            relativePct: -20,
          ),
          VersionLine(
            position: 1,
            ingredientId: spread.id,
            ingredientName: spread.name,
            op: Op.add,
            amount: 100,
            unit: 'g',
          ),
        ],
        steps: const [
          VersionStep(
            stepKey: 'swirl',
            op: StepOp.insert,
            text: 'Swirl warm Biscoff on top.',
            afterStepKey: 'mix',
            position: 0,
          ),
        ],
      );
      final leaf = (await db.versionDao.mainHead(biscoff))!.id;
      await db.bakeDao.logBake(
        leafVersionId: leaf,
        rating: 7,
        notes: 'Slightly dry',
        bakedAt: 1000,
      );
      // Brownie moves on: Biscoff becomes Behind.
      final head = await db.versionDao.loadVersion(
        (await db.versionDao.mainHead(brownie))!.id,
      );
      await db.versionDao.saveEdit(
        branchId: (await dao.recipe(brownie)).mainBranchId!,
        message: 'Sugar 200 g → 250 g',
        lines: [
          for (final l in head.lines)
            l.ingredientId == sugar.id ? l.copyWith(amount: 250) : l,
        ],
        steps: head.steps,
      );
      await db.versionDao.acceptParentUpdate(recipeId: biscoff);
      await db.bakeDao.logBake(
        leafVersionId: (await db.versionDao.mainHead(biscoff))!.id,
        rating: 9,
        notes: 'Perfect',
        bakedAt: 2000,
      );
      final head2 = await db.versionDao.loadVersion(
        (await db.versionDao.mainHead(brownie))!.id,
      );
      await db.versionDao.saveEdit(
        branchId: (await dao.recipe(brownie)).mainBranchId!,
        message: 'Flour 100 g → 90 g',
        lines: [
          for (final l in head2.lines)
            l.ingredientId == flour.id ? l.copyWith(amount: 90) : l,
        ],
        steps: head2.steps,
      );
    });

    final router = buildRouter();
    final alerts = _FakeAlerts();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appPathsProvider.overrideWithValue(
            AppPaths(docsDir: docs!, dbPath: p.join(docs.path, 'x.sqlite')),
          ),
          databaseOpenerProvider.overrideWithValue(() => db),
          timerAlertsProvider.overrideWithValue(alerts),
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
    expect(find.text('Brownie'), findsOneWidget);
    await tester.tap(find.byTooltip('1 variation, 1 behind'));
    await settle();
    expect(find.text('1 variation · 1 behind'), findsOneWidget);
    expect(find.text('Biscoff brownie'), findsOneWidget);
    expect(find.text('Behind Brownie v2 → v3'), findsOneWidget);
    expect(find.textContaining('★ 9'), findsOneWidget);
    await _shot(tester, '1-home');

    // Detail of the variation: resolved amounts and tags.
    await tester.tap(find.text('Biscoff brownie'));
    await settle();
    expect(find.text('200 g'), findsOneWidget); // 250 g − 20%
    expect(find.text('adjusted −20%'), findsOneWidget);
    expect(find.text('added'), findsOneWidget);
    await tester.tap(find.text('Method'));
    await settle();
    expect(find.text('Swirl warm Biscoff on top.'), findsOneWidget);
    await tester.tap(find.text('Ingredients'));
    await settle();
    await _shot(tester, '2-detail');

    // Calories and protein per serving.
    await tester.tap(find.byType(PopupMenuButton<String>));
    await settle();
    await tester.tap(find.text('Edit calories & protein'));
    await settle();
    await tester.enterText(find.byKey(const Key('caloriesField')), '430');
    await tester.enterText(find.byKey(const Key('proteinField')), '6.5');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle();
    expect(find.text('430 kcal'), findsOneWidget);
    expect(find.text('6.5 g protein'), findsOneWidget);
    await _shot(tester, '2-detail-nutrition');

    // Cooking mode: ingredients, scaling, steps and a timer.
    await tester.tap(find.text('Start cooking'));
    await settle();
    expect(find.text('Gather your ingredients'), findsOneWidget);
    expect(find.text('430 kcal · 6.5 g protein per serving'), findsOneWidget);
    await tester.tap(find.text('2×'));
    await settle();
    expect(find.textContaining('400 g'), findsOneWidget); // 200 g sugar × 2
    await _shot(tester, '2a-cook-ingredients');
    await tester.tap(find.text('Start'));
    await settle();
    expect(find.text('Step 1 of 4'), findsOneWidget);
    expect(find.text('Melt the butter and chocolate.'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Next').hitTestable());
      await settle();
    }
    expect(find.text('Step 4 of 4'), findsOneWidget);
    await tester.tap(find.text('Start 25 min timer'));
    await tester.pump(const Duration(seconds: 2));
    await settle();
    expect(find.textContaining('24:5'), findsOneWidget);
    // A system notification is scheduled for when the timer ends.
    expect(alerts.permissionAsked, isTrue);
    expect(alerts.scheduled, hasLength(1));
    final (at, alertTitle, alertBody) = alerts.scheduled.values.single;
    expect(alertTitle, 'Step 4 timer is up');
    expect(alertBody, startsWith('25 min'));
    expect(
      at.difference(DateTime.now()).inSeconds,
      inInclusiveRange(23 * 60, 25 * 60),
    );
    final alertId = alerts.scheduled.keys.single;
    // The phone's Clock app was asked first; it had none, so the app rings.
    expect(alerts.clockTimers, hasLength(1));
    // Pausing cancels it; resuming schedules it again.
    await tester.tap(find.byTooltip('Pause'));
    await settle();
    expect(alerts.cancelled, [alertId]);
    expect(find.textContaining('in Clock too'), findsNothing);
    alerts.scheduled.clear();
    await tester.tap(find.byTooltip('Resume'));
    await settle();
    expect(alerts.scheduled.keys, [alertId]);
    await tester.tap(find.byTooltip('Cancel'));
    await settle();
    expect(alerts.cancelled, [alertId, alertId]);

    // With a Clock app, Clock runs and rings for the timer, not the app.
    alerts
      ..clockWorks = true
      ..clockTimers.clear()
      ..scheduled.clear()
      ..cancelled.clear();
    await tester.tap(find.text('Start 25 min timer'));
    await tester.pump(const Duration(seconds: 2));
    await settle();
    expect(find.textContaining('24:5'), findsOneWidget);
    final (clockLength, clockLabel) = alerts.clockTimers.single;
    expect(clockLength, const Duration(minutes: 25));
    expect(clockLabel, startsWith('Step 4'));
    expect(alerts.scheduled, isEmpty);
    // Android has no way to pause it in Clock, so the app says to.
    await tester.tap(find.byTooltip('Pause'));
    await settle();
    expect(find.text('Pause the step 4 timer in Clock too'), findsOneWidget);
    await tester.tap(find.byTooltip('Resume'));
    await settle();
    expect(alerts.scheduled, isEmpty);
    expect(alerts.cancelled, isEmpty);
    // Let the Clock reminder go before tapping the bottom bar.
    await tester.pump(const Duration(seconds: 5));
    await settle();
    await _shot(tester, '2b-cook-step');
    await tester.tap(find.text('Finish'));
    await settle();
    expect(find.text('All done!'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await settle();
    expect(find.text('Stop cooking?'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await settle();
    expect(find.text('Start cooking'), findsOneWidget);
    // Leaving cooking mode clears the timer; Clock keeps its own.
    expect(alerts.cancelled, isEmpty);

    // Accept the update.
    await tester.tap(find.text('Review'));
    await settle();
    expect(find.text('Accept v3'), findsOneWidget);
    await _shot(tester, '3-accept');
    await tester.tap(find.text('Accept v3'));
    await settle();
    expect(find.textContaining('Behind'), findsNothing);

    // Editor for the variation.
    await tester.tap(find.text('Edit'));
    await settle();
    expect(find.textContaining('Built on Brownie v3'), findsOneWidget);
    expect(find.text('250 g → 200 g'), findsOneWidget);
    await _shot(tester, '4-editor');
    await tester.tap(find.text('Flour'));
    await settle();
    expect(find.text('Adjust %'), findsOneWidget);
    await _shot(tester, '5-override-sheet');
    await tester.tap(find.text('Remove'));
    await settle();
    expect(find.text('Restore'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await settle();
    expect(find.text('Describe this change'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle();
    expect(find.text('Flour'), findsNothing);

    // History.
    await tester.tap(find.text('History'));
    await settle();
    expect(find.text('main'), findsOneWidget);
    await _shot(tester, '6-history');
    router.pop();
    await settle();

    // Bake log and comparison.
    await tester.tap(find.text('Bake log'));
    await settle();
    expect(
      find.textContaining('Perfect'),
      findsOneWidget,
      reason: 'notes shown',
    );
    await _shot(tester, '7-bakes');
    // Compare button: checkboxes, tick two, compare.
    expect(find.byType(Checkbox), findsNothing);
    await tester.tap(find.widgetWithText(TextButton, 'Compare'));
    await settle();
    expect(find.text('Tick two bakes to compare.'), findsOneWidget);
    expect(find.byType(Checkbox), findsNWidgets(2));
    expect(find.text('Compare these 2'), findsNothing);
    await tester.tap(find.textContaining('Perfect'));
    await settle();
    await tester.tap(find.textContaining('Slightly dry'));
    await settle();
    await _shot(tester, '7b-bakes-compare');
    await tester.tap(find.text('Compare these 2'));
    await settle();
    expect(find.text('★ 7/10'), findsOneWidget);
    await _shot(tester, '8-compare');
    router.pop();
    await settle();
    // Cancel leaves compare mode; long-press still starts it.
    await tester.tap(find.text('Cancel'));
    await settle();
    expect(find.byType(Checkbox), findsNothing);
    await tester.longPress(find.textContaining('Perfect'));
    await settle();
    expect(find.byType(Checkbox), findsNWidgets(2));
    await tester.tap(find.textContaining('Slightly dry'));
    await settle();
    expect(find.text('Compare these 2'), findsOneWidget);
  });
}
