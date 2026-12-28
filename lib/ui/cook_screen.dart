import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../domain/models.dart';
import '../domain/step_text.dart';
import '../domain/step_timers.dart';
import '../state/providers.dart';
import '../state/settings.dart';
import '../state/timer_alerts.dart';
import 'bake_screens.dart';
import 'format.dart';
import 'widgets.dart';

/// Hands-free cooking: ingredients to gather, then one big step per page with
/// the amounts it uses and timers for the times it mentions. The screen stays
/// on while it is open.
class CookScreen extends ConsumerStatefulWidget {
  const CookScreen({super.key, required this.recipeId});
  final int recipeId;

  @override
  ConsumerState<CookScreen> createState() => _CookScreenState();
}

const _scales = [0.5, 1.0, 1.5, 2.0, 3.0];

class _CookScreenState extends ConsumerState<CookScreen> {
  final _pages = PageController();
  int _page = 0;
  double _scale = 1;
  final _gathered = <LineKey>{};
  final _timers = <_RunningTimer>[];
  bool _timersExpanded = false;
  Timer? _tick;
  int _nextTimerId = 1;
  late final TimerAlerts _alerts;

  @override
  void initState() {
    super.initState();
    _alerts = ref.read(timerAlertsProvider);
    WakelockPlus.enable().catchError((_) {});
  }

  @override
  void dispose() {
    WakelockPlus.disable().catchError((_) {});
    _cancelAlerts();
    _tick?.cancel();
    _pages.dispose();
    super.dispose();
  }

  void _go(int page) => _pages.animateToPage(
    page,
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  );

  void _startTimer(int stepNo, StepTimer t) {
    final timer = _RunningTimer(
      id: _nextTimerId++,
      step: stepNo,
      label: t.label,
      length: t.duration,
      end: DateTime.now().add(t.duration),
    );
    setState(() => _timers.add(timer));
    _tick ??= Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    _startClockTimer(timer).then((inClock) {
      // Clock rings for it; otherwise this app's own notification does.
      if (!inClock) {
        _alerts.requestPermission().then((_) => _scheduleAlert(timer));
      }
    });
  }

  /// The same timer in the phone's Clock app, which then rings for it in
  /// place of this app. Returns whether Clock took it.
  Future<bool> _startClockTimer(_RunningTimer t) async {
    final name = ref
        .read(recipeViewProvider(widget.recipeId))
        .value
        ?.recipe
        .name;
    final ok = await _alerts.startClockTimer(
      t.length,
      ['Step ${t.step}', ?name].join(' · '),
    );
    t.inClock = ok;
    return ok;
  }

