import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/daos/recipe_dao.dart';
import '../state/providers.dart';
import '../state/recipe_groups.dart';
import '../state/settings.dart';
import 'format.dart';
import 'widgets.dart';

/// Lets the user pick a recipe or variation; null when they go back.
Future<int?> pickRecipe(BuildContext context) => Navigator.of(
  context,
).push<int>(MaterialPageRoute(builder: (_) => const _RecipePicker()));

class _RecipePicker extends ConsumerStatefulWidget {
  const _RecipePicker();

  @override
  ConsumerState<_RecipePicker> createState() => _RecipePickerState();
}

class _RecipePickerState extends ConsumerState<_RecipePicker> {
  String _query = '';

  /// Everything A–Z with variations under their master, or only the matches.
  List<RecipeNode> _shown(List<RecipeNode> masters) => [
    for (final m in sortMasters(searchMasters(masters, _query), HomeSort.az))
      for (final n in m.selfAndBelow)
        if (nodeMatches(n, _query)) n,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pick a recipe')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search recipes, tags, variations',
              ),
              onChanged: (q) => setState(() => _query = q),
            ),
          ),
          Expanded(
            child: AsyncBody(
              value: ref.watch(pickableRecipesProvider),
              builder: (masters) {
                final shown = _shown(masters);
                if (shown.isEmpty) {
                  return Center(
                    child: Text(
                      masters.isEmpty
                          ? 'No recipes yet.'
                          : 'No recipes match "${_query.trim()}".',
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, i) {
                    final n = shown[i];
                    final details = [
                      if (!n.isMaster) 'Variation of ${n.parentName}',
                      ?formatNutrition(n.recipe.calories, n.recipe.protein),
                    ].join(' · ');
                    return ListTile(
                      contentPadding: EdgeInsets.only(
                        left: 16 + n.depth * 16.0,
                        right: 16,
                      ),
                      title: Text(n.recipe.name),
                      subtitle: details.isEmpty ? null : Text(details),
                      onTap: () => Navigator.pop(context, n.recipe.id),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
