import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/recipe_import.dart';
import '../domain/recipe_parser.dart';
import '../domain/step_text.dart';
import '../domain/version_diff.dart';
import '../state/providers.dart';
import '../state/settings.dart';
import 'compare_screen.dart';
import 'format.dart';
import 'widgets.dart';

/// Paste a recipe as text, review what was understood, then save it as a new
/// master or as a new version of [recipeId] on [branchId].
class ImportScreen extends ConsumerStatefulWidget {
  const ImportScreen({
    super.key,
    this.recipeId,
    this.branchId,
    this.initialText,
  });
  final int? recipeId;
  final int? branchId;
  final String? initialText;

  @override
  ConsumerState<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends ConsumerState<ImportScreen> {
  final _paste = TextEditingController();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _calories = TextEditingController();
  final _protein = TextEditingController();
  final _notes = TextEditingController();

  ImportContext? _ctx;
  ParsedRecipe? _parsed;
  bool _relative = true;
  bool _updateDescription = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialText != null) {
      _paste.text = widget.initialText!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _read());
    } else {
      _prefillFromClipboard();
    }
  }

  Future<void> _prefillFromClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim() ?? '';
      if (mounted && _paste.text.isEmpty && text.contains('\n')) {
        setState(() => _paste.text = text);
      }
    } catch (_) {
      // Clipboard unavailable: the user pastes by hand.
    }
  }

  @override
  void dispose() {
    _paste.dispose();
    _name.dispose();
    _description.dispose();
    _calories.dispose();
    _protein.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    final text = _paste.text.trim();
    if (text.isEmpty) {
      showMessage(context, 'Paste a recipe first');
      return;
    }
    setState(() => _busy = true);
    try {
      final db = ref.read(databaseProvider);
      final ctx = await RecipeImporter(
        db,
      ).context(recipeId: widget.recipeId, branchId: widget.branchId);
      final parsed = RecipeParser.parse(text);
      if (!mounted) return;
      if (parsed.lines.isEmpty) {
        showMessage(context, 'No ingredients found in that text');
        return;
      }
      setState(() {
        _ctx = ctx;
        _parsed = parsed;
        _name.text = parsed.name;
        _description.text = parsed.description;
        final kcal = parsed.calories ?? ctx.recipe?.calories;
        final protein = parsed.protein ?? ctx.recipe?.protein;
        _calories.text = kcal?.toString() ?? '';
        _protein.text = protein == null ? '' : formatNumber(protein);
        _notes.text = parsed.notes;
        _updateDescription =
            !ctx.isNew &&
            (ctx.recipe!.description ?? '').trim().isEmpty &&
            parsed.description.trim().isNotEmpty;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final ctx = _ctx!;
    final (calOk, kcal) = parseCalories(_calories.text);
    final (proOk, protein) = parseProtein(_protein.text);
    if (!calOk || !proOk) {
      showMessage(context, 'Calories and protein must be numbers');
      return;
    }
    final p = _parsed!
      ..name = _name.text.trim().isEmpty ? 'Pasted recipe' : _name.text.trim()
      ..description = _description.text.trim()
      ..notes = _notes.text.trim()
      ..calories = kcal
      ..protein = protein;
    setState(() => _busy = true);
    final id = await guarded(
      context,
      () => RecipeImporter(ref.read(databaseProvider)).save(
        ctx,
        p,
        relative: _relative,
        updateDescription: _updateDescription,
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (id == null) return;
    if (ctx.isNew) {
      context.pushReplacement('/recipe/$id');
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final reviewing = _parsed != null;
    return PopScope(
      canPop: !reviewing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _parsed = null);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            reviewing
                ? 'Review'
                : widget.recipeId == null
                ? 'Paste recipe'
                : 'Paste new version',
          ),
        ),
        body: reviewing ? _review(context) : _pasteBox(context),
      ),
    );
  }

  Widget _pasteBox(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Paste a recipe with a title, an ingredients list and numbered '
            'steps. You can check everything before it is saved.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: TextField(
              key: const Key('pasteBox'),
              controller: _paste,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                hintText: 'Recipe text',
                suffixIcon: IconButton(
                  tooltip: 'Paste from clipboard',
                  icon: const Icon(Icons.content_paste),
                  onPressed: () async {
                    final data = await Clipboard.getData(Clipboard.kTextPlain);
                    if (data?.text != null) {
                      setState(() => _paste.text = data!.text!);
                    }
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : _read,
            icon: const Icon(Icons.auto_fix_high),
            label: const Text('Read recipe'),
          ),
        ],
      ),
    );
  }

  Widget _review(BuildContext context) {
    final theme = Theme.of(context);
    final units =
        ref.watch(settingsProvider).value?.unitSystem ?? UnitSystem.metric;
    final ctx = _ctx!;
    final p = _parsed!;
    final preview = RecipeImporter.preview(ctx, p, relative: _relative);
    final missing = p.lines.where((l) => l.amount == null).length;

    final sections = <String, List<int>>{};
    for (var i = 0; i < p.lines.length; i++) {
      sections.putIfAbsent(p.lines[i].section, () => []).add(i);
    }

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Text(text, style: theme.textTheme.titleMedium),
    );

    return Column(
      children: [
        Expanded(
          child: ListView(
            key: const Key('importReview'),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              if (ctx.isNew)
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Name'),
                )
              else
                Text(
                  ctx.isVariation
                      ? 'New version of ${ctx.recipe!.name} (${ctx.branch!.name}), '
                            'saved as changes to its parent'
                      : 'New version of ${ctx.recipe!.name} (${ctx.branch!.name})',
                  style: theme.textTheme.bodyMedium,
                ),
              TextField(
                controller: _description,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              if (!ctx.isNew)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _updateDescription,
                  onChanged: (v) => setState(() => _updateDescription = v!),
                  title: const Text("Replace the recipe's description"),
                ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('importCalories'),
                      controller: _calories,
                      keyboardType: const TextInputType.numberWithOptions(),
                      decoration: const InputDecoration(
                        labelText: 'Calories per serving',
                        suffixText: 'kcal',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      key: const Key('importProtein'),
                      controller: _protein,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Protein per serving',
                        suffixText: 'g',
                      ),
                    ),
                  ),
                ],
              ),
              if (p.warnings.isNotEmpty) ...[
                const SizedBox(height: 12),
                _ParseWarnings(warnings: p.warnings),
              ],
              if (ctx.isVariation) ...[
                heading('Amounts'),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('% of parent')),
                    ButtonSegment(value: false, label: Text('Fixed amounts')),
                  ],
                  selected: {_relative},
                  onSelectionChanged: (s) =>
                      setState(() => _relative = s.first),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _relative
                        ? 'Changed amounts follow the parent when it is updated.'
                        : 'Changed amounts stay as pasted when the parent is updated.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
              heading('Ingredients'),
              if (missing > 0)
                Text(
                  missing == 1
                      ? 'Tap the ingredient without an amount to add one.'
                      : 'Tap the $missing ingredients without amounts to add them.',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              for (final entry in sections.entries) ...[
                if (sections.length > 1 || entry.key != 'main')
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      entry.key,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                for (final i in entry.value) _lineTile(context, i, units),
              ],
              heading('Steps'),
              for (final (n, s) in preview.result.steps.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 28, child: Text('${n + 1}.')),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(renderStep(s.text, preview.result, units)),
                            if (StepText.hasMentions(s.text))
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  _linkedLabel(
                                    StepText.mentions(s.text).length,
                                  ),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              if (preview.result.steps.isEmpty) const Text('No steps found.'),
              heading('Version message'),
              TextField(
                controller: _notes,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Pasted',
                  helperText: 'Taken from the NOTES section',
                ),
              ),
              if (preview.current != null) ...[
                heading('What changes'),
                _ChangeSummary(
                  before: CompareItem(
                    'Now',
                    'v${ctx.head!.number}',
                    preview.current!,
                  ),
                  after: CompareItem(
                    'Pasted',
                    'v${ctx.head!.number + 1}',
                    preview.result,
                  ),
                ),
              ],
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('saveImport'),
                onPressed: _busy || missing > 0 ? null : _save,
                icon: const Icon(Icons.check),
                label: Text(ctx.isNew ? 'Save recipe' : 'Save as new version'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  static String _linkedLabel(int n) =>
      n == 1 ? '1 linked amount' : '$n linked amounts';

  Widget _lineTile(BuildContext context, int i, UnitSystem units) {
    final theme = Theme.of(context);
    final l = _parsed!.lines[i];
    final isNew = _ctx!.isNewIngredient(l);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(l.name, style: theme.textTheme.bodyLarge),
      subtitle: l.note == null ? null : Text(l.note!),
      leading: SizedBox(
        width: 72,
        child: Text(
          l.amount == null ? 'amount?' : formatAmount(l.amount!, l.unit, units),
          style: l.amount == null
              ? theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.error,
                )
              : theme.textTheme.bodyLarge,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isNew) const Badge2('new'),
          IconButton(
            tooltip: 'Remove',
            icon: const Icon(Icons.close, size: 20),
            onPressed: () => setState(() => _parsed!.removeLine(i)),
          ),
        ],
      ),
      onTap: () async {
        final catalogue = _ctx!.catalogue.values.toList()
          ..sort((a, b) => a.name.compareTo(b.name));
        final choice = await pickIngredient(
          context,
          title: 'Edit ingredient',
          catalogue: catalogue,
          initialName: l.name,
          initialAmount: l.amount,
          initialUnit: storedUnits.contains(l.unit) ? l.unit : 'g',
          initialSection: l.section,
        );
        if (choice == null || !mounted) return;
        setState(() {
          l
            ..name = choice.name
            ..amount = choice.amount
            ..unit = choice.unit
            ..section = choice.section;
        });
      },
    );
  }
}