  /// Android does not let other apps pause or stop a Clock timer.
  void _clockNote(_RunningTimer t, String verb) {
    if (!t.inClock || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('$verb the step ${t.step} timer in Clock too')),
      );
  }

  /// A system notification for when [t] ends, so it is heard with the app
  /// in the background or the screen locked.
  void _scheduleAlert(_RunningTimer t) {
    if (!mounted || !_timers.contains(t) || t.pausedLeft != null) return;
    if (t.inClock) return;
    final name = ref
        .read(recipeViewProvider(widget.recipeId))
        .value
        ?.recipe
        .name;
    _alerts.schedule(
      t.id,
      t.end,
      'Step ${t.step} timer is up',
      [t.label, ?name].join(' · '),
    );
  }

  void _cancelAlerts() {
    for (final t in _timers) {
      if (!t.inClock) _alerts.cancel(t.id);
    }
  }

  void _onTick() {
    if (!mounted) return;
    final now = DateTime.now();
    var ring = false;
    for (final t in _timers) {
      final left = t.remaining(now);
      // Buzz for the first half minute after it goes off, until dismissed,
      // unless Clock is ringing for it.
      if (!t.inClock &&
          left <= Duration.zero &&
          left > const Duration(seconds: -30)) {
        ring = true;
      }
      if (left <= Duration.zero && !t.announced) {
        t.announced = true;
        final messenger = ScaffoldMessenger.of(context);
        messenger.showSnackBar(
          SnackBar(content: Text('Step ${t.step}: ${t.label} is up')),
        );
      }
    }
    if (ring && now.second.isEven) {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
    }
    if (_timers.isEmpty) {
      _tick?.cancel();
      _tick = null;
    }
    setState(() {});
  }

  void _toggle(_RunningTimer t) {
    setState(() {
      final now = DateTime.now();
      if (t.pausedLeft != null) {
        t.end = now.add(t.pausedLeft!);
        t.pausedLeft = null;
      } else {
        t.pausedLeft = t.remaining(now);
      }
    });
    if (t.pausedLeft == null) {
      _scheduleAlert(t);
    } else {
      if (!t.inClock) _alerts.cancel(t.id);
      _clockNote(t, 'Pause');
    }
  }

  void _remove(_RunningTimer t) {
    if (!t.inClock) _alerts.cancel(t.id);
    setState(() {
      _timers.remove(t);
      if (_timers.length < 2) _timersExpanded = false;
    });
    if (t.remaining(DateTime.now()) > Duration.zero) _clockNote(t, 'Stop');
  }

  Future<bool> _confirmLeave() async {
    if (_timers.isEmpty) return true;
    return confirm(
      context,
      title: 'Stop cooking?',
      body: 'Your running timers will be cleared.',
      action: 'Stop',
    );
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(recipeViewProvider(widget.recipeId));
    final units =
        ref.watch(settingsProvider).value?.unitSystem ?? UnitSystem.metric;
    return PopScope(
      canPop: _timers.isEmpty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmLeave() && context.mounted) {
          _cancelAlerts();
          setState(_timers.clear);
          Navigator.of(context).pop();
        }
      },
      // Keep showing the last value while the recipe reloads (e.g. after
      // logging a bake), so the current page is not lost.
      child: view.value != null
          ? _build(context, view.value!, units)
          : Scaffold(
              appBar: AppBar(),
              body: AsyncBody(value: view, builder: (_) => const SizedBox()),
            ),
    );
  }

  Widget _build(BuildContext context, RecipeView v, UnitSystem units) {
    final theme = Theme.of(context);
    final recipe = _scaled(v.resolved, _scale);
    final steps = recipe.steps;
    final last = steps.length + 1; // ingredients page + steps + done page
    final title = _page == 0
        ? 'Ingredients'
        : _page == last
        ? 'Done'
        : 'Step $_page of ${steps.length}';
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(v.recipe.name, overflow: TextOverflow.ellipsis),
            Text(title, style: theme.textTheme.bodySmall),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(value: _page / last),
        ),
      ),
      body: Column(
        children: [
          if (_timers.isNotEmpty) _timerBar(context),
          Expanded(
            child: PageView(
              controller: _pages,
              onPageChanged: (p) => setState(() => _page = p),
              children: [
                _ingredientsPage(
                  context,
                  recipe,
                  units,
                  calories: v.recipe.calories,
                  protein: v.recipe.protein,
                ),
                for (var i = 0; i < steps.length; i++)
                  _stepPage(context, recipe, i, units),
                _donePage(context, v),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: _bigButton,
                    onPressed: _page == 0 ? null : () => _go(_page - 1),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Back'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    style: _bigButton,
                    onPressed: _page == last ? null : () => _go(_page + 1),
                    icon: const Icon(Icons.arrow_forward),
                    label: Text(
                      _page == 0
                          ? 'Start'
                          : _page == last - 1
                          ? 'Finish'
                          : 'Next',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  ButtonStyle get _bigButton => ButtonStyle(
    minimumSize: WidgetStateProperty.all(const Size.fromHeight(56)),
    textStyle: WidgetStateProperty.all(Theme.of(context).textTheme.titleMedium),
  );

  /// The timer that is up next (finished ones first), with the rest behind a
  /// "+N more" button so the bar stays one row however many are running.
  Widget _timerBar(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final timers = [..._timers]
      ..sort((a, b) => a.remaining(now).compareTo(b.remaining(now)));
    Widget chip(_RunningTimer t) => _TimerChip(
      key: ValueKey(t.id),
      timer: t,
      left: t.remaining(now),
      onToggle: () => _toggle(t),
      onRemove: () => _remove(t),
      onOpen: () => _go(t.step),
    );
    final expanded = _timersExpanded && timers.length > 1;
    return Material(
      key: const Key('timerBar'),
      color: theme.colorScheme.secondaryContainer,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height / 2,
        ),
        child: expanded
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [for (final t in timers) chip(t)],
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => _timersExpanded = false),
                    icon: const Icon(Icons.expand_less),
                    label: const Text('Show less'),
                  ),
                ],
              )
            : Row(
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: chip(timers.first),
                    ),
                  ),
                  if (timers.length > 1)
                    TextButton.icon(
                      onPressed: () => setState(() => _timersExpanded = true),
                      icon: const Icon(Icons.expand_more),
                      label: Text('+${timers.length - 1} more'),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _ingredientsPage(
    BuildContext context,
    ResolvedRecipe recipe,
    UnitSystem units, {
    int? calories,
    double? protein,
  }) {
    final theme = Theme.of(context);
    final multiSection =
        recipe.sections.length > 1 ||
        (recipe.sections.isNotEmpty && recipe.sections.first != 'main');
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text('Gather your ingredients', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'Tick them off as you go. Swipe or tap Start for the method.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (calories != null || protein != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: NutritionLine(calories: calories, protein: protein),
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Scale', style: theme.textTheme.labelLarge),
            for (final s in _scales)
              ChoiceChip(
                label: Text('${formatNumber(s)}×'),
                selected: _scale == s,
                onSelected: (_) => setState(() => _scale = s),
              ),
          ],
        ),
        if (recipe.lines.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('No ingredients.'),
          ),
        for (final section in recipe.sections) ...[
          if (multiSection)
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 4),
              child: Text(
                section[0].toUpperCase() + section.substring(1),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          for (final line in recipe.lines.where((l) => l.section == section))
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _gathered.contains(line.key),
              onChanged: (on) => setState(
                () => on == true
                    ? _gathered.add(line.key)
                    : _gathered.remove(line.key),
              ),
              title: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${formatAmount(line.amount, line.unit, units)}  ',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: line.ingredientName),
                  ],
                ),
                style: theme.textTheme.titleMedium?.copyWith(
                  decoration: _gathered.contains(line.key)
                      ? TextDecoration.lineThrough
                      : null,
                  color: _gathered.contains(line.key)
                      ? theme.colorScheme.onSurfaceVariant
                      : null,
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _stepPage(
    BuildContext context,
    ResolvedRecipe recipe,
    int index,
    UnitSystem units,
  ) {
    final theme = Theme.of(context);
    final raw = recipe.steps[index].text;
    final text = renderStep(raw, recipe, units);
    final used = [
      for (final key in StepText.mentions(raw)) ?recipe.lineFollowing(key),
    ];
    final timers = findTimers(text);
    final stepNo = index + 1;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: [
        Text(
          'STEP $stepNo',
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        Text(text, style: theme.textTheme.headlineSmall?.copyWith(height: 1.4)),
        if (used.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('In this step', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final l in used)
                Chip(
                  avatar: const Icon(Icons.scale_outlined, size: 18),
                  label: Text(
                    '${formatAmount(l.amount, l.unit, units)} '
                    '${l.ingredientName}',
                  ),
                ),
            ],
          ),
        ],
        if (timers.isNotEmpty) ...[
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in timers)
                FilledButton.tonalIcon(
                  style: ButtonStyle(
                    minimumSize: WidgetStateProperty.all(const Size(0, 48)),
                  ),
                  onPressed: () => _startTimer(stepNo, t),
                  icon: const Icon(Icons.timer_outlined),
                  label: Text('Start ${formatTimerLength(t.duration)} timer'),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _donePage(BuildContext context, RecipeView v) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.celebration_outlined,
              size: 72,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text('All done!', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'How did it turn out? Log it to keep a record against this version.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: _bigButton,
              onPressed: () => logBakeDialog(context, ref, v),
              icon: const Icon(Icons.restaurant),
              label: const Text('I made this'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: const Text('Back to recipe'),
            ),
          ],
        ),
      ),
    );
  }
}

