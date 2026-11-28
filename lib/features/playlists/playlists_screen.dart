import 'dart:convert';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/common.dart';
import '../../domain/m3u.dart';
import '../../domain/models.dart';
import '../library/tracks_screen.dart';
import '../player/player_scaffold.dart';
import '../player/track_actions.dart';

class PlaylistsScreen extends ConsumerWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistsProvider);
    return PlayerScaffold(
      appBar: AppBar(
        title: const Text('Playlists'),
        actions: [
          IconButton(
            tooltip: 'Import playlist',
            onPressed: () => _importPlaylist(context, ref),
            icon: const Icon(Icons.file_download_outlined),
          ),
          IconButton(
            tooltip: 'New smart playlist',
            onPressed: () async {
              final created = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => const SmartPlaylistEditorScreen(),
                ),
              );
              if (created == true && context.mounted) {
                showGroovySnackBar(context, 'Smart playlist created');
              }
            },
            icon: const Icon(Icons.auto_awesome_rounded),
          ),
          IconButton(
            tooltip: 'New playlist',
            onPressed: () => _createPlaylist(context, ref),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: playlists.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(message: '$e'),
        data: (items) => items.isEmpty
            ? EmptyState(
                icon: Icons.queue_music_rounded,
                title: 'Playlists',
                message: 'Build collections of tracks that matter to you.',
                action: FilledButton(
                  onPressed: () => _createPlaylist(context, ref),
                  child: const Text('Create playlist'),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.only(bottom: 40),
                itemCount: items.length,
                itemBuilder: (context, i) => _PlaylistTile(playlist: items[i]),
              ),
      ),
    );
  }

  static Future<void> _createPlaylist(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New playlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Playlist name'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty) return;
    final repo = ref.read(playlistRepositoryProvider);
    final id = await repo.create(name: name.trim());
    if (context.mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PlaylistDetailScreen(playlistId: id)),
      );
    }
  }

  static Future<void> _importPlaylist(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['m3u', 'm3u8'],
    );
    if (files.isEmpty) return;
    try {
      final file = files.first;
      final text = utf8.decode(await file.readAsBytes(), allowMalformed: true);
      final entries = parseM3u(text);
      final library = await ref.read(libraryRepositoryProvider).allTracks();
      final ids = resolveM3uTrackIds(entries, library);
      if (!context.mounted) return;
      if (ids.isEmpty) {
        showGroovySnackBar(
          context,
          entries.isEmpty
              ? 'That playlist contains no track paths'
              : 'No tracks from that playlist are in your library',
        );
        return;
      }
      final fallback = file.name.replaceFirst(
        RegExp(r'\.m3u8?$', caseSensitive: false),
        '',
      );
      final repo = ref.read(playlistRepositoryProvider);
      final id = await repo.create(
        name: fallback.trim().isEmpty ? 'Imported playlist' : fallback.trim(),
      );
      await repo.addTracks(id, ids);
      if (!context.mounted) return;
      showGroovySnackBar(
        context,
        'Imported ${ids.length} of ${entries.length} tracks',
      );
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => PlaylistDetailScreen(playlistId: id)),
      );
    } catch (_) {
      if (context.mounted) {
        showGroovySnackBar(context, 'Could not read that playlist file');
      }
    }
  }
}

