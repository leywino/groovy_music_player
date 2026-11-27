import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../playback/audio_engine.dart';
import '../library/library_management_screen.dart';
import 'about_screen.dart';
import 'theme_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final services = ref.watch(servicesProvider);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 48),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text('Settings', style: text.displaySmall),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Text(
                'Make Groovy feel like yours.',
                style: text.bodySmall,
              ),
            ),
            _SectionLabel('APPEARANCE', scheme, text),
            ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: const Text('Theme & personalization'),
              subtitle: Text(
                '${_themeLabel(settings.value.theme)} · ${accents[settings.value.accentIndex.clamp(0, accents.length - 1)].name}',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const ThemeScreen())),
            ),
            _SectionLabel('PLAYBACK', scheme, text),
            SwitchListTile(
              secondary: const Icon(Icons.waves_rounded),
              title: const Text('Fade transitions'),
              subtitle: const Text(
                'Smooth volume fades when starting and pausing',
              ),
              value: settings.value.fadeTransitions,
              onChanged: settings.setFadeTransitions,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.graphic_eq_rounded),
              title: const Text('ReplayGain'),
              subtitle: const Text(
                'Apply track gain tags to keep loudness even',
              ),
              value: settings.value.replayGain,
              onChanged: settings.setReplayGain,
            ),
            ListTile(
              leading: const Icon(Icons.speed_rounded),
              title: const Text('Playback speed'),
              subtitle: Text('${(settings.value.speed * 100).round()}%'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Slider(
                value: settings.value.speed,
                min: 0.5,
                max: 2.0,
                divisions: 12,
                label: '${(settings.value.speed * 100).round()}%',
                onChanged: (value) {
                  settings.setSpeed(value);
                  services.playback.setSpeed(value);
                },
              ),
            ),
            _SectionLabel('LIBRARY', scheme, text),
            ListTile(
              leading: const Icon(Icons.radar_rounded),
              title: const Text('Scan library'),
              subtitle: Text(
                services.scan.running
                    ? 'Scanning…'
                    : 'Find new and changed music files',
              ),
              trailing: services.scan.running
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const LibraryManagementScreen(),
                ),
              ),
            ),
            if (services.canImportFiles)
              ListTile(
                leading: const Icon(Icons.file_download_outlined),
                title: const Text('Import music'),
                subtitle: const Text('Copy audio files into Groovy'),
                onTap: () async {
                  final imported = await services.importFiles();
                  if (imported > 0) await services.scan.run(full: true);
                  if (context.mounted) {
                    showGroovySnackBar(
                      context,
                      imported == 0
                          ? 'No files imported'
                          : 'Imported $imported files',
                    );
                  }
                },
              ),
            ListTile(
              leading: const Icon(Icons.tune_rounded),
              title: const Text('Manage library'),
              subtitle: const Text('Duplicates, missing files and storage'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const LibraryManagementScreen(),
                ),
              ),
            ),
            _SectionLabel('PRIVACY & DATA', scheme, text),
            ListTile(
              leading: const Icon(Icons.history_toggle_off_rounded),
              title: const Text('Clear listening history'),
              subtitle: const Text('Removes play counts and statistics only'),
              onTap: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Clear listening history?'),
                    content: const Text(
                      'Play counts, last-played dates and listening statistics '
                      'will be removed. Your music files stay untouched.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await services.history.clearAll();
                  if (context.mounted) {
                    showGroovySnackBar(context, 'Listening history cleared');
                  }
                }
              },
            ),
            ValueListenableBuilder<PlaybackSnapshot>(
              valueListenable: services.playback.snapshot,
              builder: (context, snap, _) => ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: const Text('Sleep timer'),
                subtitle: Text(
                  snap.sleepDeadline == null
                      ? 'Off'
                      : 'Active until ${TimeOfDay.fromDateTime(snap.sleepDeadline!).format(context)}',
                ),
                trailing: snap.sleepDeadline == null
                    ? null
                    : TextButton(
                        onPressed: services.playback.cancelSleepTimer,
                        child: const Text('Cancel'),
                      ),
              ),
            ),
            _SectionLabel('ABOUT', scheme, text),
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: const Text('About Groovy'),
              subtitle: const Text('Local music, beautifully played'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const AboutScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('Open source licenses'),
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Groovy',
                applicationVersion: '3.0.0',
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Text(
                'Groovy 3.0.0 · Offline by design',
                style: text.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _themeLabel(ThemePreference theme) => switch (theme) {
    ThemePreference.system => 'System theme',
    ThemePreference.dark => 'Dark theme',
    ThemePreference.light => 'Light theme',
  };
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.title, this.scheme, this.text);
  final String title;
  final ColorScheme scheme;
  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 8),
      child: Text(
        title,
        style: text.labelSmall?.copyWith(
          letterSpacing: 1.4,
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
