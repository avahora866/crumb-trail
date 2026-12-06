import 'package:intl/intl.dart';

import '../domain/models.dart';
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
  if (unit == 'pcs') return '${formatNumber(amount)} pcs';
  return '${formatNumber(amount)} $unit';
}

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
