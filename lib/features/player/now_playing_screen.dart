import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/groovy_interaction.dart';
import '../../domain/models.dart';
import '../../playback/audio_engine.dart';
import '../../playback/playback_service.dart';
import '../equalizer/equalizer_screen.dart';
import '../metadata/track_info_screen.dart';
import 'lyrics_screen.dart';
import 'mini_player.dart';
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
        final palette =
            ref.watch(artworkPaletteProvider(track.artworkKey)).value ??
            ArtworkPalette.fallback;
        final scheme = Theme.of(context).colorScheme;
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
                  duration: AppMotion.scale(
                    context,
                    const Duration(milliseconds: 650),
                  ),
                  curve: AppMotion.emphasized,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.alphaBlend(
                          palette.primary.withValues(alpha: 0.40),
                          scheme.surface,
                        ),
                        Color.alphaBlend(
                          palette.secondary.withValues(alpha: 0.46),
                          scheme.surface,
                        ),
                        scheme.surface,
                      ],
                      stops: const [0, 0.52, 1],
                    ),
                  ),
                ),
                SafeArea(
                  child: FocusTraversalGroup(
                    policy: OrderedTraversalPolicy(),
                    child: Column(
                      children: [
                        FocusTraversalOrder(
                          order: NumericFocusOrder(0),
                          child: _TopBar(
                            track: track,
                            onClose: () => Navigator.of(context).maybePop(),
                            onMore: () => showTrackActions(context, ref, track),
                          ),
                        ),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final wide = constraints.maxWidth >= 720;
                              final artSize = wide
                                  ? math
                                        .min(
                                          constraints.maxWidth * 0.36,
                                          constraints.maxHeight - 150,
                                        )
                                        .clamp(220.0, 420.0)
                                  : math.min(
                                      constraints.maxWidth - 68,
                                      math.min(
                                        380.0,
                                        constraints.maxHeight *
                                            (constraints.maxHeight < 640
                                                ? 0.36
                                                : 0.46),
                                      ),
                                    );
                              final artwork = _Artwork(
                                track: track,
                                size: artSize,
                                palette: palette,
                                onNext: service.next,
                                onPrevious: service.previous,
                              );
                              final details = _Details(
                                track: track,
                                snap: snap,
                                service: service,
                                palette: palette,
                                favorite: _favorite,
                                position: position,
                                duration: duration,
                                maxMs: maxMs,
                                onSeekDrag: (value) =>
                                    setState(() => _dragValue = value),
                                onSeekEnd: (value) async {
                                  await service.seek(
                                    Duration(milliseconds: value.round()),
                                  );
                                  if (mounted) {
                                    setState(() => _dragValue = null);
                                  }
                                },
                                onToggleFavorite: () async {
                                  final next = !_favorite;
                                  setState(() => _favorite = next);
                                  GroovyHaptics.toggle();
                                  await ref
                                      .read(servicesProvider)
                                      .library
                                      .setFavorite(track.id, next);
                                },
                                onMore: () =>
                                    showTrackActions(context, ref, track),
                              );
                              if (wide) {
                                return Center(
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.fromLTRB(
                                      32,
                                      8,
                                      32,
                                      24,
                                    ),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 1000,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          FocusTraversalOrder(
                                            order:
                                                NumericFocusOrder(1),
                                            child: Expanded(
                                              child: Center(child: artwork),
                                            ),
                                          ),
                                          const SizedBox(width: 44),
                                          FocusTraversalOrder(
                                            order:
                                                NumericFocusOrder(2),
                                            child: Expanded(child: details),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }
                              return SingleChildScrollView(
                                physics: const ClampingScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
                                child: Column(
                                  children: [
                                    FocusTraversalOrder(
                                      order: NumericFocusOrder(1),
                                      child: artwork,
                                    ),
                                    SizedBox(
                                      height: constraints.maxHeight < 660
                                          ? 22
                                          : 30,
                                    ),
                                    FocusTraversalOrder(
                                      order: NumericFocusOrder(2),
                                      child: details,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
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

class _Artwork extends StatelessWidget {
  const _Artwork({
    required this.track,
    required this.size,
    required this.palette,
    required this.onNext,
    required this.onPrevious,
  });

  final Track track;
  final double size;
  final ArtworkPalette palette;
  final VoidCallback onNext;
  final VoidCallback onPrevious;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity < -420) {
          GroovyHaptics.tap();
          onNext();
        } else if (velocity > 420) {
          GroovyHaptics.tap();
          onPrevious();
        }
      },
      child: Hero(
        tag: nowPlayingArtTag,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: palette.primary.withValues(alpha: 0.38),
                blurRadius: 54,
                offset: const Offset(0, 22),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: AppMotion.scale(context, AppMotion.medium),
            switchInCurve: AppMotion.curve,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween(begin: 0.96, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: ArtworkView(
              key: ValueKey(track.id),
              artworkKey: track.artworkKey,
              size: size,
              radius: 26,
              semanticLabel: '${track.title} cover art',
            ),
          ),
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({
    required this.track,
    required this.snap,
    required this.service,
    required this.palette,
    required this.favorite,
    required this.position,
    required this.duration,
    required this.maxMs,
    required this.onSeekDrag,
    required this.onSeekEnd,
    required this.onToggleFavorite,
    required this.onMore,
  });

  final Track track;
  final PlaybackSnapshot snap;
  final PlaybackService service;
  final ArtworkPalette palette;
  final bool favorite;
  final Duration position;
  final Duration duration;
  final double maxMs;
  final ValueChanged<double> onSeekDrag;
  final ValueChanged<double> onSeekEnd;
  final VoidCallback onToggleFavorite;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final remaining = duration - position < Duration.zero
        ? Duration.zero
        : duration - position;
    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FocusTraversalOrder(
              order: NumericFocusOrder(0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.headlineMedium,
                        ),
                        const SizedBox(height: 5),
                        Semantics(
                          button: track.artistKey.isNotEmpty,
                          label: 'View artist ${track.displayArtist}',
                          child: InkWell(
                            onTap: track.artistKey.isEmpty
                                ? null
                                : () =>
                                      Navigator.of(context)
                                          .push(groovyArtistRoute(track.artistKey)),
                            borderRadius: BorderRadius.circular(6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      track.displayArtist,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.titleMedium?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  if (track.artistKey.isNotEmpty) ...[
                                    const SizedBox(width: 3),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 17,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  FocusTraversalOrder(
                    order: NumericFocusOrder(1),
                    child: IconButton(
                      onPressed: onToggleFavorite,
                      tooltip: favorite
                          ? 'Remove from favorites'
                          : 'Add to favorites',
                      icon: AnimatedSwitcher(
                        duration: AppMotion.fast,
                        transitionBuilder: (child, animation) => ScaleTransition(
                          scale: Tween(begin: 0.7, end: 1.0).animate(animation),
                          child: child,
                        ),
                        child: Icon(
                          favorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          key: ValueKey(favorite),
                          color: favorite
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                          size: 27,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            FocusTraversalOrder(
              order: NumericFocusOrder(2),
              child: Semantics(
                slider: true,
                label: 'Playback position',
                value:
                    '${formatDuration(position)} of ${formatDuration(duration)}',
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6),
                    overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 18),
                  ),
                  child: Slider(
                    value: position.inMilliseconds.clamp(0, maxMs).toDouble(),
                    max: maxMs,
                    onChanged: onSeekDrag,
                    onChangeEnd: onSeekEnd,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: [
                  Text(
                    formatDuration(position),
                    style: text.bodySmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '-${formatDuration(remaining)}',
                    style: text.bodySmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            FocusTraversalOrder(
              order: NumericFocusOrder(3),
              child: _Controls(service: service, snap: snap),
            ),
            const SizedBox(height: 18),
            FocusTraversalOrder(
              order: NumericFocusOrder(4),
              child: _ActionBar(service: service, track: track, onMore: onMore),
            ),
          ],
        ),
      ),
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
    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          FocusTraversalOrder(
            order: NumericFocusOrder(0),
            child: _SmallControl(
              icon: Icons.shuffle_rounded,
              active: snap.shuffle,
              tooltip: snap.shuffle ? 'Shuffle on' : 'Shuffle off',
              onTap: () {
                GroovyHaptics.toggle();
                service.toggleShuffle();
              },
            ),
          ),
          FocusTraversalOrder(
            order: NumericFocusOrder(1),
            child: _SmallControl(
              icon: Icons.skip_previous_rounded,
              size: 36,
              tooltip: 'Previous',
              onTap: service.previous,
            ),
          ),
          FocusTraversalOrder(
            order: NumericFocusOrder(2),
            child: _PlayButton(service: service, snap: snap),
          ),
          FocusTraversalOrder(
            order: NumericFocusOrder(3),
            child: _SmallControl(
              icon: Icons.skip_next_rounded,
              size: 36,
              tooltip: 'Next',
              onTap: service.next,
            ),
          ),
          FocusTraversalOrder(
            order: NumericFocusOrder(4),
            child: _SmallControl(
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
              onTap: () {
                GroovyHaptics.toggle();
                service.cycleRepeat();
              },
            ),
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
    this.size = 25,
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
      style: IconButton.styleFrom(
        backgroundColor: active
            ? scheme.primary.withValues(alpha: 0.14)
            : Colors.transparent,
      ),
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
    return Pressable(
      onTap: service.toggle,
      borderRadius: BorderRadius.circular(40),
      semanticLabel: snap.playing ? 'Pause' : 'Play',
      child: AnimatedContainer(
        duration: AppMotion.scale(context, AppMotion.fast),
        width: 74,
        height: 74,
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
          duration: AppMotion.scale(context, AppMotion.fast),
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
                  snap.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  key: ValueKey(snap.playing),
                  size: 38,
                  color: scheme.surface,
                ),
        ),
      ),
    );
  }
}

class _ActionBar extends ConsumerWidget {
  const _ActionBar({
    required this.service,
    required this.track,
    required this.onMore,
  });
  final PlaybackService service;
  final Track track;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(AppRadii.xl),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
            width: 0.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Expanded(
                child: FocusTraversalOrder(
                  order: NumericFocusOrder(0),
                  child: _BottomAction(
                    icon: Icons.queue_music_rounded,
                    label: 'Queue',
                    onTap: () => showQueueSheet(context, ref),
                  ),
                ),
              ),
              Expanded(
                child: FocusTraversalOrder(
                  order: NumericFocusOrder(1),
                  child: _BottomAction(
                    icon: Icons.lyrics_outlined,
                    label: 'Lyrics',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => LyricsScreen(track: track)),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: FocusTraversalOrder(
                  order: NumericFocusOrder(2),
                  child: _BottomAction(
                    icon: Icons.equalizer_rounded,
                    label: 'Equalizer',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const EqualizerScreen()),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: FocusTraversalOrder(
                  order: NumericFocusOrder(3),
                  child: _BottomAction(
                    icon: Icons.bedtime_outlined,
                    label: 'Sleep',
                    onTap: () => _showSleepTimer(context, service),
                  ),
                ),
              ),
              Expanded(
                child: FocusTraversalOrder(
                  order: NumericFocusOrder(4),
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
              ),
            ],
          ),
        ),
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
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: () {
          GroovyHaptics.tap();
          onTap();
        },
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
          child: Column(
            children: [
              Icon(icon, size: 21, color: scheme.onSurfaceVariant),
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
