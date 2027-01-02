import 'dart:io';
import 'dart:ui' as ui;

import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/domain/meal_plan.dart';
import 'package:crumb_trail/main.dart';
import 'package:crumb_trail/state/meal_alerts.dart';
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

/// Sunday 3 Jan 2027, the day the app believes it is.
final s = dayOf(DateTime(2027, 1, 3));

/// Records the notifications handed to the phone.
class _FakeMealAlerts implements MealAlerts {
  List<MealAlert> upcoming = [];
  var asked = 0;
  var isAllowed = false;
  var openedSettings = 0;
  void Function()? onTap;

  @override
  Future<void> start(void Function() onTap) async => this.onTap = onTap;
  @override
  Future<bool> allowed() async => isAllowed;
  @override
  Future<bool> requestPermission() async {
    asked++;
    return isAllowed;
  }

  @override
  Future<void> openSettings() async => openedSettings++;
  @override
  Future<void> replaceAll(List<MealAlert> alerts) async => upcoming = alerts;
}

late DateTime _now;

/// Noon on [day].
void _setToday(int day) {
  final d = dateOf(day);
  _now = DateTime(d.year, d.month, d.day, 12);
}

/// The running app with its database and one recipe, "Biscoff oats".
class _App {
  _App(this.tester, this.db, this.oats, this.alerts);
  final _FakeMealAlerts alerts;
  final WidgetTester tester;
  final AppDatabase db;
  final int oats;

  static Future<_App> start(
    WidgetTester tester, {
    int? today,
    Future<void> Function(AppDatabase db, int oats)? seed,
    bool open = true,
  }) async {
    final alerts = _FakeMealAlerts();
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (_shotDir != null) await tester.runAsync(_loadFonts);
    _setToday(today ?? s);
    final docs = await tester.runAsync(
      () => Directory.systemTemp.createTemp('crumb_plan'),
    );
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(
      () => tester.runAsync(() async {
        await db.close();
        await docs!.delete(recursive: true);
      }),
    );
    final oats = await tester.runAsync(() async {
      await SettingsStore(
        docs!,
      ).save(AppSettings(lastExportAt: DateTime.now()));
      final id = await db.recipeDao.createMaster(name: 'Biscoff oats');
      await seed?.call(db, id);
      return id;
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appPathsProvider.overrideWithValue(
            AppPaths(docsDir: docs!, dbPath: p.join(docs.path, 'x.sqlite')),
          ),
          databaseOpenerProvider.overrideWithValue(() => db),
          clockProvider.overrideWithValue(() => _now),
          mealAlertsProvider.overrideWithValue(alerts),
        ],
        child: RepaintBoundary(
          key: _shotKey,
          child: CrumbTrailApp(router: buildRouter()),
        ),
      ),
    );
    final app = _App(tester, db, oats!, alerts);
    await app.settle();
    if (open) await app.tap(find.byTooltip('Meal plan'));
    return app;
  }

  Future<void> settle() async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tap(Finder f) async {
    await tester.tap(f);
    await settle();
  }

  /// Scrolls the meal form down to [f].
  Future<void> scrollTo(Finder f) async {
    await tester.scrollUntilVisible(
      f,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await settle();
  }

  Future<T> run<T>(Future<T> Function() f) async =>
      (await tester.runAsync(f)) as T;
}

MealPlan prepPlan(int recipe, {String name = 'Prep'}) => MealPlan(
  name: name,
  weeks: 1,
  items: [
    PlanItem(
      recipeId: recipe,
      meal: Meal.breakfast,
      days: const [1, 3, 5],
      makeDay: 0,
      servings: 3,
    ),
  ],
);

