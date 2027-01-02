import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/database.dart';
import '../domain/meal_plan.dart';
import '../domain/models.dart';
import '../domain/recipe_parser.dart' show storedUnits;
import '../state/providers.dart';
import '../state/settings.dart';
import 'format.dart';

/// Renders an AsyncValue with standard loading and error states.
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({super.key, required this.value, required this.builder});

  final AsyncValue<T> value;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) => value.when(
    data: builder,
    loading: () => const Center(child: CircularProgressIndicator()),
    error: (e, _) => Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text('Something went wrong:\n$e', textAlign: TextAlign.center),
      ),
    ),
  );
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Runs a database action and shows its error, if any, as a snackbar.
Future<T?> guarded<T>(BuildContext context, Future<T> Function() action) async {
  try {
    return await action();
  } catch (e) {
    if (context.mounted) {
      showMessage(context, '$e'.replaceFirst('Bad state: ', ''));
    }
    return null;
  }
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  String? body,
  String action = 'OK',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(c, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Asks for one line of text. Returns null when cancelled.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  String? label,
  String initial = '',
  String action = 'Save',
  bool allowEmpty = false,
  String? hint,
  TextInputType? keyboardType,
  TextCapitalization capitalization = TextCapitalization.sentences,
}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(labelText: label, hintText: hint),
        keyboardType: keyboardType,
        textCapitalization: capitalization,
        onSubmitted: (v) {
          if (allowEmpty || v.trim().isNotEmpty) Navigator.pop(c, v.trim());
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final v = controller.text.trim();
            if (allowEmpty || v.isNotEmpty) Navigator.pop(c, v);
          },
          child: Text(action),
        ),
      ],
    ),
  );
}

/// Asks for a number. Returns null when cancelled or invalid.
Future<double?> promptNumber(
  BuildContext context, {
  required String title,
  String? label,
  String? suffix,
  double? initial,
  bool allowNegative = false,
}) async {
  final text = await promptTextNumber(
    context,
    title: title,
    label: label,
    suffix: suffix,
    initial: initial == null ? '' : formatNumber(initial),
    allowNegative: allowNegative,
  );
  return text == null ? null : double.tryParse(text.replaceAll(',', '.'));
}

Future<String?> promptTextNumber(
  BuildContext context, {
  required String title,
  String? label,
  String? suffix,
  String initial = '',
  bool allowNegative = false,
}) {
  final controller = TextEditingController(text: initial);
  String? error;
  return showDialog<String>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) {
        void submit() {
          final v = double.tryParse(
            controller.text.trim().replaceAll(',', '.'),
          );
          if (v == null || (!allowNegative && v < 0)) {
            setState(() => error = 'Enter a number');
            return;
          }
          Navigator.pop(c, controller.text.trim());
        }

        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.numberWithOptions(
              decimal: true,
              signed: allowNegative,
            ),
            decoration: InputDecoration(
              labelText: label,
              suffixText: suffix,
              errorText: error,
            ),
            onSubmitted: (_) => submit(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel'),
            ),
            FilledButton(onPressed: submit, child: const Text('OK')),
          ],
        );
      },
    ),
  );
}

/// Asks for a day from [first] to [last].
Future<int?> pickDay(
  BuildContext context, {
  required int initial,
  required int first,
  required int last,
}) async {
  DateTime local(int day) {
    final d = dateOf(day);
    return DateTime(d.year, d.month, d.day);
  }

  final picked = await showDatePicker(
    context: context,
    initialDate: local(initial),
    firstDate: local(first),
    lastDate: local(last),
  );
  return picked == null ? null : dayOf(picked);
}

/// Calories and protein of one serving; either may be null (not set).
typedef Nutrition = ({int? calories, double? protein});

/// Reads a calories field: blank is null, otherwise a whole number >= 0.
/// Returns false when the text is not valid.
(bool, int?) parseCalories(String text) {
  final t = text.trim().replaceAll(',', '.');
  if (t.isEmpty) return (true, null);
  final v = double.tryParse(t);
  if (v == null || v < 0) return (false, null);
  return (true, v.round());
}

