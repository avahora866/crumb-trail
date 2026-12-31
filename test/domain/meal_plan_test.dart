import 'package:crumb_trail/domain/meal_plan.dart';
import 'package:flutter_test/flutter_test.dart';

/// Sunday 3 Jan 2027.
final s = dayOf(DateTime(2027, 1, 3));

const oats = PlanItem(
  recipeId: 1,
  meal: Meal.breakfast,
  days: [1, 3, 5],
  makeDay: 0,
  servings: 3,
);

MealPlan plan(List<PlanItem> items, {int weeks = 1}) =>
    MealPlan(name: 'P', weeks: weeks, items: items);

void main() {
  group('days', () {
    test('weeks start on Sunday', () {
      expect(dateOf(s).weekday, DateTime.sunday);
      expect(weekStart(s), s);
      expect(weekStart(dayOf(DateTime(2027, 1, 9))), s);
      expect(weekStart(s + 7), s + 7);
      expect(weekStart(s - 1), s - 7);
    });

    test('every date of two years is one day after the last', () {
      var last = dayOf(DateTime(2025, 12, 31, 23, 59));
      for (
        var d = DateTime(2026);
        d.year < 2028;
        d = DateTime(d.year, d.month, d.day + 1)
      ) {
        final day = dayOf(d);
        expect(day, last + 1, reason: '$d');
        final back = dateOf(day);
        expect((back.year, back.month, back.day), (d.year, d.month, d.day));
        last = day;
      }
    });
  });

  group('layOut', () {
    List<LaidMake> lay(
      MealPlan p, {
      int? start,
      bool repeats = false,
      int? from,
      int? last,
      int? earliestMake,
    }) => layOut(
      p,
      start: start ?? s,
      repeats: repeats,
      from: from ?? start ?? s,
      last: last ?? (start ?? s) + p.length - 1,
      earliestMake: earliestMake,
    );

    test('one make feeds several days', () {
      final m = lay(plan([oats])).single;
      expect(
        (m.recipeId, m.meal, m.day, m.servings),
        (1, Meal.breakfast, s, 3),
      );
      expect(m.eatDays, [s + 1, s + 3, s + 5]);
    });

    test('fresh each day gives a make per day', () {
      final makes = lay(
        plan([
          const PlanItem(
            recipeId: 2,
            meal: Meal.dinner,
            days: [1, 2],
            servings: 1,
          ),
        ]),
      );
      expect([for (final m in makes) m.day], [s + 1, s + 2]);
      expect(
        [for (final m in makes) m.eatDays],
        [
          [s + 1],
          [s + 2],
        ],
      );
    });

    test('every week fills each week with its own make', () {
      final makes = lay(plan([oats.copyWith(everyWeek: true)], weeks: 4));
      expect([for (final m in makes) m.day], [s, s + 7, s + 14, s + 21]);
      expect(makes.last.eatDays, [s + 22, s + 24, s + 26]);
      expect(lay(plan([oats], weeks: 4)), hasLength(1));
    });

    test('a repeating plan carries on over New Year', () {
      final start = dayOf(DateTime(2026, 12, 27));
      final makes = lay(
        plan([oats]),
        start: start,
        repeats: true,
        last: start + 13,
      );
      expect([for (final m in makes) m.day], [start, s]);
      expect(dateOf(makes.last.eatDays.first), DateTime.utc(2027, 1, 4));
    });

    test('a repeating plan can be laid from far ahead', () {
      final makes = lay(
        plan([oats]),
        repeats: true,
        from: s + 700,
        last: s + 706,
      );
      expect(makes.single.day, s + 700);
    });

    test('starting part-way drops past meals and moves the make up', () {
      final m = lay(plan([oats]), from: s + 3).single;
      expect((m.day, m.servings), (s + 3, 2));
      expect(m.eatDays, [s + 3, s + 5]);
      expect(lay(plan([oats]), from: s + 6), isEmpty);
    });

    test('earliestMake can be before the first meal kept', () {
      expect(lay(plan([oats]), from: s + 1, earliestMake: s).single.day, s);
    });

    test('meals after the last day are dropped', () {
      final m = lay(plan([oats]), last: s + 3).single;
      expect(m.servings, 2);
      expect(m.eatDays, [s + 1, s + 3]);
      final one = lay(plan([oats.copyWith(servings: 1)]), last: s + 1).single;
      expect(one.servings, 1);
    });

    test('makes are sorted by day, then meal', () {
      final makes = lay(
        plan([
          const PlanItem(
            recipeId: 2,
            meal: Meal.dinner,
            days: [0],
            servings: 1,
          ),
          oats,
          const PlanItem(recipeId: 3, meal: Meal.lunch, days: [0], servings: 1),
        ]),
      );
      expect([for (final m in makes) m.recipeId], [1, 3, 2]);
    });
  });

  test('planItemProblem explains what is wrong', () {
    expect(planItemProblem(oats, 1), isNull);
    expect(
      planItemProblem(oats.copyWith(days: []), 1),
      'Pick at least one day to eat it',
    );
    const late = PlanItem(
      recipeId: 1,
      meal: Meal.lunch,
      days: [1],
      makeDay: 2,
      servings: 1,
    );
    expect(
      planItemProblem(late, 1),
      'Make it on or before the first day you eat it',
    );
    expect(
      planItemProblem(oats.copyWith(servings: 0), 1),
      'Servings must be at least 1',
    );
    expect(planItemProblem(oats.copyWith(days: [8]), 1), isNotNull);
    expect(planItemProblem(oats.copyWith(days: [8]), 2), isNull);
    expect(
      planItemProblem(oats.copyWith(days: [8], everyWeek: true), 2),
      isNotNull,
    );
  });

  test('trimToWeeks drops days and meals past the end', () {
    final p = plan([
      oats.copyWith(days: [1, 8]),
      oats.copyWith(days: [8]),
      oats.copyWith(everyWeek: true),
    ], weeks: 2);
    final t = trimToWeeks(p, 1);
    expect(t.weeks, 1);
    expect(
      [for (final i in t.items) i.days],
      [
        [1],
        [1, 3, 5],
      ],
    );
  });

  test('trimToWeeks takes a serving off a batch for each day lost', () {
    List<int> servings(PlanItem i) => [
      for (final t in trimToWeeks(plan([i], weeks: 2), 1).items) t.servings,
    ];
    expect(servings(oats.copyWith(days: [1, 3, 8, 10], servings: 4)), [2]);
    expect(servings(oats.copyWith(days: [1, 8, 10], servings: 2)), [1]);
    const fresh = PlanItem(
      recipeId: 2,
      meal: Meal.dinner,
      days: [1, 8],
      servings: 4,
    );
    expect(servings(fresh), [4]);
  });
}
