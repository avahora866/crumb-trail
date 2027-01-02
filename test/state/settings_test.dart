import 'dart:io';

import 'package:crumb_trail/state/settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('settings'));
  tearDown(() => dir.delete(recursive: true));

  test('settings survive a save and load', () async {
    final store = SettingsStore(dir);
    expect((await store.load()).unitSystem, UnitSystem.metric);
    final when = DateTime.fromMillisecondsSinceEpoch(1700000000000);
    await store.save(
      AppSettings(unitSystem: UnitSystem.imperial, lastExportAt: when),
    );
    final back = await SettingsStore(dir).load();
    expect(back.unitSystem, UnitSystem.imperial);
    expect(back.lastExportAt, when);
  });

  test('the home grouping is remembered and defaults to category', () async {
    final store = SettingsStore(dir);
    expect((await store.load()).homeGrouping, HomeGrouping.category);
    await store.save(
      const AppSettings().copyWith(homeGrouping: HomeGrouping.tag),
    );
    final back = await SettingsStore(dir).load();
    expect(back.homeGrouping, HomeGrouping.tag);
    expect(back.unitSystem, UnitSystem.metric);

    await store.file.writeAsString('{"homeGrouping": "colour"}');
    expect((await store.load()).homeGrouping, HomeGrouping.category);
  });

  test('the daily meal plan is on at 8:00 until changed', () async {
    final store = SettingsStore(dir);
    final first = await store.load();
    expect((first.planAlerts, first.planAlertMinutes), (true, 480));
    await store.save(first.copyWith(planAlerts: false, planAlertMinutes: 1265));
    final back = await SettingsStore(dir).load();
    expect((back.planAlerts, back.planAlertMinutes), (false, 1265));
    await store.file.writeAsString('{"planAlertMinutes": 5000}');
    expect((await store.load()).planAlertMinutes, 480);
  });

  test('a damaged or unknown settings file falls back to defaults', () async {
    final store = SettingsStore(dir);
    await store.file.writeAsString('{not json');
    expect((await store.load()).lastExportAt, isNull);

    await store.file.writeAsString('{"unitSystem": "cubits"}');
    expect((await store.load()).unitSystem, UnitSystem.metric);
  });

  test('the backup reminder is due after 30 days or if never exported', () {
    final now = DateTime(2026, 6, 30);
    expect(const AppSettings().exportOverdue(now), isTrue);
    expect(
      AppSettings(lastExportAt: DateTime(2026, 5, 31)).exportOverdue(now),
      isFalse,
    );
    expect(
      AppSettings(lastExportAt: DateTime(2026, 5, 30)).exportOverdue(now),
      isTrue,
    );
  });

  test('homeSort round-trips and defaults to az', () {
    final s = const AppSettings().copyWith(homeSort: HomeSort.recent);
    expect(AppSettings.fromJson(s.toJson()).homeSort, HomeSort.recent);
    expect(AppSettings.fromJson(const {}).homeSort, HomeSort.az);
    expect(
      AppSettings.fromJson(const {'homeSort': 'nope'}).homeSort,
      HomeSort.az,
    );
  });
}