/// Reads a protein field (grams): blank is null, otherwise a number >= 0.
(bool, double?) parseProtein(String text) {
  final t = text.trim().replaceAll(',', '.');
  if (t.isEmpty) return (true, null);
  final v = double.tryParse(t);
  if (v == null || v < 0) return (false, null);
  return (true, v);
}

/// Asks for calories and protein per serving. Blank fields clear a value.
/// Returns null when cancelled.
Future<Nutrition?> promptNutrition(
  BuildContext context, {
  int? calories,
  double? protein,
}) {
  final calCtrl = TextEditingController(text: calories?.toString() ?? '');
  final proCtrl = TextEditingController(
    text: protein == null ? '' : formatNumber(protein),
  );
  String? calError;
  String? proError;
  return showDialog<Nutrition>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) {
        void submit() {
          final (calOk, cal) = parseCalories(calCtrl.text);
          final (proOk, pro) = parseProtein(proCtrl.text);
          setState(() {
            calError = calOk ? null : 'Enter a number';
            proError = proOk ? null : 'Enter a number';
          });
          if (calOk && proOk) {
            Navigator.pop(c, (calories: cal, protein: pro));
          }
        }

        return AlertDialog(
          title: const Text('Nutrition per serving'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('caloriesField'),
                controller: calCtrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(),
                decoration: InputDecoration(
                  labelText: 'Calories',
                  suffixText: 'kcal',
                  errorText: calError,
                ),
                onSubmitted: (_) => submit(),
              ),
              TextField(
                key: const Key('proteinField'),
                controller: proCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Protein',
                  suffixText: 'g',
                  errorText: proError,
                ),
                onSubmitted: (_) => submit(),
              ),
              const SizedBox(height: 8),
              Text(
                'Leave a field empty to clear it.',
                style: Theme.of(c).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel'),
            ),
            FilledButton(onPressed: submit, child: const Text('Save')),
          ],
        );
      },
    ),
  );
}

/// "🔥 420 kcal · 32 g protein per serving", or nothing when neither is set.
class NutritionLine extends StatelessWidget {
  const NutritionLine({
    super.key,
    required this.calories,
    required this.protein,
    this.perServing = true,
    this.style,
  });

  final int? calories;
  final double? protein;
  final bool perServing;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final text = formatNutrition(calories, protein);
    if (text == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final s =
        style ??
        theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.local_fire_department_outlined,
          size: (s?.fontSize ?? 14) + 2,
          color: s?.color,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(perServing ? '$text per serving' : text, style: s),
        ),
      ],
    );
  }
}

/// Result of [pickIngredient].
class IngredientChoice {
  final String name;
  final double? amount;
  final String unit;
  final String section;
  const IngredientChoice(this.name, this.amount, this.unit, this.section);
}

