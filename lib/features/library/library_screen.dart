import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/groove.dart';
import '../../core/widgets/groovy_interaction.dart';
import '../../domain/models.dart';
import 'library_management_screen.dart';
import 'tracks_screen.dart';
import '../playlists/playlists_screen.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(trackCountProvider).value ?? 0;
    final albums = ref.watch(albumsProvider).value?.length ?? 0;
    final artists = ref.watch(artistsProvider).value?.length ?? 0;
    final playlists = ref.watch(playlistsProvider).value?.length ?? 0;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              FocusTraversalOrder(
                order: NumericFocusOrder(0),
                child: ScreenHeader(
                  title: 'Library',
                  subtitle: '$count tracks · $albums albums · $artists artists',
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                ),
              ),
              const GrooveKicker(
                'Browse',
                padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    FocusTraversalOrder(
                      order: NumericFocusOrder(1),
                      child: _FeatureCard(
                        icon: Icons.music_note_rounded,
                        title: 'Songs',
                        detail: '$count tracks',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SongsScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height:
                          122 + 26 * MediaQuery.textScalerOf(context).scale(1),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: FocusTraversalOrder(
                              order: NumericFocusOrder(2),
                              child: _CategoryCard(
                                icon: Icons.album_rounded,
                                title: 'Albums',
                                detail: '$albums albums',
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const AlbumsScreen(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FocusTraversalOrder(
                              order: NumericFocusOrder(3),
                              child: _CategoryCard(
                                icon: Icons.person_rounded,
                                title: 'Artists',
                                detail: '$artists artists',
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const ArtistsScreen(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    FocusTraversalOrder(
                      order: NumericFocusOrder(4),
                      child: _FeatureCard(
                        icon: Icons.queue_music_rounded,
                        title: 'Playlists',
                        detail: '$playlists playlists',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const PlaylistsScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              const GrooveKicker(
                'Your collection',
                padding: EdgeInsets.fromLTRB(20, 16, 20, 10),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _GroupCard(
                  children: [
                    FocusTraversalOrder(
                      order: NumericFocusOrder(0),
                      child: _LibraryRow(
                        icon: Icons.favorite_rounded,
                        title: 'Favorites',
                        onTap: () => _openStream(
                          context,
                          'Favorites',
                          ref
                              .read(libraryRepositoryProvider)
                              .watchFavoriteTracks(),
                          'Tracks you love will appear here.',
                        ),
                      ),
                    ),
                    FocusTraversalOrder(
                      order: NumericFocusOrder(1),
                      child: _LibraryRow(
                        icon: Icons.history_rounded,
                        title: 'Recently played',
                        onTap: () => _openStream(
                          context,
                          'Recently played',
                          ref
                              .read(libraryRepositoryProvider)
                              .watchRecentlyPlayed(),
                          'Your playback history is empty.',
                        ),
                      ),
                    ),
                    FocusTraversalOrder(
                      order: NumericFocusOrder(2),
                      child: _LibraryRow(
                        icon: Icons.new_releases_rounded,
                        title: 'Recently added',
                        onTap: () => _openStream(
                          context,
                          'Recently added',
                          ref
                              .read(libraryRepositoryProvider)
                              .watchRecentlyAdded(),
                          'New music will appear here after a scan.',
                        ),
                      ),
                    ),
                    FocusTraversalOrder(
                      order: NumericFocusOrder(3),
                      child: _LibraryRow(
                        icon: Icons.trending_up_rounded,
                        title: 'Most played',
                        onTap: () => _openStream(
                          context,
                          'Most played',
                          ref.read(libraryRepositoryProvider).watchMostPlayed(),
                          'Start listening to build your top tracks.',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const GrooveKicker(
                'More',
                padding: EdgeInsets.fromLTRB(20, 16, 20, 10),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _GroupCard(
                  children: [
                    FocusTraversalOrder(
                      order: NumericFocusOrder(0),
                      child: _LibraryRow(
                        icon: Icons.category_rounded,
                        title: 'Genres',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const GenresScreen(),
                          ),
                        ),
                      ),
                    ),
                    FocusTraversalOrder(
                      order: NumericFocusOrder(1),
                      child: _LibraryRow(
                        icon: Icons.folder_rounded,
                        title: 'Folders',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const FoldersScreen(),
                          ),
                        ),
                      ),
                    ),
                    FocusTraversalOrder(
                      order: NumericFocusOrder(2),
                      child: _LibraryRow(
                        icon: Icons.tune_rounded,
                        title: 'Manage library',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const LibraryManagementScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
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

/// Wide browse card. The large hairline rings carry the record motif without
/// any animated or blurred layers.
class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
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
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      semanticLabel: '$title, $detail',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.55),
            width: 0.5,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              Positioned(
                right: -54,
                top: -56,
                child: GrooveRings(
                  size: 170,
                  count: 4,
                  gap: 14,
                  color: scheme.primary.withValues(alpha: 0.12),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 16, 16, 16),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icon, size: 22, color: scheme.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(title, style: text.titleLarge),
                          const SizedBox(height: 2),
                          Text(detail, style: text.bodySmall),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_outward_rounded,
                      size: 18,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.75),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      semanticLabel: '$title, $detail',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.55),
            width: 0.5,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                top: -34,
                child: GrooveRings(
                  size: 120,
                  count: 3,
                  gap: 13,
                  color: scheme.primary.withValues(alpha: 0.10),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, size: 20, color: scheme.primary),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: text.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.5),
          width: 0.5,
        ),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 56, endIndent: 14),
            children[i],
          ],
        ],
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
    final scheme = Theme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      semanticLabel: title,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 19,
              color: scheme.onSurfaceVariant,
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
