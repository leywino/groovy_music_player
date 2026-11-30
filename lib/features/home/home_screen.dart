import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/settings/settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/groove.dart';
import '../../domain/models.dart';
import '../library/album_detail_screen.dart';
import '../library/tracks_screen.dart';
import '../library/artist_detail_screen.dart';
import '../insights/insights_screen.dart';
import '../player/track_actions.dart';
import '../../playback/audio_engine.dart';
import '../settings/theme_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, this.now});

  /// Fixed clock for deterministic golden tests.
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final services = ref.watch(servicesProvider);
    final text = Theme.of(context).textTheme;
    final trackCount = ref.watch(trackCountProvider).value ?? 0;
    final recent = ref.watch(recentlyPlayedProvider).value ?? const <Track>[];
    final added = ref.watch(recentlyAddedProvider).value ?? const <Track>[];
    final favorites =
        ref.watch(favoriteTracksProvider).value ?? const <Track>[];
    final artists = ref.watch(artistsProvider).value ?? const <Artist>[];
    final albums = ref.watch(albumsProvider).value ?? const <Album>[];
    final settings = ref.watch(settingsProvider);

    if (trackCount == 0) {
      return _EmptyHome(scanning: services.scan.running);
    }

    final greeting = switch ((now ?? DateTime.now()).hour) {
      < 12 => 'Good morning',
      < 18 => 'Good afternoon',
      _ => 'Good evening',
    };
    // Horizontal shelves must grow with the accessibility text scale.
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    double shelfHeight(double art) => art + 18 + 40 * textScale;

    final recentAlbums = _uniqueAlbums(recent);
    final addedAlbums = _uniqueAlbums(added);

    final sections = <HomeSection, List<Widget>>{
      HomeSection.continueListening: recent.isEmpty
          ? const <Widget>[]
          : [
              FocusTraversalOrder(
                order: NumericFocusOrder(0),
                child: _ContinueCard(
                  track: recent.first,
                  contextTracks: recent,
                ),
              ),
            ],
      HomeSection.recentlyPlayed: recent.isEmpty
          ? const <Widget>[]
          : [
              SectionHeader(
                title: 'Jump back in',
                onAction: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CollectionTracksScreen(
                      title: 'Recently played',
                      tracks: recent,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: shelfHeight(118),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollCacheExtent: const ScrollCacheExtent.pixels(600),
                  itemCount: recentAlbums.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, i) => FocusTraversalOrder(
                    order: NumericFocusOrder(i + 1),
                    child: SizedBox(
                      width: 118,
                      child: AlbumCard(
                        size: 118,
                        album: Album(
                          key: recentAlbums[i].albumKey,
                          title: recentAlbums[i].displayAlbum,
                          albumArtist: recentAlbums[i].displayArtist,
                          year: 0,
                          trackCount: 0,
                          duration: Duration.zero,
                          artworkKey: recentAlbums[i].artworkKey,
                        ),
                        onTap: () => ref
                            .read(playbackProvider)
                            .playTrack(
                              recentAlbums[i],
                              context: recent,
                              startIndex: recent.indexOf(recentAlbums[i]),
                            ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
      HomeSection.recentlyAdded: added.isEmpty
          ? const <Widget>[]
          : [
              SectionHeader(
                title: 'Recently added',
                onAction: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CollectionTracksScreen(
                      title: 'Recently added',
                      tracks: added,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: shelfHeight(118),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollCacheExtent: const ScrollCacheExtent.pixels(600),
                  itemCount: addedAlbums.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, i) => FocusTraversalOrder(
                    order: NumericFocusOrder(i + 1),
                    child: AlbumCard(
                      size: 118,
                      album: Album(
                        key: addedAlbums[i].albumKey,
                        title: addedAlbums[i].displayAlbum,
                        albumArtist: addedAlbums[i].displayArtist,
                        year: 0,
                        trackCount: 0,
                        duration: Duration.zero,
                        artworkKey: addedAlbums[i].artworkKey,
                      ),
                      onTap: () => ref
                          .read(playbackProvider)
                          .playTrack(
                            addedAlbums[i],
                            context: added,
                            startIndex: added.indexOf(addedAlbums[i]),
                          ),
                    ),
                  ),
                ),
              ),
            ],
      HomeSection.albums: albums.isEmpty
          ? const <Widget>[]
          : [
              SectionHeader(
                title: 'Albums for you',
                onAction: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const AlbumsScreen())),
              ),
              SizedBox(
                height: shelfHeight(142),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollCacheExtent: const ScrollCacheExtent.pixels(600),
                  itemCount: min(albums.length, 12),
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, i) => FocusTraversalOrder(
                    order: NumericFocusOrder(i + 1),
                    child: AlbumCard(
                      album: albums[i],
                      size: 142,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              AlbumDetailScreen(albumKey: albums[i].key),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
      HomeSection.artists: artists.isEmpty
          ? const <Widget>[]
          : [
              SectionHeader(
                title: 'Artists in rotation',
                onAction: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ArtistsScreen()),
                ),
              ),
              SizedBox(
                height: shelfHeight(118),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollCacheExtent: const ScrollCacheExtent.pixels(600),
                  itemCount: min(artists.length, 12),
                  separatorBuilder: (_, _) => const SizedBox(width: 16),
                  itemBuilder: (context, i) => FocusTraversalOrder(
                    order: NumericFocusOrder(i + 1),
                    child: ArtistAvatar(
                      artist: artists[i],
                      size: 118,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              ArtistDetailScreen(artistKey: artists[i].key),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
      HomeSection.favorites: favorites.isEmpty
          ? const <Widget>[]
          : [
              SectionHeader(
                title: 'Favorites',
                onAction: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CollectionTracksScreen(
                      title: 'Favorites',
                      tracks: favorites,
                    ),
                  ),
                ),
              ),
              for (var i = 0; i < min(favorites.length, 4); i++)
                FocusTraversalOrder(
                  order: NumericFocusOrder(i + 1),
                  child: TrackTile(
                    track: favorites[i],
                    subtitle:
                        '${favorites[i].displayArtist} · ${favorites[i].displayAlbum}',
                    onTap: () => ref
                        .read(playbackProvider)
                        .playTrack(
                          favorites[i],
                          context: favorites,
                          startIndex: i,
                        ),
                    onMore: () => showTrackActions(
                      context,
                      ref,
                      favorites[i],
                      contextTracks: favorites,
                      index: i,
                    ),
                  ),
                ),
            ],
      HomeSection.insights: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: _InsightCard(
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const InsightsScreen())),
          ),
        ),
      ],
    };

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
                  title: 'Your music',
                  subtitle: '$greeting · ${plural(trackCount, 'track')}',
                  padding: const EdgeInsets.fromLTRB(20, 14, 10, 2),
                  trailing: IconButton(
                    tooltip: 'Customize appearance',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ThemeScreen()),
                    ),
                    icon: const Icon(Icons.palette_outlined),
                  ),
                ),
              ),
              if (settings.value.lastImportAt != null)
                FocusTraversalOrder(
                  order: NumericFocusOrder(1),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Libraries are local. Nothing leaves this device.',
                            style: text.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              for (final section in settings.value.homeSections)
                if (!settings.value.hiddenHomeSections.contains(section))
                  ...sections[section]!,
            ],
          ),
        ),
      ),
    );
  }
}

