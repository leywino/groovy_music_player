import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../player/player_scaffold.dart';
import '../player/track_actions.dart';
import '../playlists/add_to_playlist_sheet.dart';

class AlbumDetailScreen extends ConsumerWidget {
  const AlbumDetailScreen({super.key, required this.albumKey});
  final String albumKey;

  Future<void> _play(
    WidgetRef ref,
    List<Track> tracks, {
    bool shuffle = false,
  }) async {
    if (tracks.isEmpty) return;
    final service = ref.read(playbackProvider);
    if (shuffle && !service.shuffle) await service.toggleShuffle();
    if (!shuffle && service.shuffle) await service.toggleShuffle();
    await service.setQueue(
      tracks,
      startIndex: shuffle ? Random().nextInt(tracks.length) : 0,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(libraryRepositoryProvider);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return PlayerScaffold(
      body: StreamBuilder<List<Track>>(
        stream: repository.watchTracksForAlbum(albumKey),
        builder: (context, tracksSnapshot) {
          final tracks = tracksSnapshot.data ?? const <Track>[];
          return FutureBuilder<Album?>(
            future: repository.album(albumKey),
            builder: (context, albumSnapshot) {
              final album = albumSnapshot.data;
              final artworkKey =
                  album?.artworkKey ??
                  (tracks.isNotEmpty ? tracks.first.artworkKey : null);
              final duration = tracks.fold<Duration>(
                Duration.zero,
                (sum, t) => sum + t.duration,
              );
              return CustomScrollView(
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    expandedHeight: 380,
                    backgroundColor: scheme.surface,
                    leading: IconButton(
                      onPressed: () => Navigator.maybePop(context),
                      tooltip: 'Back',
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    flexibleSpace: FlexibleSpaceBar(
                      background: ArtworkBackdrop(
                        artworkKey: artworkKey,
                        child: SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 48, 24, 20),
                            child: Column(
                              children: [
                                Expanded(
                                  child: Center(
                                    child: ArtworkView(
                                      artworkKey: artworkKey,
                                      size: 218,
                                      radius: 22,
                                      heroTag: 'album-$albumKey',
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  album?.displayTitle ??
                                      (tracks.isNotEmpty
                                          ? tracks.first.displayAlbum
                                          : 'Album'),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.headlineMedium,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  [
                                    if (album != null &&
                                        album.albumArtist.isNotEmpty)
                                      album.albumArtist,
                                    if (album != null && album.year > 0)
                                      '${album.year}',
                                    plural(tracks.length, 'track'),
                                    formatTotalDuration(duration),
                                  ].join(' · '),
                                  style: text.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: tracks.isEmpty
                                          ? null
                                          : () => _play(ref, tracks),
                                      icon: const Icon(
                                        Icons.play_arrow_rounded,
                                      ),
                                      label: const Text('Play'),
                                    ),
                                    const SizedBox(width: 10),
                                    OutlinedButton.icon(
                                      onPressed: tracks.isEmpty
                                          ? null
                                          : () => _play(
                                              ref,
                                              tracks,
                                              shuffle: true,
                                            ),
                                      icon: const Icon(
                                        Icons.shuffle_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Shuffle'),
                                    ),
                                    const SizedBox(width: 6),
                                    IconButton(
                                      tooltip: 'More',
                                      onPressed: tracks.isEmpty
                                          ? null
                                          : () => _albumActions(
                                              context,
                                              ref,
                                              tracks,
                                            ),
                                      icon: const Icon(
                                        Icons.more_horiz_rounded,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (tracksSnapshot.hasError)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: ErrorState(
                        message: '${tracksSnapshot.error}',
                        onRetry: () {},
                      ),
                    )
                  else if (tracks.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: Icons.album_outlined,
                        title: 'Album is empty',
                        message:
                            'Tracks for this album are no longer available.',
                      ),
                    )
                  else
                    SliverList.builder(
                      itemCount: tracks.length,
                      itemBuilder: (context, i) {
                        final track = tracks[i];
                        return TrackTile(
                          track: track,
                          showArtwork: false,
                          showIndex: true,
                          index: track.trackNumber > 0
                              ? track.trackNumber
                              : i + 1,
                          subtitle: track.artist,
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
                        );
                      },
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 40)),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _albumActions(
    BuildContext context,
    WidgetRef ref,
    List<Track> tracks,
  ) async {
    await showGroovySheet(
      context,
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.queue_play_next_rounded),
            title: const Text('Play next'),
            onTap: () async {
              await ref.read(playbackProvider).addManyToQueue(tracks);
              if (sheetContext.mounted) Navigator.pop(sheetContext);
            },
          ),
          ListTile(
            leading: const Icon(Icons.playlist_add_rounded),
            title: const Text('Add album to playlist'),
            onTap: () async {
              Navigator.pop(sheetContext);
              await showAddToPlaylist(
                context,
                ref,
                tracks.map((t) => t.id).toList(),
              );
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
