import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import 'library_management_screen.dart';
import 'tracks_screen.dart';
import '../playlists/playlists_screen.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final count = ref.watch(trackCountProvider).value ?? 0;
    final albums = ref.watch(albumsProvider).value?.length ?? 0;
    final artists = ref.watch(artistsProvider).value?.length ?? 0;
    final playlists = ref.watch(playlistsProvider).value?.length ?? 0;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Text('Library', style: text.displaySmall),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
              child: Text(
                '$count tracks across $albums albums',
                style: text.bodySmall,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent:
                      84 + 42 * MediaQuery.textScalerOf(context).scale(1),
                ),
                children: [
                  _CategoryCard(
                    icon: Icons.music_note_rounded,
                    title: 'Songs',
                    detail: '$count tracks',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SongsScreen()),
                    ),
                  ),
                  _CategoryCard(
                    icon: Icons.album_rounded,
                    title: 'Albums',
                    detail: '$albums albums',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AlbumsScreen()),
                    ),
                  ),
                  _CategoryCard(
                    icon: Icons.person_rounded,
                    title: 'Artists',
                    detail: '$artists artists',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ArtistsScreen()),
                    ),
                  ),
                  _CategoryCard(
                    icon: Icons.queue_music_rounded,
                    title: 'Playlists',
                    detail: '$playlists playlists',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PlaylistsScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _LibraryRow(
                    icon: Icons.favorite_rounded,
                    title: 'Favorites',
                    onTap: () => _openStream(
                      context,
                      'Favorites',
                      ref.read(libraryRepositoryProvider).watchFavoriteTracks(),
                      'Tracks you love will appear here.',
                    ),
                  ),
                  _LibraryRow(
                    icon: Icons.history_rounded,
                    title: 'Recently played',
                    onTap: () => _openStream(
                      context,
                      'Recently played',
                      ref.read(libraryRepositoryProvider).watchRecentlyPlayed(),
                      'Your playback history is empty.',
                    ),
                  ),
                  _LibraryRow(
                    icon: Icons.new_releases_rounded,
                    title: 'Recently added',
                    onTap: () => _openStream(
                      context,
                      'Recently added',
                      ref.read(libraryRepositoryProvider).watchRecentlyAdded(),
                      'New music will appear here after a scan.',
                    ),
                  ),
                  _LibraryRow(
                    icon: Icons.trending_up_rounded,
                    title: 'Most played',
                    onTap: () => _openStream(
                      context,
                      'Most played',
                      ref.read(libraryRepositoryProvider).watchMostPlayed(),
                      'Start listening to build your top tracks.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _LibraryRow(
                    icon: Icons.category_rounded,
                    title: 'Genres',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const GenresScreen()),
                    ),
                  ),
                  _LibraryRow(
                    icon: Icons.folder_rounded,
                    title: 'Folders',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const FoldersScreen()),
                    ),
                  ),
                  _LibraryRow(
                    icon: Icons.tune_rounded,
                    title: 'Manage library',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const LibraryManagementScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openStream(
    BuildContext context,
    String title,
    Stream<List<Track>> stream,
    String emptyMessage,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _StreamCollectionScreen(
          title: title,
          stream: stream,
          emptyMessage: emptyMessage,
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 20, color: scheme.primary),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleMedium),
                  const SizedBox(height: 2),
                  Text(detail, style: text.bodySmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LibraryRow extends StatelessWidget {
  const _LibraryRow({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: Row(
          children: [
            Icon(
              icon,
              size: 21,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _StreamCollectionScreen extends StatelessWidget {
  const _StreamCollectionScreen({
    required this.title,
    required this.stream,
    required this.emptyMessage,
  });

  final String title;
  final Stream<List<Track>> stream;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Track>>(
      stream: stream,
      builder: (context, snapshot) {
        final tracks = snapshot.data ?? const <Track>[];
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: Text(title)),
            body: ErrorState(message: '${snapshot.error}'),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: Text(title)),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        return CollectionTracksScreen(
          title: title,
          tracks: tracks,
          emptyMessage: emptyMessage,
        );
      },
    );
  }
}
