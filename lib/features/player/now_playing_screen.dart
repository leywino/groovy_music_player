import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../../playback/audio_engine.dart';
import '../../playback/playback_service.dart';
import '../equalizer/equalizer_screen.dart';
import '../metadata/track_info_screen.dart';
import 'lyrics_screen.dart';
import 'queue_sheet.dart';
import 'track_actions.dart';

class NowPlayingScreen extends ConsumerStatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  ConsumerState<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends ConsumerState<NowPlayingScreen> {
  double? _dragValue;
  bool _favorite = false;
  int? _favoriteTrackId;

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(playbackProvider);
    return ValueListenableBuilder<PlaybackSnapshot>(
      valueListenable: service.snapshot,
      builder: (context, snap, _) {
        final track = snap.current;
        if (track == null) {
          return const Scaffold(body: SizedBox.shrink());
        }
        if (_favoriteTrackId != track.id) {
          _favoriteTrackId = track.id;
          _favorite = track.isFavorite;
        }
        final paletteAsync = ref.watch(
          artworkPaletteProvider(track.artworkKey),
        );
        final palette = paletteAsync.value ?? ArtworkPalette.fallback;
        final scheme = Theme.of(context).colorScheme;
        final text = Theme.of(context).textTheme;
        final duration = snap.duration.inMilliseconds == 0
            ? track.duration
            : snap.duration;
        final position = _dragValue == null
            ? snap.position
            : Duration(milliseconds: _dragValue!.round());
        final maxMs = math.max(duration.inMilliseconds, 1).toDouble();

        return Scaffold(
          backgroundColor: scheme.surface,
          body: GestureDetector(
            onVerticalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0) > 550) {
                Navigator.of(context).maybePop();
              }
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.alphaBlend(
                          palette.primary.withValues(alpha: 0.42),
                          scheme.surface,
                        ),
                        Color.alphaBlend(
                          palette.secondary.withValues(alpha: 0.5),
                          scheme.surface,
                        ),
                        scheme.surface,
                      ],
                      stops: const [0, 0.5, 1],
                    ),
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      _TopBar(
                        track: track,
                        onClose: () => Navigator.of(context).maybePop(),
                        onMore: () => showTrackActions(context, ref, track),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final artFraction = constraints.maxHeight < 660
                                ? 0.38
                                : 0.48;
                            final artSize = math.min(
                              constraints.maxWidth - 64,
                              math.min(
                                380.0,
                                constraints.maxHeight * artFraction,
                              ),
                            );
                            return SingleChildScrollView(
                              physics: const ClampingScrollPhysics(),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: constraints.maxHeight,
                                ),
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    const SizedBox(height: 12),
                                    AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 480,
                                      ),
                                      switchInCurve: Curves.easeOutCubic,
                                      switchOutCurve: Curves.easeInCubic,
                                      transitionBuilder: (child, animation) {
                                        return FadeTransition(
                                          opacity: animation,
                                          child: ScaleTransition(
                                            scale: Tween(
                                              begin: 0.94,
                                              end: 1.0,
                                            ).animate(animation),
                                            child: child,
                                          ),
                                        );
                                      },
                                      child: Hero(
                                        key: ValueKey('art-${track.id}'),
                                        tag: 'now-playing-art',
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              26,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: palette.primary
                                                    .withValues(alpha: 0.35),
                                                blurRadius: 48,
                                                offset: const Offset(0, 20),
                                              ),
                                            ],
                                          ),
                                          child: ArtworkView(
                                            artworkKey: track.artworkKey,
                                            size: artSize,
                                            radius: 26,
                                            semanticLabel:
                                                '${track.title} cover art',
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 30),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.page,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  track.title,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: text.headlineMedium,
                                                ),
                                                const SizedBox(height: 5),
                                                GestureDetector(
                                                  onTap: track.artistKey.isEmpty
                                                      ? null
                                                      : () =>
                                                            Navigator.of(
                                                              context,
                                                            ).push(
                                                              groovyArtistRoute(
                                                                track.artistKey,
                                                              ),
                                                            ),
                                                  child: Text(
                                                    track.displayArtist,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: text.titleMedium
                                                        ?.copyWith(
                                                          color: scheme
                                                              .onSurfaceVariant,
                                                        ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            onPressed: () async {
                                              setState(
                                                () => _favorite = !_favorite,
                                              );
                                              await ref
                                                  .read(servicesProvider)
                                                  .library
                                                  .setFavorite(
                                                    track.id,
                                                    _favorite,
                                                  );
                                            },
                                            tooltip: _favorite
                                                ? 'Remove from favorites'
                                                : 'Add to favorites',
                                            icon: AnimatedSwitcher(
                                              duration: AppMotion.fast,
                                              child: Icon(
                                                _favorite
                                                    ? Icons.favorite_rounded
                                                    : Icons
                                                          .favorite_border_rounded,
                                                key: ValueKey(_favorite),
                                                color: _favorite
                                                    ? scheme.primary
                                                    : scheme.onSurfaceVariant,
                                                size: 26,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.page,
                                      ),
                                      child: Column(
                                        children: [
                                          SliderTheme(
                                            data: SliderTheme.of(context).copyWith(
                                              trackHeight: 3,
                                              thumbShape:
                                                  const RoundSliderThumbShape(
                                                    enabledThumbRadius: 6,
                                                  ),
                                              overlayShape:
                                                  const RoundSliderOverlayShape(
                                                    overlayRadius: 18,
                                                  ),
                                            ),
                                            child: Slider(
                                              value: position.inMilliseconds
                                                  .clamp(0, maxMs)
                                                  .toDouble(),
                                              max: maxMs,
                                              onChanged: (value) => setState(
                                                () => _dragValue = value,
                                              ),
                                              onChangeEnd: (value) async {
                                                await service.seek(
                                                  Duration(
                                                    milliseconds: value.round(),
                                                  ),
                                                );
                                                if (mounted) {
                                                  setState(
                                                    () => _dragValue = null,
                                                  );
                                                }
                                              },
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  formatDuration(position),
                                                  style: text.bodySmall?.copyWith(
                                                    fontFeatures: const [
                                                      FontFeature.tabularFigures(),
                                                    ],
                                                  ),
                                                ),
                                                Text(
                                                  '-${formatDuration(duration - position < Duration.zero ? Duration.zero : duration - position)}',
                                                  style: text.bodySmall?.copyWith(
                                                    fontFeatures: const [
                                                      FontFeature.tabularFigures(),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    _Controls(service: service, snap: snap),
                                    const SizedBox(height: 18),
                                    _BottomActions(
                                      service: service,
                                      track: track,
                                    ),
                                    const SizedBox(height: 18),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.track,
    required this.onClose,
    required this.onMore,
  });

  final Track track;
  final VoidCallback onClose;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 2, 8, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: onClose,
            tooltip: 'Close player',
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  'NOW PLAYING',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.6,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  track.displayAlbum,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onMore,
            tooltip: 'Track actions',
            icon: const Icon(Icons.more_horiz_rounded),
          ),
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.service, required this.snap});
  final PlaybackService service;
  final PlaybackSnapshot snap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _SmallControl(
            icon: Icons.shuffle_rounded,
            active: snap.shuffle,
            tooltip: snap.shuffle ? 'Shuffle on' : 'Shuffle off',
            onTap: service.toggleShuffle,
          ),
          _SmallControl(
            icon: Icons.skip_previous_rounded,
            size: 34,
            tooltip: 'Previous',
            onTap: service.previous,
          ),
          _PlayButton(service: service, snap: snap),
          _SmallControl(
            icon: Icons.skip_next_rounded,
            size: 34,
            tooltip: 'Next',
            onTap: service.next,
          ),
          _SmallControl(
            icon: switch (snap.repeat) {
              PlaybackRepeatMode.off => Icons.repeat_rounded,
              PlaybackRepeatMode.all => Icons.repeat_rounded,
              PlaybackRepeatMode.one => Icons.repeat_one_rounded,
            },
            active: snap.repeat != PlaybackRepeatMode.off,
            tooltip: switch (snap.repeat) {
              PlaybackRepeatMode.off => 'Repeat off',
              PlaybackRepeatMode.all => 'Repeat queue',
              PlaybackRepeatMode.one => 'Repeat track',
            },
            onTap: service.cycleRepeat,
          ),
        ],
      ),
    );
  }
}

