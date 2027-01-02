import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../state/meal_alerts.dart';
import '../state/providers.dart';

/// Keeps the daily meal plan notifications in step with the schedule while
/// the app runs, and opens the schedule when one is tapped.
class MealAlertsHost extends ConsumerStatefulWidget {
  const MealAlertsHost({super.key, required this.router, required this.child});
  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<MealAlertsHost> createState() => _MealAlertsHostState();
}

class _MealAlertsHostState extends ConsumerState<MealAlertsHost> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    ref.listenManual(mealAlertListProvider, (_, next) {
      final alerts = next.value;
      if (alerts == null || next.isLoading) return;
      ref.read(mealAlertsProvider).replaceAll(alerts);
    }, fireImmediately: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(mealAlertsProvider).start(_openSchedule);
      _refresh();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Moves on to the current day and lays out a repeating plan further, so
  /// its notifications carry on even if the plan itself is never opened.
  Future<void> _refresh() async {
    if (!mounted) return;
    final today = ref.read(todayProvider.notifier).refresh();
    try {
      await ref.read(databaseProvider).planDao.ensureLaid(today);
    } catch (e) {
      debugPrint('Could not lay out the meal plan: $e');
    }
  }

  void _openSchedule() {
    final matches = widget.router.routerDelegate.currentConfiguration.matches;
    final onPlan = matches.isNotEmpty && _location(matches.last) == '/plan';
    if (onPlan) {
      // Already there, maybe on the Plans tab: start again on Schedule.
      widget.router.pushReplacement('/plan');
    } else {
      widget.router.push('/plan');
    }
  }

  static String _location(RouteMatchBase match) => match is ImperativeRouteMatch
      ? match.matches.uri.path
      : match.matchedLocation;

  @override
  Widget build(BuildContext context) => widget.child;
}
