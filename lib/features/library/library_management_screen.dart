import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/common.dart';
import '../../data/library_repository.dart';
import '../../data/scan_service.dart';
import '../../domain/models.dart';

class LibraryManagementScreen extends ConsumerStatefulWidget {
  const LibraryManagementScreen({super.key});

  @override
  ConsumerState<LibraryManagementScreen> createState() =>
      _LibraryManagementScreenState();
}

class _LibraryManagementScreenState
    extends ConsumerState<LibraryManagementScreen> {
  Key _key = UniqueKey();

  Future<void> _scan(bool full) async {
    final services = ref.read(servicesProvider);
    final granted = await services.hasAudioPermission();
    if (!granted) await services.requestAudioPermission();
    await services.scan.run(full: full);
    if (!mounted) return;
    final report = services.scan.lastReport;
    showGroovySnackBar(
      context,
      services.scan.error != null
          ? 'Scan failed: ${services.scan.error}'
          : report?.summary ?? 'Scan finished',
    );
    setState(() => _key = UniqueKey());
  }

  Future<void> _addExcludedFolder() async {
    final services = ref.read(servicesProvider);
    final folders = await services.library.watchFolders().first;
    final excluded = services.settings.value.excludedFolders;
    final choices = folders
        .where((folder) => !excluded.contains(folder.path))
        .toList();
    if (!mounted) return;
    if (choices.isEmpty) {
      showGroovySnackBar(context, 'No folders available to exclude');
      return;
    }
    final selected = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Column(
          children: [
            const SheetHeading(title: 'Exclude a folder'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                'Tracks in this folder will be hidden on the next full scan. '
                'Your audio files are never deleted.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: choices.length,
                itemBuilder: (context, i) {
                  final folder = choices[i];
                  return ListTile(
                    leading: const Icon(Icons.folder_outlined),
                    title: Text(
                      folder.path,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text('${folder.count} tracks'),
                    onTap: () => Navigator.pop(context, folder.path),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (selected == null || !mounted) return;
    await services.settings.excludeFolder(selected);
    await _scan(true);
  }

  Future<void> _removeExcludedFolder(String path) async {
    final services = ref.read(servicesProvider);
    await services.settings.includeFolder(path);
    await _scan(true);
  }

  @override
  Widget build(BuildContext context) {
    final services = ref.watch(servicesProvider);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Manage library')),
      body: AnimatedBuilder(
        animation: Listenable.merge([services.scan, services.settings]),
        builder: (context, _) {
          final scanning = services.scan.running;
          final progress = services.scan.progress;
          return ListView(
            key: _key,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 48),
            children: [
              FutureBuilder(
                future: services.library.stats(),
                builder: (context, snapshot) {
                  final stats = snapshot.data;
                  return Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _Metric(
                                label: 'Tracks',
                                value: stats == null
                                    ? '—'
                                    : '${stats.trackCount}',
                              ),
                            ),
                            Expanded(
                              child: _Metric(
                                label: 'Albums',
                                value: stats == null
                                    ? '—'
                                    : '${stats.albumCount}',
                              ),
                            ),
                            Expanded(
                              child: _Metric(
                                label: 'Artists',
                                value: stats == null
                                    ? '—'
                                    : '${stats.artistCount}',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _Metric(
                                label: 'Library size',
                                value: stats == null
                                    ? '—'
                                    : formatBytes(stats.totalBytes),
                              ),
                            ),
                            Expanded(
                              child: _Metric(
                                label: 'Play time',
                                value: stats == null
                                    ? '—'
                                    : formatTotalDuration(stats.totalDuration),
                              ),
                            ),
                            Expanded(
                              child: _Metric(
                                label: 'Favorites',
                                value: stats == null
                                    ? '—'
                                    : '${stats.favoriteCount}',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              if (scanning) ...[
                Text(switch (progress?.phase) {
                  ScanPhase.discovering => 'Discovering music…',
                  ScanPhase.comparing => 'Comparing library…',
                  ScanPhase.metadata => 'Indexing metadata…',
                  ScanPhase.artwork => 'Extracting artwork…',
                  ScanPhase.finishing => 'Finishing up…',
                  null => 'Scanning…',
                }, style: text.titleSmall),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: progress?.fraction),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        progress == null
                            ? ''
                            : '${progress.processed}${progress.total > 0 ? ' / ${progress.total}' : ''}',
                        style: text.bodySmall,
                      ),
                    ),
                    TextButton(
                      onPressed: services.scan.cancel,
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ] else
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _scan(true),
                        icon: const Icon(Icons.radar_rounded, size: 18),
                        label: const Text('Full scan'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _scan(false),
                        icon: const Icon(Icons.sync_rounded, size: 18),
                        label: const Text('Quick scan'),
                      ),
                    ),
                  ],
                ),
              if (services.scan.lastReport != null && !scanning) ...[
                const SizedBox(height: 12),
                Text(
                  'Last scan: ${services.scan.lastReport!.summary} · ${services.scan.lastReport!.duration.inSeconds}s',
                  style: text.bodySmall,
                ),
              ],
              if (services.canImportFiles) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    final imported = await services.importFiles();
                    if (imported > 0) {
                      await services.scan.run(full: true);
                      setState(() => _key = UniqueKey());
                    }
                    if (context.mounted) {
                      showGroovySnackBar(
                        context,
                        imported == 0
                            ? 'No files imported'
                            : 'Imported $imported files',
                      );
                    }
                  },
                  icon: const Icon(Icons.file_download_outlined, size: 18),
                  label: const Text('Import music files'),
                ),
              ],
              const SizedBox(height: 28),
              Text('DUPLICATES', style: _label(scheme, text)),
              const SizedBox(height: 6),
              FutureBuilder<List<DuplicateGroup>>(
                future: services.library.duplicates(),
                builder: (context, snapshot) {
                  final groups = snapshot.data;
                  if (groups == null) {
                    return const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('Checking for duplicates…'),
                    );
                  }
                  if (groups.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No duplicate tracks found',
                        style: text.bodySmall,
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (final group in groups)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ExpansionTile(
                            shape: const Border(),
                            title: Text(
                              group.tracks.first.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${group.tracks.length} copies · ${group.tracks.first.displayArtist}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            children: [
                              for (final track in group.tracks)
                                ListTile(
                                  leading: ArtworkView(
                                    artworkKey: track.artworkKey,
                                    size: 36,
                                    radius: 8,
                                  ),
                                  title: Text(
                                    track.filePath.isEmpty
                                        ? track.path
                                        : track.filePath,
                                  ),
                                  dense: true,
                                ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  12,
                                ),
                                child: Text(
                                  'Removing duplicates only removes extra library entries; '
                                  'audio files are never deleted.',
                                  style: text.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                      TextButton.icon(
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Remove extra entries?'),
                              content: const Text(
                                'One entry per duplicate group is kept. '
                                'Files on disk are not deleted.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Remove'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true) return;
                          for (final group in groups) {
                            for (final track in group.tracks.skip(1)) {
                              await services.library.deleteTrack(track.id);
                            }
                          }
                          setState(() => _key = UniqueKey());
                        },
                        icon: const Icon(Icons.cleaning_services_outlined),
                        label: const Text('Remove extra entries'),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'EXCLUDED FOLDERS',
                      style: _label(scheme, text),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: scanning ? null : _addExcludedFolder,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (services.settings.value.excludedFolders.isEmpty)
                Text(
                  'No excluded folders. Excluded folders stay on disk but are '
                  'hidden from the library.',
                  style: text.bodySmall,
                )
              else
                ...services.settings.value.excludedFolders.map(
                  (path) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.folder_off_outlined),
                    title: Text(
                      path,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: TextButton(
                      onPressed: scanning
                          ? null
                          : () => _removeExcludedFolder(path),
                      child: const Text('Include'),
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              Text('MISSING FILES', style: _label(scheme, text)),
              const SizedBox(height: 6),
              FutureBuilder(
                future: services.library.missingTracks(),
                builder: (context, snapshot) {
                  final missing = snapshot.data ?? const <Track>[];
                  return Row(
                    children: [
                      Expanded(
                        child: Text(
                          missing.isEmpty
                              ? 'No missing files'
                              : '${missing.length} entries point to files that no longer exist',
                          style: text.bodySmall,
                        ),
                      ),
                      if (missing.isNotEmpty)
                        TextButton(
                          onPressed: () async {
                            await services.library.removeMissing();
                            setState(() => _key = UniqueKey());
                          },
                          child: const Text('Remove'),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              Text(
                'Groovy never modifies or deletes your audio files while scanning. '
                'Tag edits are verified and rolled back on failure.',
                style: text.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }

  TextStyle? _label(ColorScheme scheme, TextTheme text) => text.labelSmall
      ?.copyWith(letterSpacing: 1.3, color: scheme.onSurfaceVariant);
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
