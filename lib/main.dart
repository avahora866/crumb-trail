import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'data/database.dart';
import 'state/providers.dart';
import 'ui/router.dart';
import 'ui/meal_alerts_host.dart';
import 'ui/share_receiver.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final docs = await getApplicationDocumentsDirectory();
  final paths = AppPaths(
    docsDir: docs,
    dbPath: p.join(docs.path, 'crumb_trail.sqlite'),
  );
  final router = buildRouter();
  runApp(
    ProviderScope(
      overrides: [
        appPathsProvider.overrideWithValue(paths),
        databaseOpenerProvider.overrideWithValue(
          () => AppDatabase(
            driftDatabase(
              name: 'crumb_trail',
              native: DriftNativeOptions(
                databasePath: () async => paths.dbPath,
              ),
            ),
          ),
        ),
      ],
      child: CrumbTrailApp(router: router),
    ),
  );
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => ShareReceiver(router).start(),
  );
}

class CrumbTrailApp extends StatelessWidget {
  const CrumbTrailApp({super.key, required this.router});
  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF8D5524); // brownie
    final app = MaterialApp.router(
      title: 'Crumb Trail',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      // Android draws the app behind the system navigation bar (edge to
      // edge). Keep every screen above it so bottom buttons stay tappable.
      builder: (context, child) => ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: SafeArea(top: false, child: child ?? const SizedBox.shrink()),
      ),
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: seed)),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
      ),
    );
    return MealAlertsHost(router: router, child: app);
  }
}
