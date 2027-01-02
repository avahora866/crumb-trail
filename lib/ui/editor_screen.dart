import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../domain/import_builder.dart';
import '../domain/models.dart';
import '../domain/resolver.dart';
import '../domain/step_text.dart';
import '../domain/version_diff.dart';
import '../state/providers.dart';
import '../state/settings.dart';
import 'format.dart';
import 'widgets.dart';

/// What the editor starts from.
class _EditorSource {
  /// Null when creating a new master.
  final RecipeView? view;
  final VersionData? own;

  /// For a variation: the chain of the parent version the head is built on.
  final List<VersionData> parentChain;

  const _EditorSource({this.view, this.own, this.parentChain = const []});

  bool get isVariation => parentChain.isNotEmpty;
}

/// Edits a recipe's own lines and steps on the selected branch. For a master:
/// a plain ingredient list and method. For a variation: the parent's resolved
/// recipe, where each line or step can be adjusted, set, replaced, removed,
/// or added to. Saving writes a new version; nothing is mutated.
class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({super.key, this.recipeId, this.newName, this.fromIdeaId});

  /// Null when creating a new master named [newName].
  final int? recipeId;
  final String? newName;

  /// Meal idea the new master starts from; deleted once the master is saved.
  final int? fromIdeaId;

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  _EditorSource? _source;
  Object? _loadError;
  List<VersionLine> _lines = [];
  List<VersionStep> _steps = [];
  var _dirty = false;
  var _saving = false;

  AppDatabase get _db => ref.read(databaseProvider);
  UnitSystem get _units =>
      ref.read(settingsProvider).value?.unitSystem ?? UnitSystem.metric;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      if (widget.recipeId == null) {
        setState(() => _source = const _EditorSource());
        return;
      }
      final view = await ref.read(recipeViewProvider(widget.recipeId!).future);
      final own = await _db.versionDao.loadVersion(view.head.id);
      final chain = own.basedOnVersionId == null
          ? <VersionData>[]
          : await _db.versionDao.loadChain(own.basedOnVersionId!);
      if (!mounted) return;
      setState(() {
        _source = _EditorSource(view: view, own: own, parentChain: chain);
        _lines = [...own.lines];
        _steps = [...own.steps];
      });
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  VersionData get _draft => VersionData(
    id: _source?.own?.id ?? 0,
    recipeId: _source?.own?.recipeId ?? 0,
    recipeName: _source?.own?.recipeName ?? widget.newName ?? 'New recipe',
    number: (_source?.own?.number ?? 0) + 1,
    basedOnVersionId: _source?.own?.basedOnVersionId,
    lines: [
      for (var i = 0; i < _lines.length; i++) _withPosition(_lines[i], i),
    ],
    steps: [
      for (var i = 0; i < _steps.length; i++)
        VersionStep(
          id: _steps[i].id,
          stepKey: _steps[i].stepKey,
          op: _steps[i].op,
          text: _steps[i].text,
          afterStepKey: _steps[i].afterStepKey,
          position: i,
        ),
    ],
  );

  VersionLine _withPosition(VersionLine l, int i) => VersionLine(
    id: l.id,
    position: i,
    section: l.section,
    ingredientId: l.ingredientId,
    ingredientName: l.ingredientName,
    op: l.op,
    amount: l.amount,
    unit: l.unit,
    relativePct: l.relativePct,
    replacesIngredientId: l.replacesIngredientId,
    replacesIngredientName: l.replacesIngredientName,
    note: l.note,
  );

  ResolvedRecipe get _preview =>
      Resolver.resolve([..._source!.parentChain, _draft]);
  ResolvedRecipe get _parentResolved => Resolver.resolve(_source!.parentChain);

  void _change(VoidCallback fn) => setState(() {
    fn();
    _dirty = true;
  });

  @override
  Widget build(BuildContext context) {
    final source = _source;
    final title = widget.recipeId == null
        ? 'New: ${widget.newName}'
        : 'Edit ${source?.view?.recipe.name ?? ''}';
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
          title: Text(title),
          actions: [
            TextButton(
              onPressed:
                  source == null ||
                      _saving ||
                      (!_dirty && widget.recipeId != null)
                  ? null
                  : _save,
              child: const Text('Save'),
            ),
          ],
        ),
        body: _loadError != null
            ? Center(child: Text('$_loadError'))
            : source == null
            ? const Center(child: CircularProgressIndicator())
            : source.isVariation
            ? _variationBody(source)
            : _masterBody(source),
      ),
    );
  }

  Widget _branchNote(_EditorSource s) {
    final v = s.view;
    if (v == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        'Saving creates a new version on branch "${v.branch.name}" (head is v${v.head.number}).',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }

  // ===================================================================
  // Master
  // ===================================================================

  Widget _masterBody(_EditorSource s) {
    final theme = Theme.of(context);
    final units =
        ref.watch(settingsProvider).value?.unitSystem ?? UnitSystem.metric;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
      children: [
        _branchNote(s),
        Text('Ingredients', style: theme.textTheme.titleMedium),
        for (var i = 0; i < _lines.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_lines[i].ingredientName),
            subtitle: _lines[i].section == 'main'
                ? null
                : Text(_lines[i].section),
            leading: SizedBox(
              width: 80,
              child: Text(
                formatAmount(
                  _lines[i].amount ?? 0,
                  _lines[i].unit ?? 'g',
                  units,
                ),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            trailing: _reorderMenu(
              index: i,
              length: _lines.length,
              onMove: (from, to) =>
                  _change(() => _lines.insert(to, _lines.removeAt(from))),
              onDelete: () => _change(() => _lines.removeAt(i)),
            ),
            onTap: () => _editMasterLine(i),
          ),
        TextButton.icon(
          onPressed: () => _editMasterLine(null),
          icon: const Icon(Icons.add),
          label: const Text('Add ingredient'),
        ),
        const SizedBox(height: 16),
        Text('Method', style: theme.textTheme.titleMedium),
        for (var i = 0; i < _steps.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Text('${i + 1}.', style: theme.textTheme.bodyLarge),
            minLeadingWidth: 24,
            title: Text(renderStep(_steps[i].text ?? '', _preview, units)),
            trailing: _reorderMenu(
              index: i,
              length: _steps.length,
              onMove: (from, to) =>
                  _change(() => _steps.insert(to, _steps.removeAt(from))),
              onDelete: () => _change(() => _steps.removeAt(i)),
            ),
            onTap: () async {
              final text = await _promptStep('Edit step', _steps[i].text ?? '');
              if (text == null) return;
              _change(
                () => _steps[i] = VersionStep(
                  stepKey: _steps[i].stepKey,
                  op: StepOp.base,
                  text: text,
                  position: i,
                ),
              );
            },
          ),
        TextButton.icon(
          onPressed: () async {
            final text = await _promptStep('Add step', '');
            if (text == null) return;
            _change(
              () => _steps.add(
                VersionStep(
                  stepKey: newStepKey(),
                  op: StepOp.base,
                  text: text,
                  position: _steps.length,
                ),
              ),
            );
          },
          icon: const Icon(Icons.add),
          label: const Text('Add step'),
        ),
      ],
    );
  }

  Widget _reorderMenu({
    required int index,
    required int length,
    required void Function(int from, int to) onMove,
    required VoidCallback onDelete,
  }) => PopupMenuButton<String>(
    onSelected: (a) {
      if (a == 'up') onMove(index, index - 1);
      if (a == 'down') onMove(index, index + 1);
      if (a == 'delete') onDelete();
    },
    itemBuilder: (c) => [
      if (index > 0) const PopupMenuItem(value: 'up', child: Text('Move up')),
      if (index < length - 1)
        const PopupMenuItem(value: 'down', child: Text('Move down')),
      const PopupMenuItem(value: 'delete', child: Text('Delete')),
    ],
  );

  Future<void> _editMasterLine(int? index) async {
    final existing = index == null ? null : _lines[index];
    final catalogue = await _db.recipeDao.allIngredients();
    if (!mounted) return;
    final choice = await pickIngredient(
      context,
      title: existing == null ? 'Add ingredient' : 'Edit ingredient',
      catalogue: catalogue,
      initialName: existing?.ingredientName ?? '',
      initialAmount: existing?.amount,
      initialUnit: existing?.unit ?? 'g',
      initialSection: existing?.section ?? _lastSection(),
    );
    if (choice == null || !mounted) return;
    final ing = await guarded(
      context,
      () => _db.recipeDao.getOrCreateIngredient(
        choice.name,
        defaultUnit: choice.unit,
      ),
    );
    if (ing == null || !mounted) return;
    final dup = _lines.indexWhere(
      (l) => l.section == choice.section && l.ingredientId == ing.id,
    );
    if (dup >= 0 && dup != index) {
      showMessage(context, '${ing.name} is already in "${choice.section}"');
      return;
    }
    final line = VersionLine(
      position: 0,
      section: choice.section,
      ingredientId: ing.id,
      ingredientName: ing.name,
      op: Op.base,
      amount: choice.amount,
      unit: choice.unit,
    );
    _change(() => index == null ? _lines.add(line) : _lines[index] = line);
  }

  String _lastSection() => _lines.isEmpty ? 'main' : _lines.last.section;

  /// Edits step text. Ingredient links show as `{Name}`; typing `{Name}`
  /// links an ingredient so the step always shows its current amount.
  Future<String?> _promptStep(String title, String initial) async {
    final recipe = _preview;
    final edited = await _promptStepText(
      title,
      StepText.toEditable(initial, recipe),
    );
    return edited == null ? null : StepText.fromEditable(edited, recipe);
  }

  Future<String?> _promptStepText(String title, String initial) {
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 6,
          minLines: 2,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            helperText: 'Write {ingredient} to show its current amount',
            helperMaxLines: 2,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final v = controller.text.trim();
              if (v.isNotEmpty) Navigator.pop(c, v);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // ===================================================================
  // Variation
  // ===================================================================

  Widget _variationBody(_EditorSource s) {
    final theme = Theme.of(context);
    final units =
        ref.watch(settingsProvider).value?.unitSystem ?? UnitSystem.metric;
    final preview = _preview;
    final parent = _parentResolved;
    final leaf = preview.leafDepth;
    final parentName = s.parentChain.last.recipeName;
    final orphans = preview.warnings.where((w) => w.depth == leaf).toList();

    final removedLines = _lines
        .where((o) => o.op == Op.remove && parent.lineFor(o.targetKey) != null)
        .toList();
    final parentStepKeys = {for (final st in parent.steps) st.key};
    final removedSteps = _steps
        .where(
          (o) => o.op == StepOp.remove && parentStepKeys.contains(o.stepKey),
        )
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
      children: [
        _branchNote(s),
        Text(
          'Built on ${s.parentChain.last.label}. Grey lines are inherited: tap one to change it.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        if (orphans.isNotEmpty)
          WarningsCard(
            warnings: orphans,
            trailing: (w) => TextButton(
              // The warning holds the draft's copy of the override, whose
              // position is its index in _lines / _steps (see _draft). An
              // override made in this session has no id to match on.
              onPressed: () => _change(() {
                if (w.line != null) _lines.removeAt(w.line!.position);
                if (w.step != null) {
                  _removeStepOverride(_steps[w.step!.position]);
                }
              }),
              child: const Text('Remove'),
            ),
          ),
        Text('Ingredients', style: theme.textTheme.titleMedium),
        for (final section in {
          ...preview.sections,
          ...removedLines.map((l) => l.section),
        }) ...[
          if (section != 'main' || preview.sections.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                section,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          for (final line in preview.lines.where((l) => l.section == section))
            _variationLineTile(line, parent, preview, units, parentName),
          for (final o in removedLines.where((l) => l.section == section))
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                o.ingredientName,
                style: const TextStyle(decoration: TextDecoration.lineThrough),
              ),
              leading: SizedBox(
                width: 80,
                child: Text(
                  formatAmount(
                    parent.lineFor(o.targetKey)!.amount,
                    parent.lineFor(o.targetKey)!.unit,
                    units,
                  ),
                  style: const TextStyle(
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ),
              trailing: TextButton(
                onPressed: () => _change(() => _lines.remove(o)),
                child: const Text('Restore'),
              ),
            ),
        ],
        TextButton.icon(
          onPressed: () => _addVariationLine(parent),
          icon: const Icon(Icons.add),
          label: const Text('Add ingredient'),
        ),
        const SizedBox(height: 16),
        Text('Method', style: theme.textTheme.titleMedium),
        TextButton.icon(
          onPressed: () => _insertStep(null),
          icon: const Icon(Icons.vertical_align_top),
          label: const Text('Insert step at the start'),
        ),
        for (var i = 0; i < preview.steps.length; i++)
          _variationStepTile(i, preview.steps[i], leaf, parent),
        for (final o in removedSteps)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(
              renderStep(
                parent.steps.firstWhere((st) => st.key == o.stepKey).text,
                parent,
                units,
              ),
              style: const TextStyle(decoration: TextDecoration.lineThrough),
            ),
            trailing: TextButton(
              onPressed: () => _change(() => _steps.remove(o)),
              child: const Text('Restore'),
            ),
          ),
        TextButton.icon(
          onPressed: () => _insertStep(
            preview.steps.isEmpty ? null : preview.steps.last.key,
          ),
          icon: const Icon(Icons.add),
          label: const Text('Add step at the end'),
        ),
      ],
    );
  }

  /// The override at this level that produced [line], if any.
  VersionLine? _overrideFor(ResolvedLine line) {
    for (final o in _lines) {
      if (o.op != Op.remove && o.ownKey == line.key) return o;
    }
    return null;
  }

  Widget _variationLineTile(
    ResolvedLine line,
    ResolvedRecipe parent,
    ResolvedRecipe preview,
    UnitSystem units,
    String parentName,
  ) {
    final theme = Theme.of(context);
    final override = _overrideFor(line);
    final parentLine = override == null
        ? parent.lineFor(line.key)
        : parent.lineFor(override.targetKey);
    final inherited = override == null;
    final grey = theme.colorScheme.onSurfaceVariant;
    final tag = lineTag(line, preview);
    String amountText = formatAmount(line.amount, line.unit, units);
    if (!inherited && parentLine != null && override.op != Op.add) {
      amountText =
          '${formatAmount(parentLine.amount, parentLine.unit, units)} → $amountText';
    }
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(
        line.ingredientName +
            (override?.op == Op.replace
                ? '  (was ${override!.replacesIngredientName})'
                : ''),
        style: TextStyle(color: inherited ? grey : null),
      ),
      subtitle: Text(
        amountText,
        style: TextStyle(
          color: inherited ? grey : null,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: tag == null ? null : Badge2(tag),
      onTap: () => override?.op == Op.add
          ? _editAddedLine(override!)
          : _overrideLine(parentLine ?? line, override),
    );
  }

  /// Adjust % / Set grams / Replace / Remove for a parent line.
  Future<void> _overrideLine(
    ResolvedLine parentLine,
    VersionLine? existing,
  ) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(parentLine.ingredientName),
              subtitle: Text(
                'Parent: ${formatAmount(parentLine.amount, parentLine.unit)}'
                '${existing == null ? '' : ' · now: ${opLabel(existing)}'}',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.percent),
              title: const Text('Adjust %'),
              subtitle: const Text(
                'Follows the parent: relative to its amount',
              ),
              onTap: () => Navigator.pop(c, 'adjust'),
            ),
            ListTile(
              leading: const Icon(Icons.scale_outlined),
              title: Text(
                'Set ${parentLine.unit == 'pcs'
                    ? 'pieces'
                    : parentLine.unit == 'ml'
                    ? 'millilitres'
                    : 'grams'}',
              ),
              subtitle: const Text('Fixed: stops following the parent'),
              onTap: () => Navigator.pop(c, 'set'),
            ),
            ListTile(
              leading: const Icon(Icons.swap_horiz),
              title: const Text('Replace'),
              onTap: () => Navigator.pop(c, 'replace'),
            ),
            ListTile(
              leading: const Icon(Icons.remove_circle_outline),
              title: const Text('Remove'),
              onTap: () => Navigator.pop(c, 'remove'),
            ),
            if (existing != null)
              ListTile(
                leading: const Icon(Icons.undo),
                title: const Text('Clear override (inherit again)'),
                onTap: () => Navigator.pop(c, 'clear'),
              ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    final key = parentLine.key;
    VersionLine? next;
    switch (action) {
      case 'adjust':
        final pct = await promptNumber(
          context,
          title: 'Adjust ${parentLine.ingredientName}',
          label: 'Percent (e.g. -20 for 20% less)',
          suffix: '%',
          allowNegative: true,
          initial: existing?.op == Op.adjust ? existing!.relativePct : null,
        );
        if (pct == null) return;
        next = VersionLine(
          position: 0,
          section: key.section,
          ingredientId: key.ingredientId,
          ingredientName: parentLine.ingredientName,
          op: Op.adjust,
          relativePct: pct,
        );
      case 'set':
        final amount = await promptNumber(
          context,
          title: 'Set ${parentLine.ingredientName}',
          suffix: parentLine.unit,
          initial: existing?.op == Op.set
              ? existing!.amount
              : parentLine.amount,
        );
        if (amount == null) return;
        next = VersionLine(
          position: 0,
          section: key.section,
          ingredientId: key.ingredientId,
          ingredientName: parentLine.ingredientName,
          op: Op.set,
          amount: amount,
          unit: parentLine.unit,
        );
      case 'replace':
        final catalogue = await _db.recipeDao.allIngredients();
        if (!mounted) return;
        final choice = await pickIngredient(
          context,
          title: 'Replace ${parentLine.ingredientName} with',
          catalogue: catalogue,
          amountRequired: false,
          showSection: false,
          initialUnit: parentLine.unit,
        );
        if (choice == null || !mounted) return;
        final ing = await guarded(
          context,
          () => _db.recipeDao.getOrCreateIngredient(
            choice.name,
            defaultUnit: choice.unit,
          ),
        );
        if (ing == null) return;
        if (ing.id == key.ingredientId) {
          if (mounted) showMessage(context, 'Pick a different ingredient');
          return;
        }
        next = VersionLine(
          position: 0,
          section: key.section,
          ingredientId: ing.id,
          ingredientName: ing.name,
          op: Op.replace,
          amount: choice.amount,
          unit: choice.amount == null ? null : choice.unit,
          replacesIngredientId: key.ingredientId,
          replacesIngredientName: parentLine.ingredientName,
        );
      case 'remove':
        next = VersionLine(
          position: 0,
          section: key.section,
          ingredientId: key.ingredientId,
          ingredientName: parentLine.ingredientName,
          op: Op.remove,
        );
      case 'clear':
        next = null;
    }
    _change(() {
      final at = existing == null ? -1 : _lines.indexOf(existing);
      if (at >= 0) {
        if (next == null) {
          _lines.removeAt(at);
        } else {
          _lines[at] = next;
        }
      } else if (next != null) {
        _lines.removeWhere((o) => o.op != Op.add && o.targetKey == key);
        _lines.add(next);
      }
    });
  }

  Future<void> _addVariationLine(ResolvedRecipe parent) async {
    final catalogue = await _db.recipeDao.allIngredients();
    if (!mounted) return;
    final choice = await pickIngredient(
      context,
      title: 'Add ingredient',
      catalogue: catalogue,
    );
    if (choice == null || !mounted) return;
    final ing = await guarded(
      context,
      () => _db.recipeDao.getOrCreateIngredient(
        choice.name,
        defaultUnit: choice.unit,
      ),
    );
    if (ing == null || !mounted) return;
    final key = LineKey(choice.section, ing.id);
    if (_preview.lineFor(key) != null) {
      showMessage(
        context,
        '${ing.name} is already in "${choice.section}": tap it to change the amount',
      );
      return;
    }
    _change(
      () => _lines.add(
        VersionLine(
          position: 0,
          section: choice.section,
          ingredientId: ing.id,
          ingredientName: ing.name,
          op: Op.add,
          amount: choice.amount,
          unit: choice.unit,
        ),
      ),
    );
  }

  Future<void> _editAddedLine(VersionLine added) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(added.ingredientName),
              subtitle: Text(opLabel(added)),
            ),
            ListTile(
              leading: const Icon(Icons.scale_outlined),
              title: const Text('Change amount'),
              onTap: () => Navigator.pop(c, 'amount'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Remove this addition'),
              onTap: () => Navigator.pop(c, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'delete') {
      _change(() => _lines.remove(added));
    } else if (action == 'amount') {
      final amount = await promptNumber(
        context,
        title: added.ingredientName,
        suffix: added.unit,
        initial: added.amount,
      );
      if (amount == null) return;
      _change(
        () => _lines[_lines.indexOf(added)] = added.copyWith(amount: amount),
      );
    }
  }

  Widget _variationStepTile(
    int index,
    ResolvedStep step,
    int leaf,
    ResolvedRecipe parent,
  ) {
    final theme = Theme.of(context);
    final inherited = step.depth < leaf;
    final grey = theme.colorScheme.onSurfaceVariant;
    final own = _steps
        .where((o) => o.stepKey == step.key && o.op != StepOp.remove)
        .firstOrNull;
    final label = inherited
        ? null
        : (own?.op == StepOp.insert ? 'inserted' : 'reworded');
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Text(
        '${index + 1}.',
        style: theme.textTheme.bodyLarge?.copyWith(
          color: inherited ? grey : null,
        ),
      ),
      minLeadingWidth: 24,
      title: Text(
        renderStep(step.text, _preview, _units),
        style: TextStyle(color: inherited ? grey : null),
      ),
      trailing: label == null ? null : Badge2(label),
      onTap: () => _stepActions(step, own, parent),
    );
  }

  Future<void> _stepActions(
    ResolvedStep step,
    VersionStep? own,
    ResolvedRecipe parent,
  ) async {
    final isInsert = own?.op == StepOp.insert;
    final isReplace = own?.op == StepOp.replace;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                renderStep(step.text, _preview, _units),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(isInsert ? 'Edit' : 'Replace wording'),
              onTap: () => Navigator.pop(c, 'replace'),
            ),
            ListTile(
              leading: const Icon(Icons.remove_circle_outline),
              title: Text(isInsert ? 'Delete this step' : 'Remove'),
              onTap: () => Navigator.pop(c, 'remove'),
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add),
              title: const Text('Insert a step after'),
              onTap: () => Navigator.pop(c, 'insert'),
            ),
            if (isReplace)
              ListTile(
                leading: const Icon(Icons.undo),
                title: const Text("Use the parent's wording again"),
                onTap: () => Navigator.pop(c, 'clear'),
              ),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'replace':
        final text = await _promptStep(
          isInsert ? 'Edit step' : 'Replace wording',
          step.text,
        );
        if (text == null) return;
        _change(() {
          if (own != null) {
            _steps[_steps.indexOf(own)] = VersionStep(
              stepKey: own.stepKey,
              op: own.op,
              text: text,
              afterStepKey: own.afterStepKey,
              position: own.position,
            );
          } else {
            _steps.add(
              VersionStep(
                stepKey: step.key,
                op: StepOp.replace,
                text: text,
                position: 0,
              ),
            );
          }
        });
      case 'remove':
        _change(() {
          if (isInsert) {
            _removeStepOverride(own!);
          } else {
            _steps.removeWhere(
              (o) => o.stepKey == step.key && o.op != StepOp.insert,
            );
            _steps.add(
              VersionStep(stepKey: step.key, op: StepOp.remove, position: 0),
            );
          }
        });
      case 'insert':
        await _insertStep(step.key);
      case 'clear':
        _change(() => _steps.remove(own));
    }
  }

  /// Removes a step override; inserts anchored on a deleted insert move to its
  /// anchor so they stay in place.
  void _removeStepOverride(VersionStep o) {
    final at = _steps.indexWhere(
      (s) => identical(s, o) || (s.id != null && s.id == o.id),
    );
    if (at < 0) return;
    _steps.removeAt(at);
    if (o.op == StepOp.insert) {
      for (var i = 0; i < _steps.length; i++) {
        final s = _steps[i];
        if (s.op == StepOp.insert && s.afterStepKey == o.stepKey) {
          _steps[i] = VersionStep(
            stepKey: s.stepKey,
            op: s.op,
            text: s.text,
            afterStepKey: o.afterStepKey,
            position: s.position,
          );
        }
      }
    }
  }

  Future<void> _insertStep(String? afterKey) async {
    final text = await _promptStep('New step', '');
    if (text == null) return;
    _change(
      () => _steps.add(
        VersionStep(
          stepKey: newStepKey(),
          op: StepOp.insert,
          text: text,
          afterStepKey: afterKey,
          position: 0,
        ),
      ),
    );
  }

  // ===================================================================
  // Save
  // ===================================================================

  String _suggestMessage() {
    final s = _source!;
    final now = _preview;
    if (s.own == null) return 'Created';
    final before = Resolver.resolve([...s.parentChain, s.own!]);
    final diff = VersionDiff.compare(before, now);
    final parts = <String>[];
    for (final c in diff.changedLines) {
      switch (c.kind) {
        case ChangeKind.changed:
          parts.add(
            '${c.name} ${formatAmount(c.before!.amount, c.before!.unit)} → ${formatAmount(c.after!.amount, c.after!.unit)}',
          );
        case ChangeKind.added:
          parts.add('+${c.name}');
        case ChangeKind.removed:
          parts.add('−${c.name}');
        case ChangeKind.unchanged:
          break;
      }
    }
    final stepChanges = diff.changedSteps.length;
    if (stepChanges > 0) {
      parts.add('$stepChanges step${stepChanges == 1 ? '' : 's'}');
    }
    if (parts.isEmpty) return '';
    return parts.length > 3
        ? '${parts.take(3).join(', ')}, …'
        : parts.join(', ');
  }

  Future<void> _save() async {
    final s = _source!;
    if (!s.isVariation &&
        _lines.isEmpty &&
        _steps.isEmpty &&
        widget.recipeId == null) {
      showMessage(context, 'Add at least one ingredient or step');
      return;
    }
    final message = widget.recipeId == null
        ? 'Created'
        : await promptText(
            context,
            title: 'Describe this change',
            label: 'Message',
            initial: _suggestMessage(),
            allowEmpty: true,
          );
    if (message == null || !mounted) return;
    setState(() => _saving = true);
    final draft = _draft;
    final id = await guarded(context, () async {
      if (widget.recipeId == null) {
        return _db.transaction(() async {
          final idea = widget.fromIdeaId;
          final id = await _db.recipeDao.createMaster(
            name: widget.newName ?? 'New recipe',
            sourceLink: idea == null ? null : await _db.ideaDao.linkOf(idea),
            lines: draft.lines,
            steps: draft.steps,
          );
          if (idea != null) await _db.ideaDao.deleteIdea(idea);
          return id;
        });
      }
      await _db.versionDao.saveEdit(
        branchId: s.view!.branch.id,
        lines: draft.lines,
        steps: draft.steps,
        message: message.isEmpty ? null : message,
      );
      return widget.recipeId!;
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (id == null) return;
    setState(() => _dirty = false);
    if (widget.recipeId == null) {
      context.pushReplacement('/recipe/$id');
    } else {
      context.pop();
    }
  }
}