List<Track> _uniqueAlbums(List<Track> tracks, {int limit = 12}) {
  final seen = <String>{};
  final unique = <Track>[];
  for (final track in tracks) {
    if (seen.add(track.albumKey)) unique.add(track);
    if (unique.length == limit) break;
  }
  return unique;
}

class _EmptyHome extends ConsumerWidget {
  const _EmptyHome({required this.scanning});
  final bool scanning;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final services = ref.watch(servicesProvider);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        scheme.primary.withValues(alpha: 0.9),
                        scheme.primary.withValues(alpha: 0.55),
                      ],
                    ),
                  ),
                  child: const Icon(
                    Icons.graphic_eq_rounded,
                    size: 48,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Your library is waiting',
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  services.canImportFiles
                      ? 'Import your music files to Groovy. Everything stays on '
                            'your device and plays offline.'
                      : 'Give Groovy access to your music, then scan your library. '
                            'Playback and artwork all happen on device.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 30),
                if (scanning)
                  const Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('Scanning your library…'),
                    ],
                  )
                else ...[
                  FocusTraversalOrder(
                    order: NumericFocusOrder(0),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () async {
                          final granted = await services
                              .requestAudioPermission();
                          if (!granted) {
                            if (context.mounted) {
                              showGroovySnackBar(
                                context,
                                'Music access is required to scan your library.',
                              );
                            }
                            return;
                          }
                          await services.scan.run(full: true);
                          if (context.mounted) {
                            final report = services.scan.lastReport;
                            if (report != null) {
                              showGroovySnackBar(context, report.summary);
                            }
                          }
                        },
                        icon: const Icon(Icons.radar_rounded),
                        label: const Text('Scan for music'),
                      ),
                    ),
                  ),
                  if (services.canImportFiles) ...[
                    const SizedBox(height: 12),
                    FocusTraversalOrder(
                      order: NumericFocusOrder(1),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final imported = await services.importFiles();
                            if (imported > 0) {
                              await services.scan.run(full: true);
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
                          icon: const Icon(Icons.file_download_outlined),
                          label: const Text('Import music files'),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContinueCard extends ConsumerWidget {
  const _ContinueCard({required this.track, required this.contextTracks});
  final Track track;
  final List<Track> contextTracks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final service = ref.watch(playbackProvider);
    return ValueListenableBuilder<PlaybackSnapshot>(
      valueListenable: service.snapshot,
      builder: (context, snap, _) {
        final isCurrent = snap.current?.id == track.id;
        final progress = isCurrent ? snap.progress : 0.0;
        void play() {
          service.playTrack(
            track,
            context: contextTracks,
            startIndex: contextTracks.indexOf(track),
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.alphaBlend(
                    scheme.primary.withValues(alpha: 0.22),
                    scheme.surfaceContainerLow,
                  ),
                  scheme.surfaceContainerLow,
                ],
              ),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.18)),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(24),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: play,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          GrooveProgressRing(
                            progress: isCurrent ? progress : 0,
                            size: 94,
                            strokeWidth: 2.4,
                            child: ArtworkView(
                              artworkKey: track.artworkKey,
                              size: 80,
                              radius: 18,
                            ),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    GrooveMark(size: 11, thickness: 1.4),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        isCurrent ? 'NOW PLAYING' : 'CONTINUE',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: text.labelSmall?.copyWith(
                                          letterSpacing: 1.0,
                                          color: scheme.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.titleMedium,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  track.displayArtist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: isCurrent ? service.toggle : play,
                            tooltip: isCurrent && snap.playing
                                ? 'Pause'
                                : 'Play',
                            style: IconButton.styleFrom(
                              backgroundColor: scheme.onSurface,
                              foregroundColor: scheme.surface,
                              minimumSize: const Size(48, 48),
                            ),
                            icon: Icon(
                              isCurrent && snap.playing
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isCurrent)
                      ExcludeSemantics(
                        child: LinearProgressIndicator(
                          value: progress.clamp(0.0, 1.0),
                          minHeight: 2.5,
                          backgroundColor: Colors.transparent,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _InsightCard extends ConsumerWidget {
  const _InsightCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final history = ref.watch(servicesProvider).history;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.insights_rounded, size: 18, color: scheme.primary),
                const SizedBox(width: 8),
                Text('Your listening', style: text.titleSmall),
              ],
            ),
            const SizedBox(height: 14),
            FutureBuilder(
              future: history.dailyListening(days: 7),
              builder: (context, snapshot) {
                final points = snapshot.data;
                if (points == null) {
                  return const SizedBox(
                    height: 44,
                    child: Center(
                      child: SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }
                final total = points.fold<Duration>(
                  Duration.zero,
                  (sum, p) => sum + p.duration,
                );
                final maxMs = points
                    .map((p) => p.duration.inMilliseconds)
                    .fold<int>(1, max);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      total.inMinutes < 1
                          ? 'No listening time this week'
                          : '${total.inHours > 0 ? '${total.inHours} hr ' : ''}${total.inMinutes % 60} min this week',
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 46,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final point in points)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                child: AnimatedContainer(
                                  duration: AppMotion.medium,
                                  height:
                                      6 +
                                      40 *
                                          (point.duration.inMilliseconds /
                                              maxMs),
                                  decoration: BoxDecoration(
                                    color: point.duration.inMilliseconds == 0
                                        ? scheme.surfaceContainerHigh
                                        : scheme.primary.withValues(
                                            alpha: 0.75,
                                          ),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
