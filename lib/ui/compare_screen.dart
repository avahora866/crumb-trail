import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/version_diff.dart';
import '../state/providers.dart';
import '../state/settings.dart';
import 'format.dart';
import 'widgets.dart';

/// Any two versions or bakes side by side, changed lines highlighted.
class CompareScreen extends ConsumerWidget {
  const CompareScreen({super.key, required this.a, required this.b});
  final String a;
  final String b;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final left = ref.watch(compareItemProvider(a));
    final right = ref.watch(compareItemProvider(b));
    return Scaffold(
      appBar: AppBar(title: const Text('Compare')),
      body: AsyncBody(
        value: left,
        builder: (l) => AsyncBody(
          value: right,
          builder: (r) => DiffView(before: l, after: r),
        ),
      ),
    );
  }
}

class DiffView extends ConsumerWidget {
  const DiffView({
    super.key,
    required this.before,
    required this.after,
    this.header,
  });
  final CompareItem before;
  final CompareItem after;
  final Widget? header;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final units =
        ref.watch(settingsProvider).value?.unitSystem ?? UnitSystem.metric;
    final diff = VersionDiff.compare(before.resolved, after.resolved);
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ?header,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _ItemHeader(item: before, label: 'A'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ItemHeader(item: after, label: 'B'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (!diff.hasChanges)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No differences in ingredients or method.'),
          ),
        Text('Ingredients', style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Table(
          columnWidths: const {
            0: FlexColumnWidth(2),
            1: FlexColumnWidth(1),
            2: FlexColumnWidth(1),
          },
          children: [
            for (final c in diff.lines)
              TableRow(
                decoration: BoxDecoration(color: _bg(theme, c.kind)),
                children: [
                  _cell(
                    '${c.name}${c.section == 'main' ? '' : ' (${c.section})'}',
                  ),
                  _cell(
                    c.before == null
                        ? '—'
                        : formatAmount(c.before!.amount, c.before!.unit, units),
                    bold: c.kind == ChangeKind.changed,
                  ),
                  _cell(
                    c.after == null
                        ? '—'
                        : formatAmount(c.after!.amount, c.after!.unit, units),
                    bold: c.kind == ChangeKind.changed,
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Method', style: theme.textTheme.titleMedium),
        for (final s in diff.steps)
          Container(
            color: _bg(theme, s.kind),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: switch (s.kind) {
              ChangeKind.unchanged => Text(
                renderStep(s.after!.text, after.resolved, units),
              ),
              ChangeKind.added => Text(
                '+ ${renderStep(s.after!.text, after.resolved, units)}  (only in B)',
              ),
              ChangeKind.removed => Text(
                '− ${renderStep(s.before!.text, before.resolved, units)}  (only in A)',
              ),
              ChangeKind.changed => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'A: ${renderStep(s.before!.text, before.resolved, units)}',
                  ),
                  Text(
                    'B: ${renderStep(s.after!.text, after.resolved, units)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            },
          ),
      ],
    );
  }

  Color? _bg(ThemeData theme, ChangeKind k) => switch (k) {
    ChangeKind.unchanged => null,
    ChangeKind.added => Colors.green.withValues(alpha: 0.15),
    ChangeKind.removed => theme.colorScheme.error.withValues(alpha: 0.12),
    ChangeKind.changed => Colors.amber.withValues(alpha: 0.22),
  };

  Widget _cell(String text, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
    child: Text(
      text,
      style: bold ? const TextStyle(fontWeight: FontWeight.w600) : null,
    ),
  );
}

class _ItemHeader extends StatelessWidget {
  const _ItemHeader({required this.item, required this.label});
  final CompareItem item;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label · ${item.title}', style: theme.textTheme.titleSmall),
        if (item.subtitle.isNotEmpty)
          Text(item.subtitle, style: theme.textTheme.bodySmall),
        if (item.rating != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: RatingChip(item.rating),
          ),
      ],
    );
  }
}
