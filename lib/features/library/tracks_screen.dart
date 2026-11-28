import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../data/library_repository.dart';
import '../../domain/models.dart';
import '../player/player_scaffold.dart';
import '../player/track_actions.dart';
import 'album_detail_screen.dart';
import 'artist_detail_screen.dart';

class SongsScreen extends ConsumerStatefulWidget {
  const SongsScreen({super.key});

  @override
  ConsumerState<SongsScreen> createState() => _SongsScreenState();
}

class _SongsScreenState extends ConsumerState<SongsScreen> {
  TrackSort _sort = TrackSort.title;
  bool _descending = false;
  bool _favoritesOnly = false;

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(libraryRepositoryProvider);
    return PlayerScaffold(
      appBar: AppBar(
        title: const Text('Songs'),
        actions: [
          IconButton(
            tooltip: _favoritesOnly ? 'Show all songs' : 'Show favorites',
            onPressed: () => setState(() => _favoritesOnly = !_favoritesOnly),
            icon: Icon(
              _favoritesOnly
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
            ),
          ),
          PopupMenuButton<TrackSort>(
            tooltip: 'Sort songs',
            initialValue: _sort,
            onSelected: (sort) => setState(() {
              if (_sort == sort) {
                _descending = !_descending;
              } else {
                _sort = sort;
                _descending =
                    sort == TrackSort.dateAdded || sort == TrackSort.playCount;
              }
            }),
            itemBuilder: (context) => [
              for (final sort in TrackSort.values)
                PopupMenuItem(value: sort, child: Text(sort.label)),
            ],
            icon: const Icon(Icons.sort_rounded),
          ),
        ],
      ),
      body: StreamBuilder<List<Track>>(
        stream: repository.watchTracks(
          sort: _sort,
          descending: _descending,
          favoritesOnly: _favoritesOnly,
        ),
        builder: (context, snapshot) {
          final tracks = snapshot.data;
          if (tracks == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (tracks.isEmpty) {
            return EmptyState(
              icon: _favoritesOnly
                  ? Icons.favorite_border_rounded
                  : Icons.library_music_outlined,
              title: _favoritesOnly ? 'No favorites yet' : 'No songs found',
              message: _favoritesOnly
                  ? 'Tap the heart on a track to keep it here.'
                  : 'Run a library scan to discover music on this device.',
            );
          }
          final duration = tracks.fold<Duration>(
            Duration.zero,
            (sum, t) => sum + t.duration,
          );
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  4,
                  AppSpacing.page,
                  10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${plural(tracks.length, 'track')} · ${formatTotalDuration(duration)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      onPressed: () =>
                          ref.read(playbackProvider).setQueue(tracks),
                      icon: const Icon(Icons.play_arrow_rounded, size: 20),
                      label: const Text('Play all'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _TrackList(
                  tracks: tracks,
                  subtitle: (t) => '${t.displayArtist} · ${t.displayAlbum}',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class AlbumsScreen extends ConsumerWidget {
  const AlbumsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final albums = ref.watch(albumsProvider);
    return PlayerScaffold(
      appBar: AppBar(title: const Text('Albums')),
      body: albums.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(message: '$e'),
        data: (items) => items.isEmpty
            ? const EmptyState(
                icon: Icons.album_outlined,
                title: 'No albums yet',
                message:
                    'Albums appear here once your library has been scanned.',
              )
            : LayoutBuilder(
                builder: (context, constraints) {
                  final width = (constraints.maxWidth - 40 - 16) / 2;
                  final cardSize = (width - 12).clamp(120.0, 190.0);
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: constraints.maxWidth > 760 ? 4 : 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 22,
                      childAspectRatio: cardSize / (cardSize + 54),
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, i) => AlbumCard(
                      album: items[i],
                      size: cardSize,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              AlbumDetailScreen(albumKey: items[i].key),
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class ArtistsScreen extends ConsumerWidget {
  const ArtistsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artists = ref.watch(artistsProvider);
    return PlayerScaffold(
      appBar: AppBar(title: const Text('Artists')),
      body: artists.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(message: '$e'),
        data: (items) => items.isEmpty
            ? const EmptyState(
                icon: Icons.person_outline_rounded,
                title: 'No artists yet',
                message: 'Artists are derived from the tags in your library.',
              )
            : GridView.builder(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 180,
                  mainAxisSpacing: 22,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.76,
                ),
                itemCount: items.length,
                itemBuilder: (context, i) => ArtistAvatar(
                  artist: items[i],
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ArtistDetailScreen(artistKey: items[i].key),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class GenresScreen extends ConsumerWidget {
  const GenresScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final genres = ref.watch(libraryRepositoryProvider).watchGenres();
    return PlayerScaffold(
      appBar: AppBar(title: const Text('Genres')),
      body: StreamBuilder<List<GenreCount>>(
        stream: genres,
        builder: (context, snapshot) {
          final items = snapshot.data;
          if (items == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.category_outlined,
              title: 'No genres',
              message: 'Add genre tags to your files to browse by genre.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 40),
            itemCount: items.length,
            separatorBuilder: (_, _) =>
                const Divider(indent: 20, endIndent: 20),
            itemBuilder: (context, i) => ListTile(
              title: Text(items[i].name),
              subtitle: Text(plural(items[i].count, 'track')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                final tracks = await ref
                    .read(libraryRepositoryProvider)
                    .tracksForGenre(items[i].name);
                if (context.mounted) {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CollectionTracksScreen(
                        title: items[i].name,
                        tracks: tracks,
                      ),
                    ),
                  );
                }
              },
            ),
          );
        },
      ),
    );
  }
}

class FoldersScreen extends ConsumerWidget {
  const FoldersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folders = ref.watch(libraryRepositoryProvider).watchFolders();
    return PlayerScaffold(
      appBar: AppBar(title: const Text('Folders')),
      body: StreamBuilder<List<FolderCount>>(
        stream: folders,
        builder: (context, snapshot) {
          final items = snapshot.data;
          if (items == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.folder_outlined,
              title: 'No folders',
              message: 'Folder browsing reflects where your music files live.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 40),
            itemCount: items.length,
            separatorBuilder: (_, _) =>
                const Divider(indent: 20, endIndent: 20),
            itemBuilder: (context, i) {
              final folder = items[i].path;
              final name = folder
                  .split(RegExp(r'[/\\]'))
                  .lastWhere((part) => part.isNotEmpty, orElse: () => folder);
              return ListTile(
                leading: const Icon(Icons.folder_rounded),
                title: Text(name),
                subtitle: Text(folder),
                trailing: Text(
                  plural(items[i].count, 'track'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () async {
                  final tracks = await ref
                      .read(libraryRepositoryProvider)
                      .tracksForFolder(folder);
                  if (context.mounted) {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CollectionTracksScreen(
                          title: name,
                          subtitle: folder,
                          tracks: tracks,
                        ),
                      ),
                    );
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}

class CollectionTracksScreen extends ConsumerWidget {
  const CollectionTracksScreen({
    super.key,
    required this.title,
    required this.tracks,
    this.subtitle,
    this.emptyMessage = 'No tracks in this collection.',
  });

  final String title;
  final String? subtitle;
  final List<Track> tracks;
  final String emptyMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PlayerScaffold(
      appBar: AppBar(title: Text(title)),
      body: tracks.isEmpty
          ? EmptyState(
              icon: Icons.music_off_rounded,
              title: 'Nothing here',
              message: emptyMessage,
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          subtitle ?? plural(tracks.length, 'track'),
                          maxLines: 2,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      IconButton.filled(
                        tooltip: 'Play all',
                        onPressed: () =>
                            ref.read(playbackProvider).setQueue(tracks),
                        icon: const Icon(Icons.play_arrow_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _TrackList(
                    tracks: tracks,
                    subtitle: (t) => t.displayArtist,
                  ),
                ),
              ],
            ),
    );
  }
}

/// Single-column on phones, two balanced columns on tablets and large phones.
class _TrackList extends ConsumerWidget {
  const _TrackList({required this.tracks, required this.subtitle});

  final List<Track> tracks;
  final String Function(Track) subtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget tile(int i) => TrackTile(
      track: tracks[i],
      showArtwork: true,
      subtitle: subtitle(tracks[i]),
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
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 760) {
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 32),
            itemCount: tracks.length,
            itemBuilder: (context, i) => tile(i),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 32),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 8,
            mainAxisExtent: 72,
          ),
          itemCount: tracks.length,
          itemBuilder: (context, i) => tile(i),
        );
      },
    );
  }
}
