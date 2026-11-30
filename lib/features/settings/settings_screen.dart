import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/groove.dart';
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
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 48),
            children: [
              FocusTraversalOrder(
                order: NumericFocusOrder(0),
                child: const ScreenHeader(
                  title: 'Settings',
                  subtitle: 'Make Groovy feel like yours.',
                  padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
                ),
              ),
              const _SectionLabel('Appearance'),
              FocusTraversalOrder(
                order: NumericFocusOrder(1),
                child: _Group(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.palette_outlined),
                      title: const Text('Theme & personalization'),
                      subtitle: Text(
                        '${_themeLabel(settings.value.theme)} · ${accents[settings.value.accentIndex.clamp(0, accents.length - 1)].name}',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ThemeScreen()),
                      ),
                    ),
                  ],
                ),
              ),
              const _SectionLabel('Playback'),
              FocusTraversalOrder(
                order: NumericFocusOrder(2),
                child: _Group(
                  children: [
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
                      subtitle: Text(
                        '${(settings.value.speed * 100).round()}%',
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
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
                  ],
                ),
              ),
              const _SectionLabel('Library'),
              FocusTraversalOrder(
                order: NumericFocusOrder(3),
                child: _Group(
                  children: [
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
                      subtitle: const Text(
                        'Duplicates, missing files and storage',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const LibraryManagementScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const _SectionLabel('Privacy & data'),
              FocusTraversalOrder(
                order: NumericFocusOrder(4),
                child: _Group(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.cloud_upload_outlined),
                      title: const Text('Back up data'),
                      subtitle: const Text(
                        'Playlists, favorites, ratings, history and settings',
                      ),
                      onTap: () async {
                        try {
                          final data = await services.backup.exportJson();
                          final date = DateTime.now()
                              .toIso8601String()
                              .substring(0, 10);
                          final path = await FilePicker.saveFile(
                            fileName: 'groovy-backup-$date.json',
                            bytes: utf8.encode(data),
                            mimeType: 'application/json',
                          );
                          if (context.mounted) {
                            showGroovySnackBar(
                              context,
                              path == null
                                  ? 'Backup cancelled'
                                  : 'Backup saved',
                            );
                          }
                        } catch (error) {
                          if (context.mounted) {
                            showGroovySnackBar(
                              context,
                              'Backup failed: $error',
                            );
                          }
                        }
                      },
                    ),
                    ListTile(
                      leading: const Icon(
                        Icons.settings_backup_restore_rounded,
                      ),
                      title: const Text('Restore backup'),
                      subtitle: const Text(
                        'Merge a Groovy backup without deleting existing data',
                      ),
                      onTap: () async {
                        try {
                          final files = await FilePicker.pickFiles(
                            type: FileType.custom,
                            allowedExtensions: ['json'],
                          );
                          if (files.isEmpty) return;
                          final raw = utf8.decode(
                            await files.first.readAsBytes(),
                          );
                          if (!context.mounted) return;
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Restore this backup?'),
                              content: const Text(
                                'Favorites, ratings, play counts and settings will be '
                                'updated on matching tracks. Playlists are added, '
                                'history is merged and the saved queue is loaded. '
                                'Nothing is deleted.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Restore'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true) return;
                          final report = await services.backup.restoreJson(raw);
                          if (context.mounted) {
                            showGroovySnackBar(
                              context,
                              'Restored ${report.playlistsAdded} playlists and '
                              '${report.historyAdded} history entries',
                            );
                          }
                        } catch (error) {
                          if (context.mounted) {
                            showGroovySnackBar(
                              context,
                              'Restore failed: $error',
                            );
                          }
                        }
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.history_toggle_off_rounded),
                      title: const Text('Clear listening history'),
                      subtitle: const Text(
                        'Removes play counts and statistics only',
                      ),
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
                            showGroovySnackBar(
                              context,
                              'Listening history cleared',
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
              const _SectionLabel('About'),
              FocusTraversalOrder(
                order: NumericFocusOrder(5),
                child: _Group(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.info_outline_rounded),
                      title: const Text('About Groovy'),
                      subtitle: const Text('Local music, beautifully played'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AboutScreen()),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.description_outlined),
                      title: const Text('Open source licenses'),
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: 'Groovy',
                        applicationVersion: '3.1.0',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FocusTraversalOrder(
                order: NumericFocusOrder(6),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GrooveMark(
                        size: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Groovy 3.1.0 · Offline by design',
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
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

/// Grouped card that replaces the old flat settings list. Related controls sit
/// together with a single hairline border and inset dividers.
class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: scheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.55),
            width: 0.5,
          ),
        ),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, indent: 56, endIndent: 12),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return GrooveKicker(
      title,
      padding: const EdgeInsets.fromLTRB(22, 26, 20, 10),
    );
  }
}
