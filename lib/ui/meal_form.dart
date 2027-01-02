import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/meal_plan.dart';
import '../state/providers.dart';
import 'recipe_picker.dart';
import 'widgets.dart';

const dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

/// What the meal page returns; a null [item] removes the meal.
class MealFormResult {
  final PlanItem? item;
  const MealFormResult(this.item);
}

/// Adds or edits one meal of a plan of [weeks] weeks; null when cancelled.
Future<MealFormResult?> showPlanMealForm(
  BuildContext context, {
  required int weeks,
  PlanItem? initial,
}) => _show(context, _MealForm(weeks: weeks, initial: initial));

/// Asks for a meal on real dates from [today] on; null when cancelled.
Future<PlanItem?> showOneOffMealForm(
  BuildContext context, {
  required int today,
}) async => (await _show(context, _MealForm(weeks: 1, today: today)))?.item;

Future<MealFormResult?> _show(BuildContext context, _MealForm form) =>
    Navigator.of(context).push<MealFormResult>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => form),
    );

/// One meal: recipe, days eaten, when it is made and how much.
class _MealForm extends ConsumerStatefulWidget {
  const _MealForm({required this.weeks, this.initial, this.today});
  final int weeks;
  final PlanItem? initial;

  /// Set for a one-off: days are then real dates from this one, not plan
  /// days.
  final int? today;

  @override
  ConsumerState<_MealForm> createState() => _MealFormState();
}

class _MealFormState extends ConsumerState<_MealForm> {
  int? _recipeId;
  Meal _meal = Meal.dinner;
  Set<int> _days = {};
  bool _ahead = false;
  late int _makeDay = widget.today ?? 0;
  bool _everyWeek = false;

  /// Set by hand; null follows the days eaten.
  int? _servings;
  bool _tried = false;

  int get _autoServings => _ahead ? max(1, _days.length) : 1;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    if (i == null) return;
    _recipeId = i.recipeId;
    _meal = i.meal;
    _days = i.days.toSet();
    _ahead = i.makeDay != null;
    _makeDay = i.makeDay ?? 0;
    _everyWeek = i.everyWeek;
    if (i.servings != _autoServings) _servings = i.servings;
  }

  PlanItem get _item => PlanItem(
    recipeId: _recipeId ?? 0,
    meal: _meal,
    days: _days.toList()..sort(),
    makeDay: _ahead ? _makeDay : null,
    everyWeek: _everyWeek,
    servings: _servings ?? _autoServings,
  );

  String? get _problem {
    if (_recipeId == null) return 'Pick a recipe';
    return widget.today == null
        ? planItemProblem(_item, widget.weeks)
        : mealProblem(_item);
  }

  void _submit() {
    if (_problem != null) {
      setState(() => _tried = true);
      return;
    }
    Navigator.pop(context, MealFormResult(_item));
  }

  void _setEveryWeek(bool on) => setState(() {
    _everyWeek = on;
    if (on) {
      _days = {for (final d in _days) d % 7};
      _makeDay %= 7;
    }
  });

  /// The next two weeks, any later days in [chosen], and a way to add more.
  Widget _dateChips(String key, Set<int> chosen, ValueChanged<int> onTap) {
    final today = widget.today!;
    final days = {for (var i = 0; i < 14; i++) today + i, ...chosen}.toList()
      ..sort();
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final d in days)
          FilterChip(
            key: Key('$key-$d'),
            showCheckmark: false,
            label: Text(
              d == today ? 'Today' : '${shortWeekday(d)} ${shortDate(d)}',
            ),
            selected: chosen.contains(d),
            onSelected: (_) => onTap(d),
          ),
        ActionChip(
          key: Key('$key-other'),
          avatar: const Icon(Icons.calendar_month_outlined, size: 18),
          label: const Text('Later date'),
          onPressed: () async {
            final d = await pickDay(
              context,
              initial: today + 14,
              first: today,
              last: today + 365,
            );
            if (d != null && mounted && !chosen.contains(d)) onTap(d);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final names = ref.watch(recipeNamesProvider).value ?? const <int, String>{};
    final adding = widget.initial == null;
    final problem = _problem;
    // A make after its first meal is worth saying at once; the rest waits
    // until they try to add it.
    final showProblem = problem != null && (_tried || problem == makeTooLate);
    final weeks = _everyWeek ? 1 : widget.weeks;
    final oneOff = widget.today != null;
    void toggleEat(int d) =>
        setState(() => _days.contains(d) ? _days.remove(d) : _days.add(d));
    void setMake(int d) => setState(() => _makeDay = d);
    final servings = _servings ?? _autoServings;

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 4),
      child: Text(text, style: theme.textTheme.labelLarge),
    );

    List<Widget> dayChips(
      String key,
      bool Function(int) selected,
      ValueChanged<int> onTap,
    ) => [
      for (var w = 0; w < weeks; w++) ...[
        if (weeks > 1)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('Week ${w + 1}', style: theme.textTheme.bodySmall),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (var d = w * 7; d < w * 7 + 7; d++)
              FilterChip(
                key: Key('$key-$d'),
                showCheckmark: false,
                label: Text(dayNames[d % 7]),
                selected: selected(d),
                onSelected: (_) => onTap(d),
              ),
          ],
        ),
      ],
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(adding ? 'Add meal' : 'Edit meal'),
        actions: [
          if (!adding)
            IconButton(
              tooltip: 'Remove from plan',
              icon: const Icon(Icons.delete_outline),
              onPressed: () =>
                  Navigator.pop(context, const MealFormResult(null)),
            ),
          TextButton(onPressed: _submit, child: Text(adding ? 'Add' : 'Done')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (showProblem)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                problem,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              key: const Key('pick-recipe'),
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(
                _recipeId == null ? 'Choose a recipe' : names[_recipeId] ?? '…',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final id = await pickRecipe(context);
                if (id != null && mounted) setState(() => _recipeId = id);
              },
            ),
          ),
          heading('Meal'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final m in Meal.values)
                ChoiceChip(
                  label: Text(m.label),
                  selected: _meal == m,
                  onSelected: (_) => setState(() => _meal = m),
                ),
            ],
          ),
          if (widget.weeks > 1)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Repeat every week'),
              value: _everyWeek,
              onChanged: _setEveryWeek,
            ),
          heading('Eat on'),
          if (oneOff)
            _dateChips('eat', _days, toggleEat)
          else
            ...dayChips('eat', _days.contains, toggleEat),
          heading('Make it'),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: const Text('Fresh each day'),
                selected: !_ahead,
                onSelected: (_) => setState(() => _ahead = false),
              ),
              ChoiceChip(
                label: const Text('Make ahead'),
                selected: _ahead,
                onSelected: (_) => setState(() => _ahead = true),
              ),
            ],
          ),
          if (_ahead) ...[
            heading('Make on'),
            if (oneOff)
              _dateChips('make', {_makeDay}, setMake)
            else
              ...dayChips('make', (d) => d == _makeDay, setMake),
          ],
          heading(_ahead ? 'Servings to make' : 'Servings each day'),
          Row(
            children: [
              IconButton(
                tooltip: 'Fewer servings',
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: servings <= 1
                    ? null
                    : () => setState(() => _servings = servings - 1),
              ),
              Text('$servings', style: theme.textTheme.titleMedium),
              IconButton(
                tooltip: 'More servings',
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () => setState(() => _servings = servings + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