class _PlaylistTile extends ConsumerWidget {
  const _PlaylistTile({required this.playlist});
  final Playlist playlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: ArtworkView(
        artworkKey: playlist.artworkKey,
        size: 54,
        radius: 12,
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              playlist.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (playlist.isSmart) ...[
            const SizedBox(width: 6),
            Icon(
              Icons.auto_awesome_rounded,
              size: 15,
              color: Theme.of(context).colorScheme.primary,
            ),
          ],
        ],
      ),
      subtitle: Text(
        playlist.isSmart
            ? 'Smart playlist · ${plural(playlist.rules?.rules.length ?? 0, 'rule')}'
            : plural(playlist.trackCount, 'track'),
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PlaylistDetailScreen(playlistId: playlist.id),
        ),
      ),
      onLongPress: () => _showPlaylistActions(context, ref, playlist),
    );
  }

  void _showPlaylistActions(
    BuildContext context,
    WidgetRef ref,
    Playlist playlist,
  ) {
    showGroovySheet(
      context,
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Rename'),
            onTap: () async {
              Navigator.pop(sheetContext);
              final controller = TextEditingController(text: playlist.name);
              final name = await showDialog<String>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Rename playlist'),
                  content: TextField(controller: controller, autofocus: true),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, controller.text),
                      child: const Text('Save'),
                    ),
                  ],
                ),
              );
              controller.dispose();
              if (name != null && name.trim().isNotEmpty) {
                await ref
                    .read(playlistRepositoryProvider)
                    .rename(playlist.id, name);
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded),
            title: const Text('Delete playlist'),
            onTap: () async {
              Navigator.pop(sheetContext);
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text('Delete "${playlist.name}"?'),
                  content: const Text('The tracks themselves are not deleted.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await ref.read(playlistRepositoryProvider).delete(playlist.id);
              }
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class PlaylistDetailScreen extends ConsumerStatefulWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});
  final int playlistId;

  @override
  ConsumerState<PlaylistDetailScreen> createState() =>
      _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends ConsumerState<PlaylistDetailScreen> {
  List<Track>? _smartTracks;
  bool _loadingSmart = false;

  Future<void> _loadSmart(SmartRules rules) async {
    setState(() => _loadingSmart = true);
    final tracks = await ref
        .read(libraryRepositoryProvider)
        .smartPlaylist(rules);
    if (mounted) {
      setState(() {
        _smartTracks = tracks;
        _loadingSmart = false;
      });
    }
  }

  Future<void> _exportPlaylist(Playlist playlist) async {
    final tracks = playlist.isSmart
        ? (_smartTracks ??
              await ref
                  .read(libraryRepositoryProvider)
                  .smartPlaylist(playlist.rules ?? SmartRules.empty))
        : await ref.read(playlistRepositoryProvider).tracks(playlist.id);
    if (!mounted) return;
    if (tracks.isEmpty) {
      showGroovySnackBar(context, 'There are no tracks to export');
      return;
    }
    final safeName = playlist.name
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '-')
        .trim();
    try {
      final uri = await FilePicker.saveFile(
        fileName: '${safeName.isEmpty ? 'playlist' : safeName}.m3u8',
        bytes: utf8.encode(encodeM3u(tracks)),
        mimeType: 'audio/x-mpegurl',
        dialogTitle: 'Export playlist',
      );
      if (uri != null && mounted) {
        showGroovySnackBar(context, 'Playlist exported');
      }
    } catch (_) {
      if (mounted) showGroovySnackBar(context, 'Could not export playlist');
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(playlistRepositoryProvider);
    return FutureBuilder<Playlist?>(
      future: repo.byId(widget.playlistId),
      builder: (context, snapshot) {
        final playlist = snapshot.data;
        if (playlist == null) {
          return PlayerScaffold(
            appBar: AppBar(),
            body: snapshot.connectionState == ConnectionState.waiting
                ? const Center(child: CircularProgressIndicator())
                : const EmptyState(
                    icon: Icons.queue_music_rounded,
                    title: 'Playlist not found',
                    message: 'It may have been deleted.',
                  ),
          );
        }
        if (playlist.isSmart && (_smartTracks == null || !_loadingSmart)) {
          if (_smartTracks == null) {
            _loadSmart(playlist.rules ?? SmartRules.empty);
          }
        }
        return PlayerScaffold(
          appBar: AppBar(
            title: Text(playlist.name),
            actions: [
              if (playlist.isSmart)
                IconButton(
                  tooltip: 'Edit smart rules',
                  onPressed: () async {
                    final saved = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) =>
                            SmartPlaylistEditorScreen(playlist: playlist),
                      ),
                    );
                    if (saved == true) {
                      setState(() => _smartTracks = null);
                    }
                  },
                  icon: const Icon(Icons.tune_rounded),
                ),
              if (!playlist.isSmart)
                IconButton(
                  tooltip: 'Add tracks',
                  onPressed: () => _showAddTracks(context, playlist),
                  icon: const Icon(Icons.add_rounded),
                ),
              IconButton(
                tooltip: 'Export playlist',
                onPressed: () => _exportPlaylist(playlist),
                icon: const Icon(Icons.ios_share_rounded),
              ),
            ],
          ),
          body: playlist.isSmart ? _smartBody(playlist) : _normalBody(playlist),
        );
      },
    );
  }

  Widget _smartBody(Playlist playlist) {
    final tracks = _smartTracks;
    if (tracks == null || _loadingSmart) {
      return const Center(child: CircularProgressIndicator());
    }
    return CollectionTracksScreen(
      title: playlist.name,
      tracks: tracks,
      subtitle:
          'Smart · ${playlist.rules?.rules.length ?? 0} rules · ${tracks.length} matches',
      emptyMessage: 'No tracks match these rules yet.',
    );
  }

  Widget _normalBody(Playlist playlist) {
    final repo = ref.watch(playlistRepositoryProvider);
    return StreamBuilder<int>(
      stream: repo.watchMissingCount(playlist.id),
      builder: (context, missingSnapshot) {
        final missing = missingSnapshot.data ?? 0;
        return StreamBuilder<List<Track>>(
          stream: repo.watchTracks(playlist.id),
          builder: (context, snapshot) {
            final tracks = snapshot.data ?? const <Track>[];
            if (tracks.isEmpty && missing == 0) {
              return EmptyState(
                icon: Icons.music_note_rounded,
                title: 'This playlist is empty',
                message: 'Add songs to start building this collection.',
                action: FilledButton.icon(
                  onPressed: () => _showAddTracks(context, playlist),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add songs'),
                ),
              );
            }
            if (tracks.isEmpty) {
              return EmptyState(
                icon: Icons.folder_off_rounded,
                title: plural(missing, 'unavailable track'),
                message: 'The files were moved or deleted. Remove the stale entries to clean up this playlist.',
                action: FilledButton.icon(
                  onPressed: () => _removeMissing(playlist),
                  icon: const Icon(Icons.cleaning_services_rounded),
                  label: const Text('Remove unavailable'),
                ),
              );
            }
            return Column(
              children: [
                if (missing > 0) _missingBanner(playlist, missing),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${tracks.length} tracks · ${formatTotalDuration(tracks.fold<Duration>(Duration.zero, (s, t) => s + t.duration))}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      IconButton.filled(
                        tooltip: 'Play',
                        onPressed: () =>
                            ref.read(playbackProvider).setQueue(tracks),
                        icon: const Icon(Icons.play_arrow_rounded),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Shuffle',
                        onPressed: () async {
                          final service = ref.read(playbackProvider);
                          if (!service.shuffle) await service.toggleShuffle();
                          await service.setQueue(
                            tracks,
                            startIndex: Random().nextInt(tracks.length),
                          );
                        },
                        icon: const Icon(Icons.shuffle_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ReorderableListView.builder(
                    padding: const EdgeInsets.only(bottom: 32),
                    buildDefaultDragHandles: false,
                    itemCount: tracks.length,
                    onReorderItem: (oldIndex, newIndex) {
                      final ids = tracks.map((t) => t.id).toList();
                      final moving = ids.removeAt(oldIndex);
                      ids.insert(newIndex, moving);
                      repo.reorderByTrackIds(playlist.id, ids);
                    },
                    itemBuilder: (context, i) {
                      final track = tracks[i];
                      return Material(
                        key: ValueKey(track.id),
                        color: Colors.transparent,
                        child: TrackTile(
                          track: track,
                          subtitle: track.displayArtist,
                          onTap: () => ref
                              .read(playbackProvider)
                              .playTrack(track, context: tracks, startIndex: i),
                          onMore: () => showTrackActions(
                            context,
                            ref,
                            track,
                            contextTracks: tracks,
                            index: i,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _missingBanner(Playlist playlist, int missing) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 4),
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            Icons.folder_off_rounded,
            size: 20,
            color: Theme.of(context).colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              plural(missing, 'unavailable track'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
            ),
          ),
          TextButton(
            onPressed: () => _removeMissing(playlist),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  Future<void> _removeMissing(Playlist playlist) async {
    final removed = await ref
        .read(playlistRepositoryProvider)
        .removeMissing(playlist.id);
    if (!mounted) return;
    showGroovySnackBar(
      context,
      removed == 0
          ? 'No unavailable tracks'
          : 'Removed $removed unavailable ${plural(removed, 'track')}',
    );
  }

  void _showAddTracks(BuildContext context, Playlist playlist) {
    showGroovySheet(
      context,
      builder: (_) => _TrackPickerSheet(playlistId: playlist.id),
    );
  }
}

class _TrackPickerSheet extends ConsumerStatefulWidget {
  const _TrackPickerSheet({required this.playlistId});
  final int playlistId;

  @override
  ConsumerState<_TrackPickerSheet> createState() => _TrackPickerSheetState();
}

class _TrackPickerSheetState extends ConsumerState<_TrackPickerSheet> {
  String _query = '';
  final _added = <int>{};

  @override
  Widget build(BuildContext context) {
    final tracks = ref.watch(tracksProvider).value ?? const <Track>[];
    final filtered = _query.isEmpty
        ? tracks
        : tracks
              .where(
                (t) =>
                    t.title.toLowerCase().contains(_query.toLowerCase()) ||
                    t.artist.toLowerCase().contains(_query.toLowerCase()),
              )
              .toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetHeading(title: 'Add songs'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search your library',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        const SizedBox(height: 8),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: filtered.length,
            itemBuilder: (context, i) {
              final track = filtered[i];
              final added = _added.contains(track.id);
              return ListTile(
                leading: ArtworkView(
                  artworkKey: track.artworkKey,
                  size: 40,
                  radius: 9,
                ),
                title: Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  track.displayArtist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Icon(
                  added ? Icons.check_rounded : Icons.add_rounded,
                  color: added ? Theme.of(context).colorScheme.primary : null,
                ),
                onTap: added
                    ? null
                    : () async {
                        await ref.read(playlistRepositoryProvider).addTracks(
                          widget.playlistId,
                          [track.id],
                        );
                        if (mounted) setState(() => _added.add(track.id));
                      },
              );
            },
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class SmartPlaylistEditorScreen extends ConsumerStatefulWidget {
  const SmartPlaylistEditorScreen({super.key, this.playlist});
  final Playlist? playlist;

  @override
  ConsumerState<SmartPlaylistEditorScreen> createState() =>
      _SmartPlaylistEditorScreenState();
}

class _SmartPlaylistEditorScreenState
    extends ConsumerState<SmartPlaylistEditorScreen> {
  late final TextEditingController _name = TextEditingController(
    text: widget.playlist?.name ?? 'Smart playlist',
  );
  late final List<SmartRule> _rules = [
    ...(widget.playlist?.rules?.rules ??
        [const SmartRule(SmartField.playCount, SmartOperator.atLeast, '1')]),
  ];
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.playlist == null ? 'Smart playlist' : 'Edit smart playlist',
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Playlist name'),
          ),
          const SizedBox(height: 24),
          Text(
            'MATCH ALL OF THESE RULES',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 1.2,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < _rules.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _RuleEditor(
                key: ValueKey(i),
                rule: _rules[i],
                onChanged: (rule) => setState(() => _rules[i] = rule),
                onRemove: _rules.length == 1
                    ? null
                    : () => setState(() => _rules.removeAt(i)),
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => setState(
              () => _rules.add(
                const SmartRule(SmartField.favorite, SmartOperator.is_, 'true'),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add rule'),
          ),
          const SizedBox(height: 18),
          Text(
            'Smart playlists update automatically as your library and listening '
            'history change.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showGroovySnackBar(context, 'Give the playlist a name.');
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(playlistRepositoryProvider);
    final rules = SmartRules(List.of(_rules));
    if (widget.playlist == null) {
      await repo.create(name: name, smart: true, rules: rules);
    } else {
      await repo.rename(widget.playlist!.id, name);
      await repo.updateSmartRules(widget.playlist!.id, rules);
    }
    setState(() => _saving = false);
    if (mounted) Navigator.pop(context, true);
  }
}

class _RuleEditor extends StatefulWidget {
  const _RuleEditor({
    super.key,
    required this.rule,
    required this.onChanged,
    this.onRemove,
  });

  final SmartRule rule;
  final ValueChanged<SmartRule> onChanged;
  final VoidCallback? onRemove;

  @override
  State<_RuleEditor> createState() => _RuleEditorState();
}

class _RuleEditorState extends State<_RuleEditor> {
  late final TextEditingController _value = TextEditingController(
    text: widget.rule.value,
  );

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rule = widget.rule;
    final needsNumber =
        rule.field == SmartField.playCount ||
        rule.field == SmartField.rating ||
        rule.field == SmartField.dateAdded ||
        rule.field == SmartField.lastPlayed;
    final isFavorite = rule.field == SmartField.favorite;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<SmartField>(
                    value: rule.field,
                    isExpanded: true,
                    items: [
                      for (final field in SmartField.values)
                        DropdownMenuItem(
                          value: field,
                          child: Text(field.label),
                        ),
                    ],
                    onChanged: (field) {
                      if (field == null) return;
                      widget.onChanged(
                        SmartRule(
                          field,
                          field == SmartField.favorite
                              ? SmartOperator.is_
                              : SmartOperator.contains,
                          field == SmartField.favorite ? 'true' : '',
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (widget.onRemove != null)
                IconButton(
                  tooltip: 'Remove rule',
                  onPressed: widget.onRemove,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<SmartOperator>(
                    value: rule.operator,
                    isExpanded: true,
                    items: [
                      for (final op in SmartOperator.values)
                        DropdownMenuItem(value: op, child: Text(op.label)),
                    ],
                    onChanged: (op) {
                      if (op == null) return;
                      widget.onChanged(SmartRule(rule.field, op, rule.value));
                    },
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: isFavorite
                    ? DropdownButton<String>(
                        value: rule.value == 'true' ? 'true' : 'false',
                        isExpanded: true,
                        items: const [
                          DropdownMenuItem(value: 'true', child: Text('Yes')),
                          DropdownMenuItem(value: 'false', child: Text('No')),
                        ],
                        onChanged: (value) => widget.onChanged(
                          SmartRule(rule.field, rule.operator, value ?? 'true'),
                        ),
                      )
                    : TextField(
                        controller: _value,
                        keyboardType: needsNumber
                            ? TextInputType.number
                            : TextInputType.text,
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: needsNumber ? 'Number' : 'Value',
                        ),
                        onChanged: (value) => widget.onChanged(
                          SmartRule(rule.field, rule.operator, value),
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
