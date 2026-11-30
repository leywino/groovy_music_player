import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/groove.dart';
import '../../data/history_repository.dart';
import '../library/album_detail_screen.dart';
import '../library/artist_detail_screen.dart';
import '../player/track_actions.dart';

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  int _days = 30;
  Key _refresh = UniqueKey();

  @override
  Widget build(BuildContext context) {
    final services = ref.watch(servicesProvider);
    final history = services.history;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final since = _days == 0
        ? null
        : DateTime.now().subtract(Duration(days: _days));

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            setState(() => _refresh = UniqueKey());
            await Future<void>.delayed(const Duration(milliseconds: 150));
          },
          child: ListView(
            key: _refresh,
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
                child: Row(
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(right: 12, top: 8),
                      child: GrooveMark(size: 22),
                    ),
                    Expanded(child: Text('Insights', style: text.displaySmall)),
                    PopupMenuButton<String>(
                      tooltip: 'Insights actions',
                      onSelected: (value) async {
                        if (value != 'clear') return;
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Clear listening history?'),
                            content: const Text(
                              'This deletes all playback history, play counts '
                              'and listening statistics on this device. Your music '
                              'files are not affected.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Clear'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true) {
                          await history.clearAll();
                          if (context.mounted) {
                            setState(() => _refresh = UniqueKey());
                            showGroovySnackBar(
                              context,
                              'Listening history cleared',
                            );
                          }
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'clear',
                          child: Text('Clear listening history'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                child: Text(
                  'Private, on-device listening statistics.',
                  style: text.bodySmall,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    for (final option in const [
                      (7, '7 days'),
                      (30, '30 days'),
                      (90, '90 days'),
                      (0, 'All time'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(option.$2),
                          selected: _days == option.$1,
                          onSelected: (_) => setState(() => _days = option.$1),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              StreamBuilder<ListeningSummary>(
                stream: history.watchSummary(since: since),
                builder: (context, snapshot) {
                  final summary = snapshot.data;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            label: 'Listening time',
                            value: summary == null
                                ? '—'
                                : _durationLabel(summary.totalTime),
                            icon: Icons.headphones_rounded,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatCard(
                            label: 'Plays',
                            value: summary == null
                                ? '—'
                                : formatCount(summary.plays),
                            icon: Icons.play_arrow_rounded,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StatCard(
                            label: 'Tracks',
                            value: summary == null
                                ? '—'
                                : formatCount(summary.uniqueTracks),
                            icon: Icons.music_note_rounded,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Listening rhythm', style: text.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        _days == 0
                            ? 'Time listened per month'
                            : 'Time listened per day',
                        style: text.bodySmall,
                      ),
                      const SizedBox(height: 16),
                      FutureBuilder<List<DayPoint>>(
                        future: _days == 0
                            ? history.monthlyListening()
                            : history.dailyListening(days: _days),
                        builder: (context, snapshot) {
                          final points = snapshot.data;
                          if (points == null) {
                            return const SizedBox(
                              height: 120,
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          return SizedBox(
                            height: 120,
                            child: _BarChart(points: points),
                          );
                        },
                      ),
                      const SizedBox(height: 6),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              const SectionHeader(title: 'Top artists'),
              FutureBuilder<List<RankedItem>>(
                future: history.topArtists(days: _days == 0 ? 3650 : _days),
                builder: (context, snapshot) {
                  final items = snapshot.data ?? const <RankedItem>[];
                  if (items.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Text('No listening data in this period.'),
                    );
                  }
                  return SizedBox(
                    height: 176,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 16),
                      itemBuilder: (context, i) => GestureDetector(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ArtistDetailScreen(
                              artistKey: items[i].key ?? '',
                            ),
                          ),
                        ),
                        child: SizedBox(
                          width: 112,
                          child: Column(
                            children: [
                              Stack(
                                children: [
                                  ArtworkView(
                                    artworkKey: items[i].artworkKey,
                                    size: 96,
                                    radius: 48,
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: scheme.surface,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${items[i].plays}',
                                        style: text.labelSmall,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                items[i].name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleSmall,
                              ),
                              Text(
                                formatTotalDuration(items[i].duration),
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SectionHeader(title: 'Top albums'),
              FutureBuilder<List<RankedItem>>(
                future: history.topAlbums(days: _days == 0 ? 3650 : _days),
                builder: (context, snapshot) {
                  final items = snapshot.data ?? const <RankedItem>[];
                  if (items.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Text('No albums played in this period.'),
                    );
                  }
                  return SizedBox(
                    height: 196,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                      itemBuilder: (context, i) => SizedBox(
                        width: 128,
                        child: GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AlbumDetailScreen(
                                albumKey: items[i].key ?? '',
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ArtworkView(
                                artworkKey: items[i].artworkKey,
                                size: 128,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                items[i].name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleSmall,
                              ),
                              Text(
                                '${items[i].plays} plays',
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SectionHeader(title: 'Most replayed'),
              FutureBuilder<List<RankedItem>>(
                future: history.topTracks(
                  days: _days == 0 ? 3650 : _days,
                  limit: 6,
                ),
                builder: (context, snapshot) {
                  final items = snapshot.data ?? const <RankedItem>[];
                  if (items.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Text('Nothing replayed yet.'),
                    );
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                          ),
                          leading: SizedBox(
                            width: 28,
                            child: Text(
                              '${i + 1}',
                              style: text.titleMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          title: Text(
                            items[i].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${items[i].subtitle} · ${items[i].plays} plays',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: ArtworkView(
                            artworkKey: items[i].artworkKey,
                            size: 42,
                            radius: 9,
                          ),
                          onTap: () async {
                            final track = await ref
                                .read(libraryRepositoryProvider)
                                .byId(int.tryParse(items[i].key ?? '') ?? -1);
                            if (track != null && context.mounted) {
                              await showTrackActions(context, ref, track);
                            }
                          },
                        ),
                    ],
                  );
                },
              ),
              const SectionHeader(title: 'Genres'),
              FutureBuilder<List<GenreSlice>>(
                future: history.genreDistribution(
                  days: _days == 0 ? 3650 : _days,
                ),
                builder: (context, snapshot) {
                  final items = snapshot.data ?? const <GenreSlice>[];
                  if (items.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: Text('Genre data appears as you listen.'),
                    );
                  }
                  final maxPlays = items
                      .map((g) => g.plays)
                      .fold<int>(1, math.max);
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        for (final genre in items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 104,
                                  child: Text(
                                    genre.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.bodyMedium,
                                  ),
                                ),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: genre.plays / maxPlays,
                                      minHeight: 8,
                                      backgroundColor:
                                          scheme.surfaceContainerHigh,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SizedBox(
                                  width: 40,
                                  child: Text(
                                    '${genre.plays}',
                                    textAlign: TextAlign.end,
                                    style: text.bodySmall,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  static String _durationLabel(Duration duration) {
    if (duration.inMinutes < 1) return '0 min';
    if (duration.inHours >= 10) return '${duration.inHours} hr';
    if (duration.inHours >= 1) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    }
    return '${duration.inMinutes} min';
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: scheme.primary),
          const SizedBox(height: 14),
          Text(value, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _BarChart extends StatelessWidget {
  const _BarChart({required this.points});
  final List<DayPoint> points;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CustomPaint(
      painter: _BarChartPainter(
        points: points,
        color: scheme.primary,
        muted: scheme.surfaceContainerHigh,
      ),
      size: Size.infinite,
    );
  }
}

class _BarChartPainter extends CustomPainter {
  _BarChartPainter({
    required this.points,
    required this.color,
    required this.muted,
  });
  final List<DayPoint> points;
  final Color color;
  final Color muted;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final maxValue = points
        .map((p) => p.duration.inMilliseconds)
        .fold<int>(1, math.max)
        .toDouble();
    final gap = 4.0;
    final barWidth = math.max(
      2.0,
      (size.width - gap * (points.length - 1)) / points.length,
    );
    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < points.length; i++) {
      final value = points[i].duration.inMilliseconds / maxValue;
      final height = 4 + (size.height - 16) * value;
      final rect = Rect.fromLTWH(
        i * (barWidth + gap),
        size.height - height,
        barWidth,
        height,
      );
      paint.color = points[i].duration.inMilliseconds == 0
          ? muted
          : color.withValues(alpha: 0.35 + value * 0.65);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter old) =>
      old.points != points || old.color != color;
}
