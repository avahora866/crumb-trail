import 'dart:io';

import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/domain/models.dart';
import 'package:crumb_trail/state/providers.dart';
import 'package:crumb_trail/state/timer_alerts.dart';
import 'package:crumb_trail/ui/cook_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

class _SilentAlerts implements TimerAlerts {
  @override
  Future<void> requestPermission() async {}
  @override
  Future<void> schedule(int id, DateTime at, String t, String b) async {}
  @override
  Future<void> cancel(int id) async {}
  @override
  Future<bool> startClockTimer(Duration length, String label) async => false;
}

void main() {
  late Future<void> Function() settle;

  /// Opens cooking mode on a one-step recipe with [text] as its method.
  Future<void> cook(WidgetTester tester, String text) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final docs = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('crumb_timers'),
    ))!;
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(
      () => tester.runAsync(() async {
        await db.close();
        await docs.delete(recursive: true);
      }),
    );
    final id = (await tester.runAsync(
      () => db.recipeDao.createMaster(
        name: 'Roast',
        lines: const [],
        steps: [
          VersionStep(stepKey: 'a', op: StepOp.base, text: text, position: 0),
        ],
      ),
    ))!;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appPathsProvider.overrideWithValue(
            AppPaths(docsDir: docs, dbPath: p.join(docs.path, 'x.sqlite')),
          ),
          databaseOpenerProvider.overrideWithValue(() => db),
          timerAlertsProvider.overrideWithValue(_SilentAlerts()),
        ],
        child: MaterialApp(home: CookScreen(recipeId: id)),
      ),
    );
    settle = () async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }
    };
    await settle();
    await tester.tap(find.text('Start'));
    await settle();
  }

  Future<void> start(WidgetTester tester, String length) async {
    final button = find.text('Start $length timer');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await settle();
  }

  testWidgets('many timers: the next one up shows, the rest expand', (
    tester,
  ) async {
    await cook(
      tester,
      'Roast 50 minutes, simmer 40 minutes, rest 30 minutes, chill 20 minutes '
      'and toast 10 minutes.',
    );
    for (final m in [50, 40, 30]) {
      await start(tester, '$m min');
    }
    final height = tester.getSize(find.byKey(const Key('timerBar'))).height;
    for (final m in [10, 20]) {
      await start(tester, '$m min');
    }

    // Only the soonest shows, and the bar has not grown.
    expect(find.text('Step 1 · 10 min'), findsOneWidget);
    expect(find.byTooltip('Cancel'), findsOneWidget);
    expect(tester.getSize(find.byKey(const Key('timerBar'))).height, height);
    await tester.tap(find.text('+4 more').hitTestable());
    await settle();

    // All of them, soonest first, each on screen.
    final tops = [
      for (final m in [10, 20, 30, 40, 50])
        tester.getTopLeft(find.text('Step 1 · $m min').hitTestable()).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.byTooltip('Cancel'), findsNWidgets(5));

    await tester.tap(find.text('Show less'));
    await settle();
    expect(find.byTooltip('Cancel'), findsOneWidget);

    // Cancelling the shown timer brings up the next.
    await tester.tap(find.byTooltip('Cancel'));
    await settle();
    expect(find.text('Step 1 · 20 min'), findsOneWidget);
    expect(find.text('+3 more'), findsOneWidget);
  });

  testWidgets('a finished timer comes to the front', (tester) async {
    await cook(tester, 'Roast 50 minutes, then sear 1 second.');
    await start(tester, '50 min');
    expect(find.textContaining('more'), findsNothing);
    await start(tester, '1 s');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1100)),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('+1 more'), findsOneWidget);
    await tester.tap(find.byTooltip('Dismiss'));
    await settle();
    expect(find.text('Step 1 · 50 min'), findsOneWidget);
    expect(find.textContaining('more'), findsNothing);
  });

  testWidgets('a long expanded list scrolls and leaves room for the step', (
    tester,
  ) async {
    await cook(tester, 'Roast 50 minutes.');
    for (var i = 0; i < 12; i++) {
      await start(tester, '50 min');
    }
    await tester.tap(find.text('+11 more'));
    await settle();
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byKey(const Key('timerBar'))).height,
      lessThanOrEqualTo(740 / 2),
    );
    expect(find.text('Show less').hitTestable(), findsOneWidget);
  });
}