class _ParseWarnings extends StatelessWidget {
  const _ParseWarnings({required this.warnings});
  final List<String> warnings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: scheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Check these',
              style: TextStyle(
                color: scheme.onTertiaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
            for (final w in warnings)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '• $w',
                  style: TextStyle(color: scheme.onTertiaryContainer),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChangeSummary extends StatelessWidget {
  const _ChangeSummary({required this.before, required this.after});
  final CompareItem before;
  final CompareItem after;

  @override
  Widget build(BuildContext context) {
    final diff = VersionDiff.compare(before.resolved, after.resolved);
    int count(Iterable<ChangeKind> kinds) =>
        kinds.where((k) => k != ChangeKind.unchanged).length;
    final lines = count(diff.lines.map((c) => c.kind));
    final steps = count(diff.steps.map((c) => c.kind));
    String plural(int n, String word) => n == 1 ? '1 $word' : '$n ${word}s';
    return Row(
      children: [
        Expanded(
          child: Text(
            diff.hasChanges
                ? '${plural(lines, 'ingredient')} and ${plural(steps, 'step')} differ from ${before.subtitle}.'
                : 'Same as ${before.subtitle}: saving adds an identical version.',
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                appBar: AppBar(title: const Text('What changes')),
                body: DiffView(before: before, after: after),
              ),
            ),
          ),
          child: const Text('Compare'),
        ),
      ],
    );
  }
}
