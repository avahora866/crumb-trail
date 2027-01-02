import 'dart:math';

import 'package:intl/intl.dart';

const _msPerDay = Duration.millisecondsPerDay;

/// The calendar day of [local] as whole days since 1970-01-01. Built from the
/// date alone, so clock changes never skip or repeat a day.
int dayOf(DateTime local) =>
    DateTime.utc(local.year, local.month, local.day).millisecondsSinceEpoch ~/
    _msPerDay;

/// Midnight UTC of [day]; only for formatting and date pickers.
DateTime dateOf(int day) =>
    DateTime.fromMillisecondsSinceEpoch(day * _msPerDay, isUtc: true);

/// The Sunday on or before [day] (1970-01-04 was a Sunday).
int weekStart(int day) => day - (day + 4) % 7;

/// "12 Jan".
String shortDate(int day) => DateFormat('d MMM').format(dateOf(day));

/// "Mon".
String shortWeekday(int day) => DateFormat('EEE').format(dateOf(day));

/// "Monday".
String longWeekday(int day) => DateFormat('EEEE').format(dateOf(day));

/// "Mon" when [day] is within a week of [near], otherwise "12 Jan".
String nearDate(int day, int near) =>
    (day - near).abs() <= 6 ? shortWeekday(day) : shortDate(day);

/// Stored by [name].
enum Meal {
  breakfast('Breakfast'),
  lunch('Lunch'),
  dinner('Dinner'),
  snack('Snack');

  const Meal(this.label);
  final String label;
}

/// One recipe in a saved plan: when it is eaten and when it is made.
class PlanItem {
  final int recipeId;
  final Meal meal;

  /// Plan days it is eaten on, 0 = first Sunday, sorted. With [everyWeek],
  /// days of the week (0–6).
  final List<int> days;

  /// The day it is made for all of [days]; null = fresh each day.
  final int? makeDay;
  final bool everyWeek;

  /// Servings of each make.
  final int servings;

  const PlanItem({
    required this.recipeId,
    required this.meal,
    required this.days,
    this.makeDay,
    this.everyWeek = false,
    required this.servings,
  });

  PlanItem copyWith({List<int>? days, bool? everyWeek, int? servings}) =>
      PlanItem(
        recipeId: recipeId,
        meal: meal,
        days: days ?? this.days,
        makeDay: makeDay,
        everyWeek: everyWeek ?? this.everyWeek,
        servings: servings ?? this.servings,
      );
}

class MealPlan {
  final String name;
  final int weeks;
  final List<PlanItem> items;

  const MealPlan({
    required this.name,
    required this.weeks,
    required this.items,
  });

  /// Days in one run through the plan.
  int get length => weeks * 7;
}

const makeTooLate = 'Make it on or before the first day you eat it';

/// Why [i] cannot be used whatever its days count from, or null if it can.
String? mealProblem(PlanItem i) {
  if (i.days.isEmpty) return 'Pick at least one day to eat it';
  final make = i.makeDay;
  if (make != null && make > i.days.reduce(min)) return makeTooLate;
  if (i.servings < 1) return 'Servings must be at least 1';
  return null;
}

/// Why [i] cannot be in a plan of [weeks] weeks, or null if it can.
String? planItemProblem(PlanItem i, int weeks) {
  final limit = i.everyWeek ? 7 : weeks * 7;
  if ([...i.days, ?i.makeDay].any((d) => d < 0 || d >= limit)) {
    return 'Pick days inside the plan';
  }
  return mealProblem(i);
}

/// [p] with [weeks] weeks: days past the end go, and items left with none. A
/// batch makes one serving less for each day it loses.
MealPlan trimToWeeks(MealPlan p, int weeks) {
  final items = <PlanItem>[];
  for (final i in p.items) {
    if (i.everyWeek) {
      items.add(i);
      continue;
    }
    final days = [
      for (final d in i.days)
        if (d < weeks * 7) d,
    ];
    if (days.isEmpty) continue;
    final lost = i.makeDay == null ? 0 : i.days.length - days.length;
    items.add(i.copyWith(days: days, servings: max(1, i.servings - lost)));
  }
  return MealPlan(name: p.name, weeks: weeks, items: items);
}

/// One cook on a real date and the dates its food is eaten.
class LaidMake {
  final int recipeId;
  final Meal meal;
  final int day;
  final int servings;
  final List<int> eatDays;

  const LaidMake({
    required this.recipeId,
    required this.meal,
    required this.day,
    required this.servings,
    required this.eatDays,
  });
}

/// Puts [p], starting on [start], onto the dates [from] to [last]. Meals
/// outside them are dropped, each taking one serving off its make. A make
/// that would fall before [earliestMake] (default [from]) moves to it.
List<LaidMake> layOut(
  MealPlan p, {
  required int start,
  required bool repeats,
  required int from,
  required int last,
  int? earliestMake,
}) {
  final out = <LaidMake>[];
  final floor = earliestMake ?? from;

  void add(PlanItem i, int make, List<int> eats) {
    final kept = [
      for (final d in eats)
        if (d >= from && d <= last) d,
    ];
    if (kept.isEmpty) return;
    out.add(
      LaidMake(
        recipeId: i.recipeId,
        meal: i.meal,
        day: max(make, floor),
        servings: max(1, i.servings - (eats.length - kept.length)),
        eatDays: kept,
      ),
    );
  }

  final first = repeats ? max(0, (from - start) ~/ p.length) : 0;
  for (var k = first; k == 0 || repeats; k++) {
    final cycle = start + k * p.length;
    if (cycle > last) break;
    for (final i in p.items) {
      for (var w = 0; w < (i.everyWeek ? p.weeks : 1); w++) {
        final base = cycle + w * 7;
        final make = i.makeDay;
        if (make == null) {
          for (final d in i.days) {
            add(i, base + d, [base + d]);
          }
        } else {
          add(i, base + make, [for (final d in i.days) base + d]);
        }
      }
    }
  }
  int order(LaidMake a, LaidMake b) => a.day != b.day
      ? a.day.compareTo(b.day)
      : a.meal.index.compareTo(b.meal.index);
  return out..sort(order);
}
