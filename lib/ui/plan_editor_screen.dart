import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/meal_plan.dart';
import '../state/providers.dart';
import 'meal_form.dart';
import 'widgets.dart';

/// Creates a saved meal plan, or edits [planId].
class PlanEditorScreen extends ConsumerStatefulWidget {
  const PlanEditorScreen({super.key, this.planId});
  final int? planId;

  @override
  ConsumerState<PlanEditorScreen> createState() => _PlanEditorScreenState();
}

class _PlanEditorScreenState extends ConsumerState<PlanEditorScreen> {
  final _name = TextEditingController();
  int _weeks = 1;
  List<PlanItem> _items = [];
  bool _loading = false;
  bool _dirty = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final id = widget.planId;
    if (id != null) {
      _loading = true;
      _load(id);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _load(int id) async {
    final p = (await ref.read(databaseProvider).planDao.plan(id)).plan;
    if (!mounted) return;
    setState(() {
      _name.text = p.name;
      _weeks = p.weeks;
      _items = [...p.items];
      _loading = false;
    });
  }

  MealPlan get _plan =>
      MealPlan(name: _name.text, weeks: _weeks, items: _items);

  Future<void> _setWeeks(int weeks) async {
    final trimmed = trimToWeeks(_plan, weeks);
    int days(Iterable<PlanItem> items) =>
        items.fold(0, (n, i) => n + i.days.length);
    if (days(trimmed.items) < days(_items)) {
      final ok = await confirm(
        context,
        title:
            'Remove the meals after '
            '${weeks == 1 ? 'week 1' : 'week $weeks'}?',
        action: 'Remove',
      );
      if (!ok || !mounted) return;
    }
    setState(() {
      _weeks = weeks;
      _items = [...trimmed.items];
      _dirty = true;
    });
  }

  Future<void> _editItem([int? index]) async {
    final result = await showPlanMealForm(
      context,
      weeks: _weeks,
      initial: index == null ? null : _items[index],
    );
    if (result == null || !mounted) return;
    final item = result.item;
    setState(() {
      _dirty = true;
      if (index == null) {
        _items.add(item!);
      } else if (item == null) {
        _items.removeAt(index);
      } else {
        _items[index] = item;
      }
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await guarded(context, () async {
        if (_name.text.trim().isEmpty) {
          throw StateError('Give the plan a name');
        }
        final dao = ref.read(databaseProvider).planDao;
        final today = ref.read(todayProvider.notifier).refresh();
        final id = widget.planId;
        var updateAhead = false;
        if (id != null && (await dao.runs(today)).any((r) => r.planId == id)) {
          if (!mounted) return;
          final answer = await _askUpdateAhead(context);
          if (answer == null) return;
          updateAhead = answer;
        }
        await dao.savePlan(_plan, id: id);
        if (updateAhead) await dao.updateAhead(id!, today);
        if (!mounted) return;
        setState(() => _dirty = false);
        context.pop();
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static Future<bool?> _askUpdateAhead(BuildContext context) =>
      showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Also update the days ahead?'),
          content: const Text(
            'This plan is on your schedule. Updating replaces any one-off '
            'changes you made to the days ahead. Food you have already made '
            'stays.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Only the plan'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Update'),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final discard = await confirm(
          context,
          title: 'Discard changes?',
          action: 'Discard',
        );
        if (discard && context.mounted) {
          setState(() => _dirty = false);
          context.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.planId == null ? 'New plan' : 'Edit plan'),
          actions: [
            TextButton(
              onPressed: _loading || _saving ? null : _save,
              child: const Text('Save'),
            ),
          ],
        ),
        floatingActionButton: _loading
            ? null
            : FloatingActionButton.extended(
                onPressed: _editItem,
                icon: const Icon(Icons.add),
                label: const Text('Add meal'),
              ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _body(context),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final theme = Theme.of(context);
    final names = ref.watch(recipeNamesProvider).value ?? const <int, String>{};
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        TextField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'Name'),
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) {
            if (!_dirty) setState(() => _dirty = true);
          },
        ),
        const SizedBox(height: 16),
        Text('Weeks', style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (var w = 1; w <= 4; w++)
              ChoiceChip(
                key: Key('weeks-$w'),
                label: Text('$w'),
                selected: _weeks == w,
                onSelected: (_) => _setWeeks(w),
              ),
          ],
        ),
        for (var w = 0; w < _weeks; w++) ...[
          Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 4),
            child: Text(
              'Week ${w + 1}',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          for (var d = 0; d < 7; d++)
            _DayLines(
              name: dayNames[d],
              lines: _linesFor(w * 7 + d, names),
              onTap: _editItem,
            ),
        ],
      ],
    );
  }

  /// Makes, then meals, on plan day [day], each with its item's index.
  List<({String kind, String text, int item})> _linesFor(
    int day,
    Map<int, String> names,
  ) {
    final makes = <({String kind, String text, int item})>[];
    final eats = <(Meal, ({String kind, String text, int item}))>[];
    for (final (i, item) in _items.indexed) {
      final name = names[item.recipeId] ?? '…';
      final laid = layOut(
        MealPlan(name: '', weeks: _weeks, items: [item]),
        start: 0,
        repeats: false,
        from: 0,
        last: _weeks * 7 - 1,
      );
      for (final m in laid) {
        if (m.day == day) {
          makes.add((kind: 'MAKE', text: '$name ×${m.servings}', item: i));
        }
        if (m.eatDays.contains(day)) {
          eats.add((
            m.meal,
            (kind: 'EAT', text: '${m.meal.label}: $name', item: i),
          ));
        }
      }
    }
    eats.sort((a, b) => a.$1.index.compareTo(b.$1.index));
    return [...makes, for (final e in eats) e.$2];
  }
}

class _DayLines extends StatelessWidget {
  const _DayLines({
    required this.name,
    required this.lines,
    required this.onTap,
  });

  final String name;
  final List<({String kind, String text, int item})> lines;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: MediaQuery.textScalerOf(context).scale(44),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(name, style: theme.textTheme.labelLarge),
            ),
          ),
          Expanded(
            child: lines.isEmpty
                ? const SizedBox(height: 44)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final l in lines)
                        InkWell(
                          onTap: () => onTap(l.item),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 44),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: MediaQuery.textScalerOf(
                                    context,
                                  ).scale(44),
                                  child: Text(
                                    l.kind,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: l.kind == 'MAKE'
                                          ? theme.colorScheme.primary
                                          : muted,
                                    ),
                                  ),
                                ),
                                Expanded(child: Text(l.text)),
                              ],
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
}
