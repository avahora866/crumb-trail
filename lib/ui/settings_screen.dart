import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../backup/backup_service.dart';
import '../state/meal_alerts.dart';
import '../state/providers.dart';
import '../state/settings.dart';
import 'format.dart';
import 'widgets.dart';

/// Export backup, import backup, default unit display.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  var _busy = false;

  /// Notifications may have been allowed in the phone's settings meanwhile.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(mealAlertsAllowedProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: AsyncBody(
        value: settings,
        builder: (s) => ListView(
          children: [
            const ListTile(title: Text('Units')),
            RadioGroup<UnitSystem>(
              groupValue: s.unitSystem,
              onChanged: (u) => ref
                  .read(settingsProvider.notifier)
                  .change((x) => x.copyWith(unitSystem: u)),
              child: const Column(
                children: [
                  RadioListTile(
                    value: UnitSystem.metric,
                    title: Text('Metric (g, ml)'),
                  ),
                  RadioListTile(
                    value: UnitSystem.imperial,
                    title: Text('Imperial display (oz, fl oz)'),
                    subtitle: Text(
                      'Amounts are still stored in grams and millilitres.',
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            const ListTile(title: Text('Recipes')),
            ListTile(
              leading: const Icon(Icons.sell_outlined),
              title: const Text('Manage tags'),
              subtitle: const Text(
                'Coffee, pasta, rice… shown on the home screen',
              ),
              onTap: () => context.push('/settings/tags'),
            ),
            const Divider(),
            const ListTile(title: Text('Meal plan')),
            ..._planAlertTiles(context, s),
            const Divider(),
            const ListTile(title: Text('Backup')),
            ListTile(
              leading: const Icon(Icons.upload_file),
              title: const Text('Export backup'),
              subtitle: Text(
                s.lastExportAt == null
                    ? 'Never exported'
                    : 'Last export: ${formatDateTime(s.lastExportAt!.millisecondsSinceEpoch)}',
              ),
              enabled: !_busy,
              onTap: _export,
            ),
            ListTile(
              leading: const Icon(Icons.download),
              title: const Text('Import backup'),
              subtitle: const Text(
                'Replaces all recipes, versions and bakes on this phone',
              ),
              enabled: !_busy,
              onTap: _import,
            ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Android Auto Backup also saves the recipe database to your Google account '
                '(up to 25 MB, no photos). Export a zip for a complete copy.',
              ),
            ),
            if (_busy) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }

  List<Widget> _planAlertTiles(BuildContext context, AppSettings s) {
    final change = ref.read(settingsProvider.notifier).change;
    final allowed = ref.watch(mealAlertsAllowedProvider).value ?? true;
    final time = TimeOfDay(
      hour: s.planAlertMinutes ~/ 60,
      minute: s.planAlertMinutes % 60,
    );
    return [
      SwitchListTile(
        secondary: const Icon(Icons.notifications_outlined),
        title: const Text('Daily meal plan'),
        subtitle: const Text('A notification with what to make and eat today'),
        value: s.planAlerts,
        onChanged: (on) async {
          await change((x) => x.copyWith(planAlerts: on));
          if (on) await _allowAlerts(orOpenSettings: false);
        },
      ),
      if (s.planAlerts)
        ListTile(
          leading: const Icon(Icons.schedule),
          title: const Text('Time'),
          trailing: Text(
            time.format(context),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          onTap: () async {
            final t = await showTimePicker(context: context, initialTime: time);
            if (t == null) return;
            await change(
              (x) => x.copyWith(planAlertMinutes: t.hour * 60 + t.minute),
            );
          },
        ),
      if (s.planAlerts && !allowed)
        ListTile(
          leading: Icon(
            Icons.notifications_off_outlined,
            color: Theme.of(context).colorScheme.error,
          ),
          title: const Text('Notifications are not allowed'),
          subtitle: const Text('Tap to allow them'),
          onTap: () => _allowAlerts(orOpenSettings: true),
        ),
    ];
  }

  /// Asks for permission. Android stops asking once refused, so
  /// [orOpenSettings] then goes to the phone's settings.
  Future<void> _allowAlerts({required bool orOpenSettings}) async {
    final alerts = ref.read(mealAlertsProvider);
    final ok = await alerts.requestPermission();
    if (!ok && orOpenSettings) await alerts.openSettings();
    if (mounted) ref.invalidate(mealAlertsAllowedProvider);
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final paths = ref.read(appPathsProvider);
      final db = ref.read(databaseProvider);
      final cache = await BackupService.freshShareDir(paths.docsDir);
      final file = await BackupService.export(
        db: db,
        docsDir: paths.docsDir,
        outDir: cache,
      );
      final result = await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], subject: 'Crumb Trail backup'),
      );
      if (result.status != ShareResultStatus.dismissed) {
        await ref
            .read(settingsProvider.notifier)
            .change((s) => s.copyWith(lastExportAt: DateTime.now()));
      }
      if (mounted) showMessage(context, 'Backup created');
    } catch (e) {
      if (mounted) showMessage(context, 'Export failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty || !mounted) return;
    setState(() => _busy = true);
    try {
      final paths = ref.read(appPathsProvider);
      final bytes = await files.first.xFile.readAsBytes();
      final unpacked = await BackupService.unpack(bytes, paths.docsDir);
      if (!mounted) return;
      final ok = await confirm(
        context,
        title: 'Replace everything?',
        body:
            'All recipes, versions and bakes on this phone are replaced by the backup.',
        action: 'Replace',
      );
      if (!ok) {
        await unpacked.delete(recursive: true);
        return;
      }
      await ref
          .read(databaseProvider.notifier)
          .reopen(
            () => BackupService.install(
              unpacked: unpacked,
              liveDbPath: paths.dbPath,
              docsDir: paths.docsDir,
            ),
          );
      if (mounted) showMessage(context, 'Backup imported');
    } on BackupException catch (e) {
      if (mounted) showMessage(context, e.message);
    } catch (e) {
      if (mounted) showMessage(context, 'Import failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