/// Dialog to choose (or create) an ingredient with an amount, unit and
/// section. Used to add lines and to replace an ingredient.
Future<IngredientChoice?> pickIngredient(
  BuildContext context, {
  required String title,
  required List<IngredientRow> catalogue,
  bool amountRequired = true,
  bool showSection = true,
  String initialName = '',
  double? initialAmount,
  String initialUnit = 'g',
  String initialSection = 'main',
}) {
  final nameCtrl = TextEditingController(text: initialName);
  final amountCtrl = TextEditingController(
    text: initialAmount == null ? '' : formatNumber(initialAmount),
  );
  final sectionCtrl = TextEditingController(text: initialSection);
  final nameFocus = FocusNode();
  var unit = initialUnit;
  String? error;

  return showDialog<IngredientChoice>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) {
        void submit() {
          final name = nameCtrl.text.trim();
          final amountText = amountCtrl.text.trim().replaceAll(',', '.');
          final amount = amountText.isEmpty
              ? null
              : double.tryParse(amountText);
          if (name.isEmpty) {
            setState(() => error = 'Enter an ingredient');
            return;
          }
          if ((amountRequired && amount == null) ||
              (amountText.isNotEmpty && (amount == null || amount < 0))) {
            setState(() => error = 'Enter an amount');
            return;
          }
          final section = sectionCtrl.text.trim().isEmpty
              ? 'main'
              : sectionCtrl.text.trim().toLowerCase();
          Navigator.pop(c, IngredientChoice(name, amount, unit, section));
        }

        return AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Autocomplete<String>(
                  textEditingController: nameCtrl,
                  focusNode: nameFocus,
                  optionsBuilder: (v) {
                    final q = v.text.trim().toLowerCase();
                    if (q.isEmpty) return const Iterable<String>.empty();
                    return catalogue
                        .map((i) => i.name)
                        .where((n) => n.toLowerCase().contains(q));
                  },
                  onSelected: (name) {
                    final match = catalogue.where((i) => i.name == name);
                    if (match.isNotEmpty) {
                      setState(() => unit = match.first.defaultUnit);
                    }
                  },
                  fieldViewBuilder: (context, controller, focus, onSubmit) =>
                      TextField(
                        controller: controller,
                        focusNode: focus,
                        autofocus: initialName.isEmpty,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Ingredient',
                        ),
                      ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: amountRequired
                              ? 'Amount'
                              : 'Amount (optional)',
                        ),
                        onSubmitted: (_) => submit(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    DropdownButton<String>(
                      value: unit,
                      items: [
                        for (final u in storedUnits)
                          DropdownMenuItem(value: u, child: Text(u)),
                      ],
                      onChanged: (u) => setState(() => unit = u ?? 'g'),
                    ),
                  ],
                ),
                if (showSection)
                  TextField(
                    controller: sectionCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Section',
                      helperText: 'e.g. main, batter, topping',
                    ),
                  ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      error!,
                      style: TextStyle(color: Theme.of(c).colorScheme.error),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel'),
            ),
            FilledButton(onPressed: submit, child: const Text('OK')),
          ],
        );
      },
    ),
  );
}

class RatingChip extends StatelessWidget {
  const RatingChip(this.rating, {super.key});
  final int? rating;

  @override
  Widget build(BuildContext context) {
    if (rating == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '★ $rating/10',
        style: TextStyle(color: scheme.onSecondaryContainer, fontSize: 12),
      ),
    );
  }
}

class Badge2 extends StatelessWidget {
  const Badge2(
    this.text, {
    super.key,
    this.warning = false,
    this.highlight = false,
  });
  final String text;
  final bool warning;

  /// Stands out without reading as a problem.
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (bg, fg) = warning
        ? (scheme.errorContainer, scheme.onErrorContainer)
        : highlight
        ? (scheme.tertiaryContainer, scheme.onTertiaryContainer)
        : (scheme.surfaceContainerHighest, scheme.onSurfaceVariant);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: TextStyle(color: fg, fontSize: 12)),
    );
  }
}

/// Which part of a recipe [ResolvedRecipeView] shows.
enum RecipePart { both, ingredients, method }

/// Read-only resolved recipe: ingredients by section with tags, then steps.
class ResolvedRecipeView extends ConsumerWidget {
  const ResolvedRecipeView({
    super.key,
    required this.resolved,
    this.showTags = true,
    this.showWarnings = true,
    this.part = RecipePart.both,
  });

  final ResolvedRecipe resolved;