Future<void> applyPrep(AppDatabase db, int oats) async {
  final id = await db.planDao.savePlan(prepPlan(oats));
  await db.planDao.apply(id, startDay: s, repeats: false, today: s);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('build a plan with Sunday prep, then apply it', (tester) async {
    final app = await _App.start(tester);
    expect(find.text('No plan running.'), findsOneWidget);
    await app.tap(find.text('Go to plans'));
    expect(find.textContaining('No meal plans yet.'), findsOneWidget);
    await app.tap(find.text('New plan'));
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Prep week');
    await app.tap(find.text('Add meal'));
    // Nothing can be added until a recipe and a day are picked.
    await app.tap(find.text('Add'));
    expect(find.text('Pick a recipe'), findsWidgets);
    await app.tap(find.byKey(const Key('pick-recipe')));
    await tester.enterText(find.byType(TextField).last, 'bisc');
    await app.settle();
    await app.tap(find.text('Biscoff oats'));
    await app.tap(find.text('Breakfast'));
    for (final d in [1, 3, 5]) {
      await app.tap(find.byKey(Key('eat-$d')));
    }
    await app.tap(find.text('Make ahead'));
    await app.tap(find.byKey(const Key('make-0')));
    expect(find.text('3'), findsOneWidget);
    await _shot(tester, 'plan-1-meal');
    await app.tap(find.text('Add'));
    expect(find.text('Biscoff oats ×3'), findsOneWidget);
    expect(find.text('Breakfast: Biscoff oats'), findsNWidgets(3));
    await _shot(tester, 'plan-2-editor');
    await app.tap(find.text('Save'));
    expect(find.text('1 week · 3 meals'), findsOneWidget);
    await app.tap(find.text('Apply'));
    await _shot(tester, 'plan-3-apply');
    await app.tap(find.text('Apply plan'));

    final m = (await app.run(app.db.planDao.schedule)).single;
    expect((m.row.day, m.row.servings), (s, 3));
    expect([for (final e in m.eats) e.day], [s + 1, s + 3, s + 5]);
    // It lands on the schedule.
    expect(find.text('for Mon, Wed, Fri'), findsOneWidget);
    await app.tap(find.text('Plans'));
    expect(find.text('Running'), findsOneWidget);
    await _shot(tester, 'plan-4-plans');
  });

  testWidgets('a meal made too late is refused in the sheet', (tester) async {
    final app = await _App.start(tester);
    await app.tap(find.text('Go to plans'));
    await app.tap(find.text('New plan'));
    await app.tap(find.text('Add meal'));
    await app.tap(find.byKey(const Key('pick-recipe')));
    await app.tap(find.text('Biscoff oats'));
    await app.tap(find.byKey(const Key('eat-1')));
    await app.tap(find.text('Make ahead'));
    await app.tap(find.byKey(const Key('make-3')));
    expect(find.text(makeTooLate), findsOneWidget);
    await app.tap(find.text('Add'));
    expect(find.text(makeTooLate), findsOneWidget);
  });

  testWidgets('editing the running plan asks about the days ahead', (
    tester,
  ) async {
    final app = await _App.start(tester, seed: applyPrep);
    Future<void> setServings(String button) async {
      await app.tap(find.text('Plans'));
      await app.tap(find.byTooltip('Plan options'));
      await app.tap(find.text('Edit'));
      await app.tap(find.textContaining('Biscoff oats ×'));
      await app.tap(find.byTooltip('More servings'));
      await app.tap(find.text('Done'));
      await app.tap(find.text('Save'));
      expect(find.text('Also update the days ahead?'), findsOneWidget);
      await app.tap(find.text(button));
    }

    Future<int> scheduled() async =>
        (await app.run(app.db.planDao.schedule)).single.row.servings;

    await setServings('Only the plan');
    expect(await scheduled(), 3);
    await setServings('Update');
    expect(await scheduled(), 5);
  });

  testWidgets('switching plans names the one replaced', (tester) async {
    final app = await _App.start(
      tester,
      seed: (db, oats) async {
        await applyPrep(db, oats);
        await db.planDao.savePlan(prepPlan(oats, name: 'Bulk'));
        final m = (await db.planDao.schedule()).single;
        await db.planDao.setDone(m.row.id, true);
      },
    );
    await app.tap(find.text('Plans'));
    await app.tap(find.text('Apply').first);
    await app.tap(find.text('Apply plan'));
    expect(find.text('Replace Prep?'), findsOneWidget);
    expect(
      find.textContaining('Meals you have already made food for'),
      findsOneWidget,
    );
    await app.tap(find.text('Cancel'));
    expect(
      [for (final r in await app.run(() => app.db.planDao.runs(s))) r.name],
      ['Prep'],
    );
    await app.tap(find.text('Apply').first);
    await app.tap(find.text('Apply plan'));
    await app.tap(find.text('Replace'));
    expect(
      [for (final r in await app.run(() => app.db.planDao.runs(s))) r.name],
      ['Bulk'],
    );
  });

  testWidgets('fewer weeks asks before dropping meals', (tester) async {
    final app = await _App.start(
      tester,
      seed: (db, oats) => db.planDao.savePlan(
        MealPlan(
          name: 'Two',
          weeks: 2,
          items: [
            PlanItem(
              recipeId: oats,
              meal: Meal.lunch,
              days: const [1, 8],
              servings: 1,
            ),
          ],
        ),
      ),
    );
    await app.tap(find.text('Plans'));
    await app.tap(find.byTooltip('Plan options'));
    await app.tap(find.text('Edit'));
    await app.tap(find.byKey(const Key('weeks-1')));
    expect(find.text('Remove the meals after week 1?'), findsOneWidget);
    await app.tap(find.text('Remove'));
    await app.tap(find.text('Save'));
    expect(find.text('1 week · 1 meal'), findsOneWidget);
  });

  testWidgets('the schedule shows what to make and eat', (tester) async {
    final app = await _App.start(tester, seed: applyPrep);
    expect(find.text('Prep'), findsOneWidget);
    expect(find.text('until 9 Jan'), findsOneWidget);
    expect(find.text('×3'), findsOneWidget);
    expect(find.text('for Mon, Wed, Fri'), findsOneWidget);
    expect(find.text('Breakfast · make Sun'), findsNWidgets(3));
    await _shot(tester, 'plan-5-schedule');

    // Skip Wednesday.
    await app.tap(find.byTooltip('Meal options').at(1));
    await app.tap(find.text('Skip'));
    expect(find.text('×2'), findsOneWidget);
    expect(find.text('for Mon, Fri'), findsOneWidget);

    // Refused: servings below one.
    await app.tap(find.byTooltip('Make options'));
    await app.tap(find.text('Change servings'));
    await tester.enterText(find.byType(TextField).last, '0');
    await app.tap(find.text('OK'));
    expect(find.text('Servings must be at least 1'), findsOneWidget);

    await app.tap(find.byType(Checkbox));
    expect(find.text('Breakfast · made Sun'), findsNWidgets(2));

    await app.tap(find.text('Biscoff oats').first);
    expect(find.text('Start cooking'), findsOneWidget);
    await tester.pageBack();
    await app.settle();

    await app.tap(find.text('Stop'));
    await app.tap(find.text('Stop plan'));
    expect(find.text('No plan running.'), findsOneWidget);
  });

  testWidgets('a make can be moved with the calendar', (tester) async {
    final app = await _App.start(tester, seed: applyPrep);
    await app.tap(find.byTooltip('Make options'));
    await app.tap(find.text('Move'));
    await app.tap(find.text('4'));
    await app.tap(find.text('OK'));
    final m = (await app.run(app.db.planDao.schedule)).single;
    expect(m.row.day, s + 1);
  });

  testWidgets('a make with no meals left cannot be moved', (tester) async {
    final app = await _App.start(
      tester,
      seed: (db, oats) async {
        await applyPrep(db, oats);
        final m = (await db.planDao.schedule()).single;
        await db.planDao.setDone(m.row.id, true);
        for (final e in m.eats) {
          await db.planDao.skipEat(e.id);
        }
      },
    );
    expect(find.text('no meals left'), findsOneWidget);
    await app.tap(find.byTooltip('Make options'));
    expect(find.text('Change servings'), findsOneWidget);
    expect(find.text('Move'), findsNothing);
  });

  testWidgets('earlier days are above today', (tester) async {
    final app = await _App.start(tester, today: s + 4, seed: applyPrep);
    expect(find.text('Thu 7 Jan · Today'), findsOneWidget);
    expect(find.text('Nothing planned'), findsWidgets);
    expect(find.text('for Mon, Wed, Fri'), findsNothing);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
    await app.settle();
    expect(find.text('for Mon, Wed, Fri'), findsOneWidget);
  });

  testWidgets('a repeating plan opened months later is filled in', (
    tester,
  ) async {
    await _App.start(
      tester,
      today: s + 140,
      seed: (db, oats) async {
        final id = await db.planDao.savePlan(prepPlan(oats));
        await db.planDao.apply(id, startDay: s, repeats: true, today: s);
      },
    );
    expect(find.text('repeats'), findsOneWidget);
    expect(find.text('for Mon, Wed, Fri'), findsWidgets);
  });

  testWidgets('the schedule moves on to the new day when left open', (
    tester,
  ) async {
    final app = await _App.start(tester, seed: applyPrep);
    expect(find.text('Sun 3 Jan · Today'), findsOneWidget);
    // Resumed the next morning.
    _setToday(s + 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await app.settle();
    expect(find.text('Mon 4 Jan · Today'), findsOneWidget);
    // Still on screen over midnight.
    _setToday(s + 2);
    await tester.pump(const Duration(minutes: 1));
    await app.settle();
    expect(find.text('Tue 5 Jan · Today'), findsOneWidget);
    // Opened again after the plan has ended.
    await tester.pageBack();
    await app.settle();
    _setToday(s + 7);
    await app.tap(find.byTooltip('Meal plan'));
    expect(find.text('No plan running.'), findsOneWidget);
  });

  testWidgets('add a one-off dinner with no plan running', (tester) async {
    final app = await _App.start(tester);
    await app.tap(find.text('Add meal'));
    await app.tap(find.byKey(const Key('pick-recipe')));
    await app.tap(find.text('Biscoff oats'));
    await app.tap(find.text('Add'));
    expect(find.text('Pick at least one day to eat it'), findsOneWidget);
    await app.tap(find.byKey(Key('eat-${s + 2}')));
    await _shot(tester, 'plan-11-one-off');
    await app.tap(find.text('Add'));
    expect(find.text('Dinner'), findsOneWidget);
    // Marked on both the make and the meal.
    expect(find.text('One-off'), findsNWidgets(2));
    expect(find.text('for dinner'), findsOneWidget);
    // Nothing is listed past the last thing planned.
    expect(find.text('Wed 6 Jan'), findsNothing);
    expect(app.alerts.asked, 1);
    expect(
      [for (final a in app.alerts.upcoming) a.title],
      ['Tuesday: make Biscoff oats'],
    );
    await app.tap(find.byTooltip('Meal options'));
    await app.tap(find.text('Move'));
    await app.tap(find.text('20'));
    await app.tap(find.text('OK'));
    expect(find.text('Wed 20 Jan'), findsOneWidget);
    await app.tap(find.byTooltip('Meal options'));
    await app.tap(find.text('Skip'));
    expect(find.text('One-off'), findsNothing);
  });

  testWidgets('only meals added by hand are marked one-off', (tester) async {
    await _App.start(
      tester,
      seed: (db, oats) async {
        await applyPrep(db, oats);
        final chilli = await db.recipeDao.createMaster(name: 'Chilli');
        await db.planDao.addMeal(
          PlanItem(
            recipeId: chilli,
            meal: Meal.dinner,
            days: [s + 1],
            servings: 1,
          ),
          today: s,
        );
      },
    );
    // Four planned lines (one make, three meals) and two for the one-off.
    expect(find.text('Biscoff oats'), findsNWidgets(4));
    expect(find.text('Chilli'), findsNWidgets(2));
    expect(find.text('One-off'), findsNWidgets(2));
    await _shot(tester, 'plan-12-mixed');
  });

  testWidgets('a one-off made ahead, on a date further away', (tester) async {
    final app = await _App.start(tester, seed: applyPrep);
    await app.tap(find.text('Add meal'));
    await app.tap(find.byKey(const Key('pick-recipe')));
    await app.tap(find.text('Biscoff oats'));
    await app.tap(find.byKey(const Key('eat-other')));
    await app.tap(find.text('25'));
    await app.tap(find.text('OK'));
    expect(find.text('Mon 25 Jan'), findsOneWidget);
    await app.scrollTo(find.text('Make ahead'));
    await app.tap(find.text('Make ahead'));
    await app.scrollTo(find.byKey(Key('make-${s + 7}')));
    await app.tap(find.byKey(Key('make-${s + 7}')));
    await _shot(tester, 'plan-13-one-off-ahead');
    await app.scrollTo(find.byTooltip('More servings'));
    await app.tap(find.byTooltip('More servings'));
    await app.tap(find.text('Add'));
    final m = (await app.run(
      app.db.planDao.schedule,
    )).singleWhere((m) => m.row.runId == null);
    expect((m.row.day, m.row.servings), (s + 7, 2));
    expect(m.eats.single.day, s + 22);
    final plan = (await app.run(app.db.planDao.plans)).single.plan;
    expect(plan.items, hasLength(1));
  });

  testWidgets('an old one-off can still be opened and moved', (tester) async {
    final app = await _App.start(
      tester,
      today: s + 2,
      seed: (db, oats) => db.planDao.addMeal(
        PlanItem(
          recipeId: oats,
          meal: Meal.lunch,
          days: [s, s + 3],
          makeDay: s,
          servings: 2,
        ),
        today: s,
      ),
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
    await app.settle();
    await app.tap(find.byTooltip('Meal options').first);
    await app.tap(find.text('Move'));
    expect(find.text('OK'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('daily notification', () {
    List<String> titles(_App app) => [
      for (final a in app.alerts.upcoming) a.title,
    ];

    testWidgets('follows the schedule and asks when a plan is applied', (
      tester,
    ) async {
      final app = await _App.start(
        tester,
        seed: (db, oats) => db.planDao.savePlan(prepPlan(oats)),
      );
      expect(titles(app), isEmpty);
      expect(app.alerts.asked, 0);
      await app.tap(find.text('Plans'));
      await app.tap(find.text('Apply'));
      await app.tap(find.text('Next week'));
      await app.tap(find.text('Apply plan'));
      expect(app.alerts.asked, 1);
      expect(titles(app), [
        'Sunday: make Biscoff oats',
        'Monday: nothing to make',
        'Wednesday: nothing to make',
        'Friday: nothing to make',
      ]);
      expect(app.alerts.upcoming.first.at, DateTime(2027, 1, 10, 8));
      await app.tap(find.text('Stop'));
      await app.tap(find.text('Stop plan'));
      expect(titles(app), isEmpty);
    });

    testWidgets('a repeating plan is topped up by just opening the app', (
      tester,
    ) async {
      final app = await _App.start(
        tester,
        today: s + 140,
        open: false,
        seed: (db, oats) async {
          final id = await db.planDao.savePlan(prepPlan(oats));
          await db.planDao.apply(id, startDay: s, repeats: true, today: s);
        },
      );
      expect(titles(app), hasLength(greaterThanOrEqualTo(12)));
    });

    testWidgets('tapping it opens the schedule, once', (tester) async {
      final app = await _App.start(tester, open: false, seed: applyPrep);
      app.alerts.onTap!();
      await app.settle();
      expect(find.text('Sun 3 Jan · Today'), findsOneWidget);
      await app.tap(find.text('Plans'));
      app.alerts.onTap!();
      await app.settle();
      expect(find.text('Sun 3 Jan · Today'), findsOneWidget);
      await tester.pageBack();
      await app.settle();
      expect(find.byTooltip('Meal ideas'), findsOneWidget);
    });

    testWidgets('settings turn it off, change the time and say if blocked', (
      tester,
    ) async {
      final app = await _App.start(tester, open: false, seed: applyPrep);
      await app.tap(find.byTooltip('Settings'));
      expect(find.text('Daily meal plan'), findsOneWidget);
      expect(find.text('8:00 AM'), findsOneWidget);
      await _shot(tester, 'plan-10-settings');
      await app.tap(find.text('Notifications are not allowed'));
      expect((app.alerts.asked, app.alerts.openedSettings), (1, 1));

      await app.tap(find.text('8:00 AM'));
      await app.tap(find.text('PM'));
      await app.tap(find.text('OK'));
      expect(find.text('8:00 PM'), findsOneWidget);
      expect(app.alerts.upcoming.first.at.hour, 20);

      await app.tap(find.text('Daily meal plan'));
      expect(titles(app), isEmpty);
      expect(find.text('8:00 PM'), findsNothing);
      app.alerts.isAllowed = true;
      await app.tap(find.text('Daily meal plan'));
      expect(app.alerts.asked, 2);
      expect(titles(app), hasLength(4));
      expect(find.text('Notifications are not allowed'), findsNothing);
    });
  });

  testWidgets('long names fit with large text, in the dark', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    const long =
        'Slow roasted aubergine and chickpea traybake with herby yoghurt';
    final app = await _App.start(
      tester,
      seed: (db, oats) async {
        final id = await db.recipeDao.createMaster(name: long);
        final plan = await db.planDao.savePlan(prepPlan(id, name: long));
        await db.planDao.apply(plan, startDay: s, repeats: true, today: s);
      },
    );
    await _shot(tester, 'plan-6-schedule-dark-large');
    expect(find.text(long), findsWidgets);
    await app.tap(find.text('Plans'));
    await _shot(tester, 'plan-7-plans-dark-large');
    await app.tap(find.byTooltip('Plan options'));
    await app.tap(find.text('Edit'));
    await _shot(tester, 'plan-8-editor-dark-large');
    await app.tap(find.text('$long ×3'));
    await _shot(tester, 'plan-9-meal-dark-large');
    expect(tester.takeException(), isNull);
  });
}
