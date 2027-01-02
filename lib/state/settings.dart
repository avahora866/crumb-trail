import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

enum UnitSystem { metric, imperial }

/// How the home screen groups recipe cards.
enum HomeGrouping { category, tag }

/// How the home screen orders recipes.
enum HomeSort { az, recent, rating }

const _eightAm = 8 * 60;

/// Small app preferences kept in a JSON file next to the database (outside
/// the recipe schema, so a backup import does not change them).
class AppSettings {
  final UnitSystem unitSystem;
  final DateTime? lastExportAt;
  final HomeGrouping homeGrouping;
  final HomeSort homeSort;

  /// Whether to notify each day what the meal plan says.
  final bool planAlerts;

  /// When, in minutes after midnight.
  final int planAlertMinutes;

  const AppSettings({
    this.unitSystem = UnitSystem.metric,
    this.lastExportAt,
    this.homeGrouping = HomeGrouping.category,
    this.homeSort = HomeSort.az,
    this.planAlerts = true,
    this.planAlertMinutes = _eightAm,
  });

  AppSettings copyWith({
    UnitSystem? unitSystem,
    DateTime? lastExportAt,
    HomeGrouping? homeGrouping,
    HomeSort? homeSort,
    bool? planAlerts,
    int? planAlertMinutes,
  }) => AppSettings(
    unitSystem: unitSystem ?? this.unitSystem,
    lastExportAt: lastExportAt ?? this.lastExportAt,
    homeGrouping: homeGrouping ?? this.homeGrouping,
    homeSort: homeSort ?? this.homeSort,
    planAlerts: planAlerts ?? this.planAlerts,
    planAlertMinutes: planAlertMinutes ?? this.planAlertMinutes,
  );

  /// True when the last export is more than 30 days old (or never happened).
  bool exportOverdue(DateTime now) =>
      lastExportAt == null || now.difference(lastExportAt!).inDays > 30;

  Map<String, Object?> toJson() => {
    'unitSystem': unitSystem.name,
    'homeGrouping': homeGrouping.name,
    'homeSort': homeSort.name,
    'planAlerts': planAlerts,
    'planAlertMinutes': planAlertMinutes,
    if (lastExportAt != null)
      'lastExportAt': lastExportAt!.millisecondsSinceEpoch,
  };

  factory AppSettings.fromJson(Map<String, Object?> j) => AppSettings(
    unitSystem:
        UnitSystem.values.asNameMap()[j['unitSystem']] ?? UnitSystem.metric,
    lastExportAt: j['lastExportAt'] is int
        ? DateTime.fromMillisecondsSinceEpoch(j['lastExportAt'] as int)
        : null,
    homeGrouping:
        HomeGrouping.values.asNameMap()[j['homeGrouping']] ??
        HomeGrouping.category,
    homeSort: HomeSort.values.asNameMap()[j['homeSort']] ?? HomeSort.az,
    planAlerts: j['planAlerts'] is bool ? j['planAlerts'] as bool : true,
    planAlertMinutes: switch (j['planAlertMinutes']) {
      final int m when m >= 0 && m < 24 * 60 => m,
      _ => _eightAm,
    },
  );
}

class SettingsStore {
  final File file;
  SettingsStore(Directory dir) : file = File(p.join(dir.path, 'settings.json'));

  Future<AppSettings> load() async {
    try {
      if (!await file.exists()) return const AppSettings();
      return AppSettings.fromJson(
        (jsonDecode(await file.readAsString()) as Map).cast<String, Object?>(),
      );
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> save(AppSettings s) =>
      file.writeAsString(jsonEncode(s.toJson()), flush: true);
}
