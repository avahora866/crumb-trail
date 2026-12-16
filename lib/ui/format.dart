import 'package:intl/intl.dart';

import '../domain/models.dart';
import '../domain/step_text.dart';
import '../state/settings.dart';

final _dateFmt = DateFormat('d MMM yyyy');
final _dateTimeFmt = DateFormat('d MMM yyyy, HH:mm');

String formatDate(int millis) =>
    _dateFmt.format(DateTime.fromMillisecondsSinceEpoch(millis));
String formatDateTime(int millis) =>
    _dateTimeFmt.format(DateTime.fromMillisecondsSinceEpoch(millis));

String formatNumber(double v) {
  final rounded = (v * 10).roundToDouble() / 10;
  if (rounded == rounded.roundToDouble()) return rounded.toInt().toString();
  return rounded.toStringAsFixed(1);
}

/// Amount with unit, converted for display when imperial is chosen. Stored
/// values are always grams / millilitres / pieces.
String formatAmount(
  double amount,
  String unit, [
  UnitSystem system = UnitSystem.metric,
]) {
  if (system == UnitSystem.imperial) {
    if (unit == 'g') return '${(amount / 28.3495).toStringAsFixed(2)} oz';
    if (unit == 'ml') return '${(amount / 29.5735).toStringAsFixed(2)} fl oz';
  }
  if (unit == 'tsp' || unit == 'tbsp' || unit == 'pinch') {
    return '${formatSpoon(amount)} $unit';
  }
  if (unit == 'pcs') return '${formatNumber(amount)} pcs';
  return '${formatNumber(amount)} $unit';
}

const _fractions = [
  (0.25, '¼'),
  (0.5, '½'),
  (0.75, '¾'),
  (1 / 3, '⅓'),
  (2 / 3, '⅔'),
  (0.125, '⅛'),
];

/// Spoon amounts read better as fractions: 0.5 -> ½, 1.25 -> 1¼.
String formatSpoon(double amount) {
  final whole = amount.floor();
  final frac = amount - whole;
  for (final (value, glyph) in _fractions) {
    if ((frac - value).abs() < 0.01) return whole == 0 ? glyph : '$whole$glyph';
  }
  return formatNumber(amount);
}

/// Step text with ingredient links shown as their resolved amounts.
String renderStep(
  String text,
  ResolvedRecipe recipe, [
  UnitSystem system = UnitSystem.metric,
]) => StepText.render(text, recipe, (a, u) => formatAmount(a, u, system));

String formatPct(double pct) {
  final sign = pct > 0 ? '+' : (pct < 0 ? '−' : '');
  return '$sign${formatNumber(pct.abs())}%';
}

/// The tag shown next to a resolved line, from the point of view of the
/// recipe being viewed (the leaf of the chain).
String? lineTag(ResolvedLine line, ResolvedRecipe r) {
  final leaf = r.leafDepth;
  if (leaf == 0) return null; // a master's lines are all its own
  if (line.depth < leaf) {
    if (line.depth == 0) return 'inherited';
    return 'inherited from ${r.chain[line.depth].recipeName}';
  }
  final parentName = r.chain[leaf - 1].recipeName;
  switch (line.lastOp) {
    case Op.add:
      return 'added';
    case Op.adjust:
      return 'adjusted ${formatPct(line.lastPct ?? 0)}';
    case Op.set:
      return 'fixed – not following $parentName';
    case Op.replace:
      return line.fixed ? 'replaced, fixed' : 'replaced';
    case Op.base:
    case Op.remove:
      return null;
  }
}

String opLabel(VersionLine o) {
  switch (o.op) {
    case Op.base:
      return formatAmount(o.amount ?? 0, o.unit ?? 'g');
    case Op.add:
      return 'add ${formatAmount(o.amount ?? 0, o.unit ?? 'g')}';
    case Op.remove:
      return 'remove';
    case Op.replace:
      return 'replace ${o.replacesIngredientName ?? '?'}'
          '${o.amount != null ? ', ${formatAmount(o.amount!, o.unit ?? 'g')}' : ''}';
    case Op.set:
      return 'set ${formatAmount(o.amount ?? 0, o.unit ?? 'g')}';
    case Op.adjust:
      return 'adjust ${formatPct(o.relativePct ?? 0)}';
  }
}

/// "420 kcal · 32 g protein", or null when neither is set.
String? formatNutrition(int? calories, double? protein) {
  final parts = [
    if (calories != null) '$calories kcal',
    if (protein != null) '${formatNumber(protein)} g protein',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// What a variation's own overrides change from its parent, shortest first
/// by kind: "Sugar −20%", "Butter → Coconut oil", "Salt 2 g", "+Walnuts",
/// "−Eggs", then "2 steps changed". Empty when it changes nothing.
List<String> overrideSummary(
  VersionData own, [
  UnitSystem system = UnitSystem.metric,
]) {
  final out = <String>[];
  for (final l in own.lines) {
    switch (l.op) {
      case Op.base:
        break;
      case Op.adjust:
        out.add('${l.ingredientName} ${formatPct(l.relativePct ?? 0)}');
      case Op.set:
        out.add(
          '${l.ingredientName} ${formatAmount(l.amount ?? 0, l.unit ?? 'g', system)}',
        );
      case Op.replace:
        out.add('${l.replacesIngredientName ?? '?'} → ${l.ingredientName}');
      case Op.add:
        out.add('+${l.ingredientName}');
      case Op.remove:
        out.add('−${l.ingredientName}');
    }
  }
  final steps = own.steps.where((s) => s.op != StepOp.base).length;
  if (steps > 0) {
    out.add(steps == 1 ? '1 step changed' : '$steps steps changed');
  }
  return out;
}

/// [overrideSummary] as one line, or "Same as Brownie" when empty.
String overrideSummaryText(
  VersionData own,
  String parentName, [
  UnitSystem system = UnitSystem.metric,
]) {
  final parts = overrideSummary(own, system);
  return parts.isEmpty ? 'Same as $parentName' : parts.join(', ');
}
