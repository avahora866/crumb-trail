import 'package:crumb_trail/data/daos/plan_dao.dart';
import 'package:crumb_trail/data/database.dart';
import 'package:crumb_trail/domain/meal_plan.dart';
import 'package:crumb_trail/state/meal_alerts.dart';
import 'package:flutter_test/flutter_test.dart';

/// Sunday 3 Jan 2027.
final s = dayOf(DateTime(2027, 1, 3));
var _id = 0;

ScheduledMake make(
  String name,
  int day,
  List<int> eats, {
  Meal meal = Meal.breakfast,
  int servings = 1,
  bool done = false,
}) {
  final id = ++_id;
  return ScheduledMake(
    ScheduleMakeRow(
      id: id,
      runId: 1,
      recipeId: id,
      meal: meal.name,
      day: s + day,
      servings: servings,
      done: done,
    ),
    name,
    [for (final e in eats) ScheduleEatRow(id: ++_id, makeId: id, day: s + e)],
  );
}

void main() {
  test('a day lists what to make, then what to eat', () {
    final schedule = [
      make('Oats', 0, [1, 3, 5], servings: 3),
      make('Chilli', 0, [0], meal: Meal.dinner),
    ];
    final d = mealDigest(s, schedule)!;
    expect(d.title, 'Sunday: make Oats and Chilli');
    expect(
      d.body,
      'Make: Oats ×3 (for Mon, Wed, Fri)\n'
      'Make: Chilli ×1 (for dinner)\n'
      'Dinner: Chilli',
    );
  });

  test('a day with only food made earlier says so', () {
    final made = mealDigest(s + 1, [
      make('Oats', 0, [1, 3], done: true),
    ])!;
    expect(made.title, 'Monday: nothing to make');
    expect(made.body, 'Breakfast: Oats (made Sun)');
    final unticked = mealDigest(s + 1, [
      make('Oats', 0, [1, 3]),
    ])!;
    expect(unticked.body, 'Breakfast: Oats (from Sun, not ticked off)');
  });

  test('meals are in order of the day', () {
    final d = mealDigest(s + 1, [
      make('Chilli', 0, [1], meal: Meal.dinner, done: true),
      make('Oats', 0, [1], done: true),
    ])!;
    expect(d.body.split('\n').first, startsWith('Breakfast'));
  });

  test('three or more makes are counted in the title', () {
    final d = mealDigest(s, [
      for (final n in ['A', 'B', 'C']) make(n, 0, [1]),
    ])!;
    expect(d.title, 'Sunday: 3 things to make');
  });

  test('no notification for an empty day or one only already made', () {
    expect(mealDigest(s, const []), isNull);
    expect(
      mealDigest(s, [
        make('Oats', 0, [1], done: true),
      ]),
      isNull,
    );
  });

  group('upcoming', () {
    final schedule = [
      make('Oats', 0, [1, 3], servings: 2),
    ];
    List<DateTime> times(DateTime now, {int minutes = 480}) => [
      for (final a in mealAlerts(schedule, now: now, minutes: minutes)) a.at,
    ];

    test('one per planned day at the chosen time', () {
      expect(times(DateTime(2027, 1, 3, 7)), [
        DateTime(2027, 1, 3, 8),
        DateTime(2027, 1, 4, 8),
        DateTime(2027, 1, 6, 8),
      ]);
      expect(
        times(DateTime(2027, 1, 3, 7), minutes: 21 * 60 + 5).first,
        DateTime(2027, 1, 3, 21, 5),
      );
    });

    test('none for times already gone', () {
      expect(times(DateTime(2027, 1, 3, 8)), hasLength(2));
      expect(times(DateTime(2027, 1, 7)), isEmpty);
    });

    test('each day has its own id, clear of cooking timers', () {
      final ids = {
        for (final a in mealAlerts(schedule, now: DateTime(2027), minutes: 480))
          a.id,
      };
      expect(ids, hasLength(3));
      expect(ids.every((i) => i > 1000000), isTrue);
    });
  });
}