  /// With one part, its heading is left out (the caller labels it).
  final RecipePart part;
  final bool showTags;
  final bool showWarnings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final units =
        ref.watch(settingsProvider).value?.unitSystem ?? UnitSystem.metric;
    final theme = Theme.of(context);
    final multiSection =
        resolved.sections.length > 1 ||
        (resolved.sections.isNotEmpty && resolved.sections.first != 'main');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showWarnings && resolved.warnings.isNotEmpty)
          WarningsCard(warnings: resolved.warnings),
        if (part == RecipePart.both)
          Text('Ingredients', style: theme.textTheme.titleMedium),
        if (part != RecipePart.method && resolved.lines.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No ingredients yet.'),
          ),
        if (part != RecipePart.method)
          for (final section in resolved.sections) ...[
            if (multiSection)
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 2),
                child: Text(
                  section[0].toUpperCase() + section.substring(1),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            for (final line in resolved.lines.where(
              (l) => l.section == section,
            ))
              _LineTile(
                line: line,
                tag: showTags ? lineTag(line, resolved) : null,
                units: units,
              ),
          ],
        if (part == RecipePart.both) ...[
          const SizedBox(height: 16),
          Text('Method', style: theme.textTheme.titleMedium),
        ],
        if (part != RecipePart.ingredients && resolved.steps.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No steps yet.'),
          ),
        if (part != RecipePart.ingredients)
          for (var i = 0; i < resolved.steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 28,
                    child: Text('${i + 1}.', style: theme.textTheme.bodyLarge),
                  ),
                  Expanded(
                    child: Text(
                      renderStep(resolved.steps[i].text, resolved, units),
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                  if (showTags &&
                      resolved.leafDepth > 0 &&
                      resolved.steps[i].depth == resolved.leafDepth)
                    const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Badge2('changed here'),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}

class _LineTile extends StatelessWidget {
  const _LineTile({required this.line, required this.tag, required this.units});
  final ResolvedLine line;
  final String? tag;
  final UnitSystem units;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final inherited = tag != null && tag!.startsWith('inherited');
    final color = inherited ? theme.colorScheme.onSurfaceVariant : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              formatAmount(line.amount, line.unit, units),
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
          Expanded(
            child: Text(
              line.ingredientName,
              style: theme.textTheme.bodyLarge?.copyWith(color: color),
            ),
          ),
          if (tag != null) Badge2(tag!),
        ],
      ),
    );
  }
}

class WarningsCard extends StatelessWidget {
  const WarningsCard({super.key, required this.warnings, this.trailing});
  final List<ResolveWarning> warnings;
  final Widget Function(ResolveWarning w)? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_amber, color: scheme.onErrorContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    warnings.length == 1
                        ? '1 override needs review'
                        : '${warnings.length} overrides need review',
                    style: TextStyle(
                      color: scheme.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            for (final w in warnings)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        w.message,
                        style: TextStyle(color: scheme.onErrorContainer),
                      ),
                    ),
                    if (trailing != null) trailing!(w),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Star that adds [recipe] to (or removes it from) the favourites, on a
/// master or a variation.
class FavouriteStar extends ConsumerWidget {
  const FavouriteStar({super.key, required this.recipe, this.compact = false});
  final RecipeRow recipe;

  /// Smaller, for variation rows.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fav = recipe.favourite;
    return IconButton(
      tooltip: fav
          ? 'Remove ${recipe.name} from favourites'
          : 'Add ${recipe.name} to favourites',
      visualDensity: compact ? VisualDensity.compact : null,
      iconSize: compact ? 20 : null,
      icon: Icon(fav ? Icons.star : Icons.star_border),
      color: fav ? Theme.of(context).colorScheme.primary : null,
      onPressed: () => guarded(
        context,
        () =>
            ref.read(databaseProvider).recipeDao.setFavourite(recipe.id, !fav),
      ),
    );
  }
}

/// A web address shown by its site name: tap to open it in the browser.
class WebLink extends StatelessWidget {
  const WebLink(this.link, {super.key});
  final String link;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    final uri = Uri.tryParse(link);
    return InkWell(
      onTap: () => _open(context, uri),
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(Icons.link, size: 18, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                uri?.host.isNotEmpty == true
                    ? uri!.host.replaceFirst(RegExp(r'^www\.'), '')
                    : link,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: color,
                  decoration: TextDecoration.underline,
                  decorationColor: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _open(BuildContext context, Uri? uri) async {
    final ok =
        uri != null &&
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        ).catchError((_) => false);
    if (!ok && context.mounted) showMessage(context, "Couldn't open the link");
  }
}
