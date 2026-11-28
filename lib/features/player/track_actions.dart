import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_services.dart';
import '../../app/providers.dart';
import '../../core/widgets/artwork_view.dart';
import '../../domain/models.dart';
import '../library/album_detail_screen.dart';
import '../library/artist_detail_screen.dart';
import '../metadata/track_info_screen.dart';
import '../metadata/metadata_editor_screen.dart';
import '../player/lyrics_screen.dart';
import '../playlists/add_to_playlist_sheet.dart';
import '../../core/widgets/common.dart';

Future<void> showTrackActions(
  BuildContext context,
  WidgetRef ref,
  Track track, {
  List<Track>? contextTracks,
  int? index,
}) {
  final services = ref.read(servicesProvider);
  return showGroovySheet(
    context,
    builder: (sheetContext) => Consumer(
      builder: (context, ref, _) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Row(
                children: [
                  ArtworkView(
                    artworkKey: track.artworkKey,
                    size: 56,
                    radius: 12,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${track.displayArtist} · ${track.displayAlbum}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _ActionTile(
              icon: track.isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              label: track.isFavorite
                  ? 'Remove from favorites'
                  : 'Add to favorites',
              accent: track.isFavorite,
              onTap: () async {
                Navigator.pop(sheetContext);
                await services.library.toggleFavorite(track.id);
              },
            ),
            _ActionTile(
              icon: track.rating > 0
                  ? Icons.star_rounded
                  : Icons.star_border_rounded,
              label: track.rating > 0
                  ? 'Rated ${track.rating} of 5'
                  : 'Rate track',
              accent: track.rating > 0,
              onTap: () {
                Navigator.pop(sheetContext);
                _showRatingSheet(context, services, track);
              },
            ),
            if (track.lyrics?.trim().isNotEmpty ?? false)
              _ActionTile(
                icon: Icons.lyrics_outlined,
                label: 'View lyrics',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => LyricsScreen(track: track),
                    ),
                  );
                },
              ),
            _ActionTile(
              icon: Icons.queue_play_next_rounded,
              label: 'Play next',
              onTap: () async {
                Navigator.pop(sheetContext);
                await services.playback.addNext(track);
                if (sheetContext.mounted) {
                  showGroovySnackBar(
                    sheetContext,
                    'Playing next: ${track.title}',
                  );
                }
              },
            ),
            _ActionTile(
              icon: Icons.add_to_queue_rounded,
              label: 'Add to queue',
              onTap: () async {
                Navigator.pop(sheetContext);
                await services.playback.addToQueue(track);
              },
            ),
            _ActionTile(
              icon: Icons.playlist_add_rounded,
              label: 'Add to playlist',
              onTap: () async {
                Navigator.pop(sheetContext);
                await showAddToPlaylist(context, ref, [track.id]);
              },
            ),
            if (track.album.isNotEmpty)
              _ActionTile(
                icon: Icons.album_rounded,
                label: 'Go to album',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.of(context).push(groovyAlbumRoute(track.albumKey));
                },
              ),
            if (track.artistKey.isNotEmpty)
              _ActionTile(
                icon: Icons.person_rounded,
                label: 'Go to artist',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.of(context)
                      .push(groovyArtistRoute(track.artistKey));
                },
              ),
            _ActionTile(
              icon: Icons.info_outline_rounded,
              label: 'Track information',
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => TrackInfoScreen(track: track),
                  ),
                );
              },
            ),
            _ActionTile(
              icon: Icons.edit_note_rounded,
              label: 'Edit tags',
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => MetadataEditorScreen(track: track),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    ),
  );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(
        icon,
        color: accent ? scheme.primary : scheme.onSurfaceVariant,
      ),
      title: Text(label, style: Theme.of(context).textTheme.bodyLarge),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      minVerticalPadding: 10,
      visualDensity: VisualDensity.compact,
    );
  }
}

Route<void> groovyAlbumRoute(String albumKey) =>
    MaterialPageRoute(builder: (_) => AlbumDetailScreen(albumKey: albumKey));

Route<void> groovyArtistRoute(String artistKey) =>
    MaterialPageRoute(builder: (_) => ArtistDetailScreen(artistKey: artistKey));
Future<void> _showRatingSheet(
  BuildContext context,
  AppServices services,
  Track track,
) {
  var rating = track.rating;
  return showGroovySheet(
    context,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setState) {
        final scheme = Theme.of(context).colorScheme;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHeading(title: 'Rate track'),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: '$i star${i == 1 ? '' : 's'}',
                      onPressed: () async {
                        rating = i;
                        setState(() {});
                        await services.library.setRating(track.id, i);
                      },
                      icon: Icon(
                        i <= rating
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 34,
                        color: i <= rating
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  const Spacer(),
                  if (rating > 0)
                    TextButton(
                      onPressed: () async {
                        rating = 0;
                        setState(() {});
                        await services.library.setRating(track.id, 0);
                      },
                      child: const Text('Clear'),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}
