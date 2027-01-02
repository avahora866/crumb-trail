import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/daos/plan_dao.dart';
import '../data/database.dart';
import '../domain/meal_plan.dart';
import '../state/meal_alerts.dart';
import '../state/providers.dart';
import 'meal_form.dart';
import 'recipe_picker.dart';
import 'widgets.dart';

/// The calendar of what to make and eat, and the saved plans behind it.
class MealPlanScreen extends ConsumerStatefulWidget {
  const MealPlanScreen({super.key});

  @override
  ConsumerState<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends ConsumerState<MealPlanScreen> {
  late final AppLifecycleListener _lifecycle;
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    // The screen may be left open overnight, on screen or in the background.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      final today = dayOf(ref.read(clockProvider)());
      if (today != ref.read(todayProvider)) _refresh();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _clock.cancel();
    super.dispose();
  }

  /// Moves on to the current day and fills in a repeating plan.
  void _refresh() {
    if (!mounted) return;
    final today = ref.read(todayProvider.notifier).refresh();
    guarded(
      context,
      () => ref.read(databaseProvider).planDao.ensureLaid(today),
    );
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Meal plan'),
        bottom: const TabBar(
          tabs: [
            Tab(text: 'Schedule'),
            Tab(text: 'Plans'),
          ],
        ),
      ),
      body: const TabBarView(children: [_ScheduleTab(), _PlansTab()]),
    ),
  );
}

/// Asks to allow the daily notification, now there is something to tell.
Future<void> _askForAlerts(WidgetRef ref) async {
  final alerts = ref.read(mealAlertsProvider);
  final settings = await ref.read(settingsProvider.future);
  if (settings.planAlerts) await alerts.requestPermission();
}

/// The dates something on the schedule can move to.
typedef _Range = ({int first, int last});

typedef _Run = ({PlanRunRow run, int? lastDay});

// ---------------------------------------------------------------- schedule

/// What happens on one date.
class _Day {
  final List<ScheduledMake> makes = [];
  final List<(ScheduledMake, ScheduleEatRow)> eats = [];
}

class _ScheduleTab extends ConsumerWidget {
  const _ScheduleTab();

  static const _todayKey = Key('today');

