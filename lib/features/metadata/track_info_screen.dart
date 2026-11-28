import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/artwork_view.dart';
import '../../domain/models.dart';
import '../metadata/metadata_editor_screen.dart';
import '../player/player_scaffold.dart';

class TrackInfoScreen extends ConsumerWidget {
  const TrackInfoScreen({super.key, required this.track});
  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return PlayerScaffold(
      appBar: AppBar(
        title: const Text('Track information'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MetadataEditorScreen(track: track),
              ),
            ),
            child: const Text('Edit'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          8,
          AppSpacing.page,
          40,
        ),
        children: [
          Center(
            child: ArtworkView(
              artworkKey: track.artworkKey,
              size: 176,
              radius: 20,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            track.title,
            style: text.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            track.displayArtist,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 26),
          _Section(
            title: 'METADATA',
            rows: [
              ('Title', track.title),
              ('Artist', track.artist.isEmpty ? '—' : track.artist),
              ('Album', track.album.isEmpty ? '—' : track.album),
              (
                'Album artist',
                track.albumArtist.isEmpty ? '—' : track.albumArtist,
              ),
              ('Genre', track.genre.isEmpty ? '—' : track.genre),
              ('Year', track.year == 0 ? '—' : '${track.year}'),
              ('Track', track.trackNumber == 0 ? '—' : '${track.trackNumber}'),
              ('Disc', track.discNumber == 0 ? '—' : '${track.discNumber}'),
            ],
          ),
          const SizedBox(height: 22),
          _Section(
            title: 'AUDIO',
            rows: [
              ('Duration', formatDuration(track.duration, hours: true)),
              (
                'Format',
                track.format.toUpperCase().isEmpty
                    ? 'Unknown'
                    : track.format.toUpperCase(),
              ),
              (
                'Bitrate',
                track.bitrate > 0
                    ? '${(track.bitrate / 1000).toStringAsFixed(0)} kbps'
                    : '—',
              ),
              (
                'Sample rate',
                track.sampleRate > 0
                    ? '${(track.sampleRate / 1000).toStringAsFixed(1)} kHz'
                    : '—',
              ),
              ('Channels', track.channels > 0 ? '${track.channels}' : '—'),
              ('File size', formatBytes(track.sizeBytes)),
              (
                'ReplayGain',
                track.effectiveReplayGain == null
                    ? 'Not tagged'
                    : '${track.effectiveReplayGain!.toStringAsFixed(1)} dB',
              ),
            ],
          ),
          const SizedBox(height: 22),
          _Section(
            title: 'LISTENING',
            rows: [
              ('Play count', '${track.playCount}'),
              (
                'Last played',
                track.lastPlayedAt == null
                    ? 'Never'
                    : relativeDate(track.lastPlayedAt!),
              ),
              ('Date added', relativeDate(track.dateAdded)),
              (
                'Rating',
                track.rating == 0
                    ? 'Not rated'
                    : List.filled(track.rating, '★').join(),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _Section(
            title: 'FILE',
            rows: [
              (
                'Location',
                track.filePath.isEmpty ? track.path : track.filePath,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});
  final String title;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: text.labelSmall?.copyWith(
            letterSpacing: 1.4,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 104,
                        child: Text(
                          rows[i].$1,
                          style: text.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Expanded(
                        child: SelectableText(
                          rows[i].$2,
                          style: text.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
