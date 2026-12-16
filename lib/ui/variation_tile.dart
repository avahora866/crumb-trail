import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/daos/recipe_dao.dart';
import '../state/settings.dart';
import 'format.dart';
import 'widgets.dart';

/// One variation: name, what it changes from its parent, version, rating,
/// nutrition, a Behind (or Rejected) badge and a favourite star. Tapping it
/// opens the variation. Used on the home list and the recipe page.
class VariationTile extends StatelessWidget {
  const VariationTile({
    super.key,
    required this.node,
    this.indent = 0,
    this.units = UnitSystem.metric,
    this.showParent = false,
  });

  final RecipeNode node;

  /// Nesting level below the first variations, for variations of variations.
  final int indent;
  final UnitSystem units;

  /// Say which recipe it is a variation of (when not obvious from nesting).
  final bool showParent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = node.recipe;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final changes = node.own == null
        ? null
        : overrideSummaryText(node.own!, node.parentName ?? 'parent', units);
    final meta = [
      if (node.headNumber != null) 'v${node.headNumber}',
      if (node.lastRating != null) '★ ${node.lastRating}',
      ?formatNutrition(r.calories, r.protein),
    ].join(' · ');
    return Padding(
      padding: EdgeInsets.only(left: indent * 16.0, top: 4),
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/recipe/${r.id}'),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.name + (r.archived ? ' (archived)' : ''),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (showParent || indent > 0)
                        Text('Variation of ${node.parentName}', style: muted),
                      if (changes != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            changes,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      if (meta.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(meta, style: muted),
                        ),
                      if (node.behindLabel != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Badge2(node.behindLabel!, warning: true),
                        )
                      else if (node.rejectedLabel != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Badge2(node.rejectedLabel!),
                        ),
                    ],
                  ),
                ),
                FavouriteStar(recipe: r, compact: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