  static Map<int, _Day> _byDay(List<ScheduledMake> schedule) {
    final days = <int, _Day>{};
    _Day at(int d) => days.putIfAbsent(d, _Day.new);
    for (final m in schedule) {
      at(m.row.day).makes.add(m);
      for (final e in m.eats) {
        at(e.day).eats.add((m, e));
      }
    }
    int meal((ScheduledMake, ScheduleEatRow) e) =>
        Meal.values.byName(e.$1.row.meal).index;
    for (final d in days.values) {
      d.eats.sort((a, b) => meal(a).compareTo(meal(b)));
    }
    return days;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final runs = ref.watch(planRunsProvider).value ?? const <_Run>[];
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-meal',
        onPressed: () => _addMeal(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Add meal'),
      ),
      body: _list(ref, today, runs),
    );
  }

  /// Puts a recipe on the calendar without touching any plan.
  static Future<void> _addMeal(BuildContext context, WidgetRef ref) async {
    final today = ref.read(todayProvider.notifier).refresh();
    final item = await showOneOffMealForm(context, today: today);
    if (item == null || !context.mounted) return;
    await guarded(context, () async {
      await ref.read(databaseProvider).planDao.addMeal(item, today: today);
      if (context.mounted) await _askForAlerts(ref);
    });
  }

  Widget _list(WidgetRef ref, int today, List<_Run> runs) {
    return AsyncBody(
      value: ref.watch(scheduleProvider),
      builder: (schedule) {
        final days = _byDay(schedule);
        final past = days.keys.where((d) => d < today).toList()
          ..sort((a, b) => b.compareTo(a));
        // Every day of the plan, then only days with something on them.
        var last = today;
        for (final r in runs) {
          if (r.run.laidUntil > last) last = r.run.laidUntil;
        }
        final ahead = [
          for (var d = today; d <= last; d++) d,
          ...days.keys.where((d) => d > last).toList()..sort(),
        ];
        final active = {
          for (final r in runs)
            r.run.id: (first: r.run.startDay, last: r.run.laidUntil),
        };
        _Range? rangeOf(ScheduledMake m) {
          final runId = m.row.runId;
          if (runId != null) return active[runId];
          final lastEat = m.eats.isEmpty ? today : m.eats.last.day;
          return (
            first: min(today, m.row.day),
            last: max(today, lastEat) + 365,
          );
        }

        Widget day(int d) => _DaySection(
          day: d,
          today: today,
          content: days[d] ?? _Day(),
          rangeOf: rangeOf,
        );
        return Column(
          children: [
            if (runs.isEmpty) const _NoPlanRunning(),
            for (final r in runs) _RunHeader(run: r, today: today),
            const Divider(height: 1),
            Expanded(
              child: schedule.isEmpty
                  ? const SizedBox.shrink()
                  // Opens on today; earlier days are above it.
                  : CustomScrollView(
                      center: _todayKey,
                      slivers: [
                        SliverList.builder(
                          itemCount: past.length,
                          itemBuilder: (_, i) => day(past[i]),
                        ),
                        SliverList.builder(
                          key: _todayKey,
                          itemCount: ahead.length,
                          itemBuilder: (_, i) => day(ahead[i]),
                        ),
                        // Room for the button over the last day.
                        const SliverToBoxAdapter(child: SizedBox(height: 88)),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _NoPlanRunning extends StatelessWidget {
  const _NoPlanRunning();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        const Text('No plan running.'),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => DefaultTabController.of(context).animateTo(1),
          child: const Text('Go to plans'),
        ),
      ],
    ),
  );
}

class _RunHeader extends ConsumerWidget {
  const _RunHeader({required this.run, required this.today});
  final _Run run;
  final int today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = run.run;
    final last = run.lastDay;
    final next = r.startDay > today;
    final when = [
      if (next) 'starts ${shortDate(r.startDay)}',
      if (last != null) 'until ${shortDate(last)}' else 'repeats',
    ].join(' · ');
    return ListTile(
      title: Text(r.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(when),
      trailing: TextButton(
        onPressed: () async {
          final ok = await confirm(
            context,
            title: 'Stop ${r.name}?',
            body: next
                ? 'It will no longer start on ${shortDate(r.startDay)}.'
                : 'Its meals from today on are removed. The saved plan stays.',
            action: 'Stop plan',
          );
          if (!ok || !context.mounted) return;
          final now = ref.read(todayProvider.notifier).refresh();
          await guarded(
            context,
            () => ref.read(databaseProvider).planDao.stop(r.id, now),
          );
        },
        child: const Text('Stop'),
      ),
    );
  }
}

class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.day,
    required this.today,
    required this.content,
    required this.rangeOf,
  });

  final int day;
  final int today;
  final _Day content;

  /// Where something can move to; null once its plan has ended.
  final _Range? Function(ScheduledMake) rangeOf;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isToday = day == today;
    final empty = content.makes.isEmpty && content.eats.isEmpty;
    Widget label(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      decoration: BoxDecoration(
        color: isToday ? theme.colorScheme.surfaceContainerLow : null,
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '${shortWeekday(day)} ${shortDate(day)}${isToday ? ' · Today' : ''}',
              style: theme.textTheme.titleSmall?.copyWith(
                color: isToday ? theme.colorScheme.primary : null,
              ),
            ),
          ),
          if (empty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Text(
                'Nothing planned',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          if (content.makes.isNotEmpty) label('MAKE'),
          for (final m in content.makes) _MakeRow(make: m, range: rangeOf(m)),
          if (content.eats.isNotEmpty) label('EAT'),
          for (final (m, e) in content.eats)
            _EatRow(make: m, eat: e, range: rangeOf(m)),
        ],
      ),
    );
  }
}

/// The small line under a recipe, labelled when it was added by hand rather
/// than by a plan.
class _Details extends StatelessWidget {
  const _Details(this.text, {required this.oneOff});
  final String text;
  final bool oneOff;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (oneOff) const Badge2('One-off'),
      ],
    );
  }
}

bool _isFresh(ScheduledMake m) =>
    !m.row.done && m.eats.length == 1 && m.eats.single.day == m.row.day;

class _MakeRow extends ConsumerWidget {
  const _MakeRow({required this.make, required this.range});
  final ScheduledMake make;