class _SmallControl extends StatelessWidget {
  const _SmallControl({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.active = false,
    this.size = 24,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final bool active;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      iconSize: size,
      color: active ? scheme.primary : scheme.onSurfaceVariant,
      icon: Icon(icon),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.service, required this.snap});
  final PlaybackService service;
  final PlaybackSnapshot snap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: snap.playing ? 'Pause' : 'Play',
      child: GestureDetector(
        onTap: service.toggle,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            color: scheme.onSurface,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: scheme.onSurface.withValues(alpha: 0.18),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: AppMotion.fast,
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: snap.buffering
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: CircularProgressIndicator(
                      key: const ValueKey('buffering'),
                      strokeWidth: 2.4,
                      color: scheme.surface,
                    ),
                  )
                : Icon(
                    snap.playing
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    key: ValueKey(snap.playing),
                    size: 38,
                    color: scheme.surface,
                  ),
          ),
        ),
      ),
    );
  }
}

class _BottomActions extends ConsumerWidget {
  const _BottomActions({required this.service, required this.track});
  final PlaybackService service;
  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Row(
        children: [
          Expanded(
            child: _BottomAction(
              icon: Icons.queue_music_rounded,
              label: 'Queue',
              onTap: () => showQueueSheet(context, ref),
            ),
          ),
          Expanded(
            child: _BottomAction(
              icon: Icons.lyrics_outlined,
              label: 'Lyrics',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => LyricsScreen(track: track)),
              ),
            ),
          ),
          Expanded(
            child: _BottomAction(
              icon: Icons.equalizer_rounded,
              label: 'Equalizer',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EqualizerScreen()),
              ),
            ),
          ),
          Expanded(
            child: _BottomAction(
              icon: Icons.bedtime_outlined,
              label: 'Sleep',
              onTap: () => _showSleepTimer(context, service),
            ),
          ),
          Expanded(
            child: _BottomAction(
              icon: Icons.info_outline_rounded,
              label: 'Info',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => TrackInfoScreen(track: track),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomAction extends StatelessWidget {
  const _BottomAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Column(
          children: [
            Icon(
              icon,
              size: 21,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showSleepTimer(BuildContext context, PlaybackService service) {
  return showGroovySheet(
    context,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetHeading(title: 'Sleep timer'),
        if (service.snapshot.value.sleepDeadline != null)
          ListTile(
            leading: const Icon(Icons.bedtime_off_rounded),
            title: const Text('Turn off timer'),
            subtitle: Text(
              'Stops at ${TimeOfDay.fromDateTime(service.snapshot.value.sleepDeadline!).format(context)}',
            ),
            onTap: () {
              service.cancelSleepTimer();
              Navigator.pop(context);
            },
          ),
        for (final minutes in const [15, 30, 45, 60, 90])
          ListTile(
            leading: const Icon(Icons.timelapse_rounded),
            title: Text('$minutes minutes'),
            onTap: () {
              service.startSleepTimer(Duration(minutes: minutes));
              Navigator.pop(context);
              showGroovySnackBar(
                context,
                'Sleep timer set for $minutes minutes',
              );
            },
          ),
        const SizedBox(height: 16),
      ],
    ),
  );
}