/// [r] with every amount multiplied by [factor]. Step links render from the
/// lines, so the method scales too.
ResolvedRecipe _scaled(ResolvedRecipe r, double factor) => factor == 1
    ? r
    : ResolvedRecipe(
        chain: r.chain,
        lines: [for (final l in r.lines) l.copyWith(amount: l.amount * factor)],
        steps: r.steps,
        warnings: r.warnings,
      );

class _RunningTimer {
  _RunningTimer({
    required this.id,
    required this.step,
    required this.label,
    required this.length,
    required this.end,
  });

  /// Also the id of its notification.
  final int id;
  final int step;
  final String label;
  final Duration length;
  DateTime end;
  Duration? pausedLeft;
  bool announced = false;

  /// Whether the phone's Clock app is running a copy of it.
  bool inClock = false;

  Duration remaining(DateTime now) => pausedLeft ?? end.difference(now);
}

class _TimerChip extends StatelessWidget {
  const _TimerChip({
    super.key,
    required this.timer,
    required this.left,
    required this.onToggle,
    required this.onRemove,
    required this.onOpen,
  });

  final _RunningTimer timer;
  final Duration left;
  final VoidCallback onToggle;
  final VoidCallback onRemove;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final done = left <= Duration.zero;
    final paused = timer.pausedLeft != null;
    final fg = done ? theme.colorScheme.onError : theme.colorScheme.onSurface;
    return Material(
      color: done ? theme.colorScheme.error : theme.colorScheme.surface,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.only(left: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    done ? 'Done' : formatCountdown(left),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    'Step ${timer.step} · ${formatTimerLength(timer.length)}',
                    style: theme.textTheme.labelSmall?.copyWith(color: fg),
                  ),
                ],
              ),
              if (!done)
                IconButton(
                  tooltip: paused ? 'Resume' : 'Pause',
                  color: fg,
                  onPressed: onToggle,
                  icon: Icon(paused ? Icons.play_arrow : Icons.pause),
                ),
              IconButton(
                tooltip: done ? 'Dismiss' : 'Cancel',
                color: fg,
                onPressed: onRemove,
                icon: Icon(done ? Icons.check : Icons.close),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