  /// Null once its plan has ended: it can be ticked but not changed.
  final _Range? range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final row = make.row;
    final dao = ref.read(databaseProvider).planDao;
    final r = range;
    return InkWell(
      onTap: () => context.push('/recipe/${row.recipeId}'),
      child: Padding(
        padding: const EdgeInsets.only(left: 4, right: 4),
        child: Row(
          children: [
            Checkbox(
              value: row.done,
              semanticLabel: 'Made ${make.recipeName}',
              onChanged: (v) =>
                  guarded(context, () => dao.setDone(row.id, v ?? false)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    make.recipeName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      decoration: row.done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  _Details(feedsText(make), oneOff: row.runId == null),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '×${row.servings}',
                style: theme.textTheme.titleMedium,
              ),
            ),
            if (r == null)
              const SizedBox(width: 48, height: 48)
            else
              PopupMenuButton<String>(
                tooltip: 'Make options',
                onSelected: (v) => _onMenu(context, dao, r, v),
                itemBuilder: (_) => [
                  if (make.eats.isNotEmpty)
                    const PopupMenuItem(value: 'move', child: Text('Move')),
                  const PopupMenuItem(
                    value: 'servings',
                    child: Text('Change servings'),
                  ),
                  const PopupMenuItem(
                    value: 'swap',
                    child: Text('Swap recipe'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _onMenu(
    BuildContext context,
    PlanDao dao,
    _Range r,
    String choice,
  ) async {
    final row = make.row;
    switch (choice) {
      case 'move':
        final day = await pickDay(
          context,
          initial: row.day,
          first: r.first,
          last: _isFresh(make) ? r.last : make.eats.first.day,
        );
        if (day == null || !context.mounted) return;
        await guarded(context, () => dao.moveMake(row.id, day));
      case 'servings':
        final n = await promptNumber(
          context,
          title: 'Servings to make',
          initial: row.servings.toDouble(),
        );
        if (n == null || !context.mounted) return;
        await guarded(context, () => dao.setServings(row.id, n.round()));
      case 'swap':
        final id = await pickRecipe(context);
        if (id == null || !context.mounted) return;
        await guarded(context, () => dao.swapMake(row.id, id));
    }
  }
}

class _EatRow extends ConsumerWidget {
  const _EatRow({required this.make, required this.eat, required this.range});
  final ScheduledMake make;
  final ScheduleEatRow eat;

  /// Null once its plan has ended.
  final _Range? range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final row = make.row;
    final dao = ref.read(databaseProvider).planDao;
    final r = range;
    final details = [
      Meal.values.byName(row.meal).label,
      if (row.day != eat.day)
        '${row.done ? 'made' : 'make'} ${nearDate(row.day, eat.day)}',
    ].join(' · ');
    return InkWell(
      onTap: () => context.push('/recipe/${row.recipeId}'),
      child: Padding(
        padding: const EdgeInsets.only(left: 16, right: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    make.recipeName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge,
                  ),
                  _Details(details, oneOff: row.runId == null),
                ],
              ),
            ),
            if (r == null)
              const SizedBox(width: 48, height: 48)
            else
              PopupMenuButton<String>(
                tooltip: 'Meal options',
                onSelected: (v) => _onMenu(context, dao, r, v),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'move', child: Text('Move')),
                  PopupMenuItem(value: 'swap', child: Text('Swap recipe')),
                  PopupMenuItem(value: 'skip', child: Text('Skip')),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _onMenu(
    BuildContext context,
    PlanDao dao,
    _Range r,
    String choice,
  ) async {
    switch (choice) {
      case 'move':
        final day = await pickDay(
          context,
          initial: eat.day,
          first: _isFresh(make) ? r.first : make.row.day,
          last: r.last,
        );
        if (day == null || !context.mounted) return;
        await guarded(context, () => dao.moveEat(eat.id, day));
      case 'swap':
        final id = await pickRecipe(context);
        if (id == null || !context.mounted) return;
        await guarded(context, () => dao.swapEat(eat.id, id));
      case 'skip':
        await guarded(context, () => dao.skipEat(eat.id));
    }
  }
}

// ------------------------------------------------------------------- plans

class _PlansTab extends ConsumerWidget {
  const _PlansTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final runs = ref.watch(planRunsProvider).value ?? const <_Run>[];
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'new-plan',
        onPressed: () => context.push('/plan/new'),
        icon: const Icon(Icons.add),
        label: const Text('New plan'),
      ),
      body: AsyncBody(
        value: ref.watch(plansProvider),
        builder: (plans) => plans.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'No meal plans yet.\n'
                    'Plan a week, then apply it whenever you like.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  for (final p in plans)
                    _PlanRow(
                      saved: p,
                      running: runs.any(
                        (r) => r.run.planId == p.id && r.run.startDay <= today,
                      ),
                      next: runs.any(
                        (r) => r.run.planId == p.id && r.run.startDay > today,
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _PlanRow extends ConsumerWidget {
  const _PlanRow({
    required this.saved,
    required this.running,
    required this.next,
  });

  final SavedPlan saved;
  final bool running;
  final bool next;

  String get _summary {
    final p = saved.plan;
    var meals = 0;
    for (final i in p.items) {
      meals += i.days.length * (i.everyWeek ? p.weeks : 1);
    }
    return '${p.weeks == 1 ? '1 week' : '${p.weeks} weeks'} · '
        '${meals == 1 ? '1 meal' : '$meals meals'}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    void edit() => context.push('/plan/edit/${saved.id}');
    return InkWell(
      onTap: edit,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    saved.plan.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge,
                  ),
                  Text(
                    _summary,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (running || next)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Badge2(running ? 'Running' : 'Next'),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: () => _apply(context, ref),
              child: const Text('Apply'),
            ),
            PopupMenuButton<String>(
              tooltip: 'Plan options',
              onSelected: (v) async {
                final dao = ref.read(databaseProvider).planDao;
                switch (v) {
                  case 'edit':
                    edit();
                  case 'duplicate':
                    await guarded(context, () => dao.duplicatePlan(saved.id));
                  case 'delete':
                    final ok = await confirm(
                      context,
                      title: 'Delete ${saved.plan.name}?',
                      body: running || next
                          ? 'The days already on your schedule stay.'
                          : null,
                      action: 'Delete',
                    );
                    if (!ok || !context.mounted) return;
                    await guarded(context, () => dao.deletePlan(saved.id));
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _apply(BuildContext context, WidgetRef ref) async {
    if (saved.plan.items.isEmpty) {
      showMessage(context, 'Add a meal to this plan first');
      return;
    }
    final today = ref.read(todayProvider.notifier).refresh();
    final dao = ref.read(databaseProvider).planDao;
    final choice = await showModalBottomSheet<({int start, bool repeats})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ApplySheet(name: saved.plan.name, today: today),
    );
    if (choice == null || !context.mounted) return;
    final effect = await guarded(
      context,
      () => dao.applyEffect(choice.start, today),
    );
    if (effect == null || !context.mounted) return;
    if (effect.replaces.isNotEmpty) {
      final from = choice.start > today ? shortDate(choice.start) : 'today';
      final ok = await confirm(
        context,
        title: 'Replace ${effect.replaces.join(' and ')}?',
        body: [
          'Its meals from $from on are removed.',
          if (effect.losesMadeFood)
            'Meals you have already made food for will be removed.',
        ].join('\n\n'),
        action: 'Replace',
      );
      if (!ok || !context.mounted) return;
    }
    await guarded(context, () async {
      await dao.apply(
        saved.id,
        startDay: choice.start,
        repeats: choice.repeats,
        today: today,
      );
      if (!context.mounted) return;
      DefaultTabController.of(context).animateTo(0);
      // Now there is something to be told about each day.
      await _askForAlerts(ref);
    });
  }
}

/// Which week to start in, and whether to repeat.
class _ApplySheet extends StatefulWidget {
  const _ApplySheet({required this.name, required this.today});
  final String name;
  final int today;

  @override
  State<_ApplySheet> createState() => _ApplySheetState();
}

class _ApplySheetState extends State<_ApplySheet> {
  late final int _thisWeek = weekStart(widget.today);

  /// This week only makes a good default on its first day.
  late int _start = _thisWeek == widget.today ? _thisWeek : _thisWeek + 7;
  bool _repeats = false;

  String _label(int week) => switch (week) {
    0 => 'This week',
    1 => 'Next week',
    _ => shortDate(_thisWeek + week * 7),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Text('Start', style: theme.textTheme.labelLarge),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (var w = 0; w <= 8; w++)
                  ChoiceChip(
                    label: Text(_label(w)),
                    selected: _start == _thisWeek + w * 7,
                    onSelected: (_) =>
                        setState(() => _start = _thisWeek + w * 7),
                  ),
              ],
            ),
            Text(
              _start < widget.today
                  ? 'Days before today are left out.'
                  : 'Starts Sunday ${shortDate(_start)}.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Text('How long', style: theme.textTheme.labelLarge),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ChoiceChip(
                  label: const Text('Once'),
                  selected: !_repeats,
                  onSelected: (_) => setState(() => _repeats = false),
                ),
                ChoiceChip(
                  label: const Text('Repeat until I stop'),
                  selected: _repeats,
                  onSelected: (_) => setState(() => _repeats = true),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, (start: _start, repeats: _repeats)),
              child: const Text('Apply plan'),
            ),
          ],
        ),
      ),
    );
  }
}
