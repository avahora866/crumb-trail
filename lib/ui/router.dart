import 'package:go_router/go_router.dart';

import '../domain/shared_idea.dart';
import 'accept_update_screen.dart';
import 'bake_screens.dart';
import 'compare_screen.dart';
import 'cook_screen.dart';
import 'editor_screen.dart';
import 'history_screen.dart';
import 'ideas_screen.dart';
import 'import_screen.dart';
import 'home_screen.dart';
import 'meal_plan_screen.dart';
import 'plan_editor_screen.dart';
import 'recipe_detail_screen.dart';
import 'settings_screen.dart';
import 'tags_screen.dart';

int _id(GoRouterState s, [String name = 'id']) =>
    int.parse(s.pathParameters[name]!);

GoRouter buildRouter() => GoRouter(
  routes: [
    GoRoute(path: '/', builder: (c, s) => const HomeScreen()),
    GoRoute(
      path: '/import',
      builder: (c, s) {
        int? q(String k) => int.tryParse(s.uri.queryParameters[k] ?? '');
        return ImportScreen(recipeId: q('into'), branchId: q('branch'));
      },
    ),
    GoRoute(
      path: '/settings',
      builder: (c, s) => const SettingsScreen(),
      routes: [
        GoRoute(path: 'tags', builder: (c, s) => const ManageTagsScreen()),
      ],
    ),
    GoRoute(
      path: '/new',
      builder: (c, s) => EditorScreen(
        newName: s.uri.queryParameters['name'] ?? 'New recipe',
        fromIdeaId: int.tryParse(s.uri.queryParameters['idea'] ?? ''),
      ),
    ),
    GoRoute(
      path: '/ideas',
      builder: (c, s) => const IdeasScreen(),
      routes: [
        GoRoute(
          path: 'new',
          builder: (c, s) => IdeaEditScreen(shared: s.extra as SharedIdea?),
        ),
        GoRoute(
          path: ':id',
          builder: (c, s) => IdeaEditScreen(ideaId: _id(s)),
        ),
      ],
    ),
    GoRoute(
      path: '/plan',
      builder: (c, s) => const MealPlanScreen(),
      routes: [
        GoRoute(path: 'new', builder: (c, s) => const PlanEditorScreen()),
        GoRoute(
          path: 'edit/:id',
          builder: (c, s) => PlanEditorScreen(planId: _id(s)),
        ),
      ],
    ),
    GoRoute(
      path: '/recipe/:id',
      builder: (c, s) => RecipeDetailScreen(recipeId: _id(s)),
      routes: [
        GoRoute(
          path: 'cook',
          builder: (c, s) => CookScreen(recipeId: _id(s)),
        ),
        GoRoute(
          path: 'edit',
          builder: (c, s) => EditorScreen(recipeId: _id(s)),
        ),
        GoRoute(
          path: 'history',
          builder: (c, s) => HistoryScreen(recipeId: _id(s)),
        ),
        GoRoute(
          path: 'bakes',
          builder: (c, s) => BakeLogScreen(recipeId: _id(s)),
        ),
        GoRoute(
          path: 'accept',
          builder: (c, s) => AcceptUpdateScreen(recipeId: _id(s)),
        ),
        GoRoute(
          path: 'preview/:own/:base',
          builder: (c, s) => PreviewScreen(
            recipeId: _id(s),
            ownVersionId: _id(s, 'own'),
            baseVersionId: _id(s, 'base'),
          ),
        ),
      ],
    ),
    GoRoute(
      path: '/version/:id',
      builder: (c, s) => VersionScreen(versionId: _id(s)),
    ),
    GoRoute(
      path: '/bake/:id',
      builder: (c, s) => BakeSnapshotScreen(bakeId: _id(s)),
    ),
    GoRoute(
      path: '/compare',
      builder: (c, s) => CompareScreen(
        a: s.uri.queryParameters['a']!,
        b: s.uri.queryParameters['b']!,
      ),
    ),
  ],
);
