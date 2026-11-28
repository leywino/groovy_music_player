import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../player/player_scaffold.dart';
import '../player/track_actions.dart';

class ArtistDetailScreen extends ConsumerWidget {
  const ArtistDetailScreen({super.key, required this.artistKey});
  final String artistKey;

  Future<void> _play(
    WidgetRef ref,
    List<Track> tracks, {
    bool shuffle = false,
  }) async {
    if (tracks.isEmpty) return;
    final service = ref.read(playbackProvider);
    if (service.shuffle != shuffle) await service.toggleShuffle();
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
      body: FutureBuilder<Artist?>(
        future: repository.artist(artistKey),
        builder: (context, artistSnapshot) {
          final artist = artistSnapshot.data;
          return StreamBuilder<List<Track>>(
            stream: repository.watchTracksForArtist(artistKey),
            builder: (context, tracksSnapshot) {
              final tracks = tracksSnapshot.data ?? const <Track>[];
              final top = [...tracks]
                ..sort((a, b) => b.playCount.compareTo(a.playCount));
              final art =
                  artist?.artworkKey ??
                  (tracks.isNotEmpty ? tracks.first.artworkKey : null);
              return CustomScrollView(
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    expandedHeight: 300,
                    backgroundColor: scheme.surface,
                    leading: IconButton(
                      onPressed: () => Navigator.maybePop(context),
                      tooltip: 'Back',
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    flexibleSpace: FlexibleSpaceBar(
                      background: ArtworkBackdrop(
                        artworkKey: art,
                        child: SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 48, 24, 18),
                            child: Column(
                              children: [
                                const Spacer(),
                                ArtworkView(
                                  artworkKey: art,
                                  size: 126,
                                  radius: 63,
                                  heroTag: 'artist-$artistKey',
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  artist?.displayName ??
                                      (tracks.isNotEmpty
                                          ? tracks.first.displayArtist
                                          : 'Artist'),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: text.headlineMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  [
                                    plural(artist?.albumCount ?? 0, 'album'),
                                    plural(artist?.trackCount ?? 0, 'track'),
                                  ].join(' · '),
                                  style: text.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: tracks.isEmpty
                                  ? null
                                  : () => _play(ref, tracks, shuffle: true),
                              icon: const Icon(Icons.shuffle_rounded, size: 18),
                              label: const Text('Shuffle'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: tracks.isEmpty
                                  ? null
                                  : () => _play(ref, tracks),
                              icon: const Icon(
                                Icons.play_arrow_rounded,
                                size: 20,
                              ),
                              label: const Text('Play'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: StreamBuilder<List<Album>>(
                      stream: repository.watchAlbums(artistKey: artistKey),
                      builder: (context, albumsSnapshot) {
                        final albums = albumsSnapshot.data ?? const <Album>[];
                        if (albums.isEmpty) return const SizedBox.shrink();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionHeader(title: 'Albums'),
                            SizedBox(
                              height: 196,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.page,
                                ),
                                itemCount: albums.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 14),
                                itemBuilder: (context, i) => AlbumCard(
                                  album: albums[i],
                                  onTap: () => Navigator.of(context)
                                      .push(groovyAlbumRoute(albums[i].key)),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  if (top.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SectionHeader(title: 'Popular'),
                          for (var i = 0; i < min(5, top.length); i++)
                            TrackTile(
                              track: top[i],
                              showIndex: true,
                              index: i + 1,
                              onTap: () => ref
                                  .read(playbackProvider)
                                  .playTrack(
                                    top[i],
                                    context: top,
                                    startIndex: i,
                                  ),
                              onMore: () => showTrackActions(
                                context,
                                ref,
                                top[i],
                                contextTracks: top,
                                index: i,
                              ),
                            ),
                        ],
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: SectionHeader(
                      title: 'All songs',
                      subtitle: plural(tracks.length, 'track'),
                    ),
                  ),
                  SliverList.builder(
                    itemCount: tracks.length,
                    itemBuilder: (context, i) => TrackTile(
                      track: tracks[i],
                      showArtwork: false,
                      showIndex: false,
                      subtitle: tracks[i].displayAlbum,
                      onTap: () => ref
                          .read(playbackProvider)
                          .playTrack(tracks[i], context: tracks, startIndex: i),
                      onMore: () => showTrackActions(
                        context,
                        ref,
                        tracks[i],
                        contextTracks: tracks,
                        index: i,
                      ),
                    ),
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
}
