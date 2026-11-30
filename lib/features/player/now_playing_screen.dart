import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/groove.dart';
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
  late final PlaybackService _service;
  PlaybackSnapshot _snap = const PlaybackSnapshot();
  String _signature = '';
  bool _favorite = false;
  int? _favoriteTrackId;

  /// Everything that affects the layout apart from the position tick. Keeping
  /// the signature stable means the ~5 Hz position stream only repaints the
  /// seek widget instead of the artwork, palette and controls.
  static String _signatureOf(PlaybackSnapshot snap) => [
    snap.current?.id,
    snap.playing,
    snap.buffering,
    snap.shuffle,
    snap.repeat.index,
    snap.queueLength,
    snap.sleepDeadline?.millisecondsSinceEpoch,
    snap.error,
  ].join('|');

  @override
  void initState() {
    super.initState();
    _service = ref.read(playbackProvider);
    _snap = _service.snapshot.value;
    _signature = _signatureOf(_snap);
    _service.snapshot.addListener(_onSnapshot);
  }

  void _onSnapshot() {
    final next = _service.snapshot.value;
    final signature = _signatureOf(next);
    if (signature == _signature) return;
    _signature = signature;
    if (!mounted) return;
    setState(() => _snap = next);
  }

  @override
  void dispose() {
    _service.snapshot.removeListener(_onSnapshot);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final track = _snap.current;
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
                      palette.primary.withValues(alpha: 0.38),
                      scheme.surface,
                    ),
                    Color.alphaBlend(
                      palette.secondary.withValues(alpha: 0.44),
                      scheme.surface,
                    ),
                    scheme.surface,
                  ],
                  stops: const [0, 0.52, 1],
                ),
              ),
            ),
            GrooveAura(child: const SizedBox.expand()),
            SafeArea(
              child: FocusTraversalGroup(
                policy: OrderedTraversalPolicy(),
                child: Column(
                  children: [
                    FocusTraversalOrder(
                      order: NumericFocusOrder(0),
                      child: _TopBar(
                        track: track,
                        playing: _snap.playing,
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
                                      constraints.maxWidth * 0.34,
                                      constraints.maxHeight - 175,
                                    )
                                    .clamp(190.0, 400.0)
                              : math.min(
                                  constraints.maxWidth - 100,
                                  math.min(
                                    372.0,
                                    constraints.maxHeight *
                                        (constraints.maxHeight < 640
                                            ? 0.33
                                            : 0.43),
                                  ),
                                );
                          final artwork = _Artwork(
                            track: track,
                            size: artSize,
                            palette: palette,
                            onNext: _service.next,
                            onPrevious: _service.previous,
                          );
                          final details = _Details(
                            track: track,
                            snap: _snap,
                            service: _service,
                            favorite: _favorite,
                            onToggleFavorite: () async {
                              final next = !_favorite;
                              setState(() => _favorite = next);
                              GroovyHaptics.toggle();
                              await ref
                                  .read(servicesProvider)
                                  .library
                                  .setFavorite(track.id, next);
                            },
                            onMore: () => showTrackActions(context, ref, track),
                          );
                          if (wide) {
                            return Center(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(
                                  32,
                                  4,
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
                                        order: NumericFocusOrder(1),
                                        child: Expanded(
                                          child: Center(child: artwork),
                                        ),
                                      ),
                                      const SizedBox(width: 44),
                                      FocusTraversalOrder(
                                        order: NumericFocusOrder(2),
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
                            padding: const EdgeInsets.fromLTRB(0, 2, 0, 24),
                            child: Column(
                              children: [
                                FocusTraversalOrder(
                                  order: NumericFocusOrder(1),
                                  child: artwork,
                                ),
                                SizedBox(
                                  height: constraints.maxHeight < 660 ? 18 : 26,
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
        child: GroovePlatter(
          size: size,
          spread: 14,
          color: palette.primary.withValues(alpha: 0.55),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: palette.primary.withValues(alpha: 0.34),
                  blurRadius: 40,
                  offset: const Offset(0, 18),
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
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({
    required this.track,
    required this.snap,
    required this.service,
    required this.favorite,
    required this.onToggleFavorite,
    required this.onMore,
  });

  final Track track;
  final PlaybackSnapshot snap;
  final PlaybackService service;
  final bool favorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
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
                crossAxisAlignment: CrossAxisAlignment.start,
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
                        const SizedBox(height: 4),
                        Semantics(
                          button: track.artistKey.isNotEmpty,
                          label: 'View artist ${track.displayArtist}',
                          child: InkWell(
                            onTap: track.artistKey.isEmpty
                                ? null
                                : () => Navigator.of(context)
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
                                      style: text.titleSmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  if (track.artistKey.isNotEmpty) ...[
                                    const SizedBox(width: 3),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 16,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _TrackFacts(track: track),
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
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(
                              scale: Tween(
                                begin: 0.7,
                                end: 1.0,
                              ).animate(animation),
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
            const SizedBox(height: 6),
            _SeekBar(service: service),
            const SizedBox(height: 2),
            _Controls(service: service, snap: snap),
            const SizedBox(height: 18),
            _ActionBar(service: service, track: track, onMore: onMore),
          ],
        ),
      ),
    );
  }
}

/// Format and quality facts for the current file, shown only when the tags
/// actually carry them.
class _TrackFacts extends StatelessWidget {
  const _TrackFacts({required this.track});

  final Track track;

  @override
  Widget build(BuildContext context) {
    final format = track.format.trim();
    final lossless = const {
      'flac',
      'alac',
      'wav',
      'aiff',
      'aif',
      'ape',
      'dsf',
    }.contains(format.toLowerCase());
    final rate = track.sampleRate > 0
        ? '${(track.sampleRate / 1000).round()} kHz'
        : null;
    final bitrate = track.bitrate > 0
        ? '${(track.bitrate / 1000).round()} kbps'
        : null;
    final tags = <Widget>[
      if (lossless)
        const GrooveTag(
          label: 'Lossless',
          icon: Icons.hd_rounded,
          accent: true,
        ),
      if (format.isNotEmpty && !lossless)
        GrooveTag(label: format.toUpperCase()),
      if (bitrate != null) GrooveTag(label: bitrate),
      if (rate != null) GrooveTag(label: rate),
    ];
    if (tags.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: 6, runSpacing: 6, children: tags);
  }
}

/// Position-driven slice of the player. Owns its own listener so tick updates
/// never rebuild the artwork, palette or the rest of the screen.
class _SeekBar extends StatefulWidget {
  const _SeekBar({required this.service});

  final PlaybackService service;

  @override
  State<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<_SeekBar> {
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder<PlaybackSnapshot>(
      valueListenable: widget.service.snapshot,
      builder: (context, snap, _) {
        final track = snap.current;
        if (track == null) return const SizedBox.shrink();
        final duration = snap.duration.inMilliseconds == 0
            ? track.duration
            : snap.duration;
        final position = _dragValue == null
            ? snap.position
            : Duration(milliseconds: _dragValue!.round());
        final maxMs = math.max(duration.inMilliseconds, 1).toDouble();
        final remaining = duration - position < Duration.zero
            ? Duration.zero
            : duration - position;
        return RepaintBoundary(
          child: Column(
            children: [
              FocusTraversalOrder(
                order: NumericFocusOrder(2),
                child: Semantics(
                  slider: true,
                  label: 'Playback position',
                  value:
                      '${formatDuration(position)} of ${formatDuration(duration)}',
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 4,
                      trackShape: const GrooveSliderTrackShape(),
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 22,
                      ),
                    ),
                    child: Slider(
                      value: position.inMilliseconds.clamp(0, maxMs).toDouble(),
                      max: maxMs,
                      onChanged: (value) => setState(() => _dragValue = value),
                      onChangeEnd: (value) async {
                        await widget.service.seek(
                          Duration(milliseconds: value.round()),
                        );
                        if (mounted) setState(() => _dragValue = null);
                      },
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    Text(
                      formatDuration(position),
                      style: text.bodySmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: scheme.onSurface,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '−${formatDuration(remaining)}',
                      style: text.bodySmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.track,
    required this.playing,
    required this.onClose,
    required this.onMore,
  });

  final Track track;
  final bool playing;
  final VoidCallback onClose;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 2, 6, 0),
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
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 5, 11, 5),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.55),
                      width: 0.6,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _PulseDot(active: playing),
                      const SizedBox(width: 7),
                      Text(
                        'NOW PLAYING',
                        style: text.labelSmall?.copyWith(
                          letterSpacing: 1.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  track.displayAlbum,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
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

/// A single kept-alive dot that breathes while audio is playing and stops
/// completely when paused, respecting reduced motion.
class _PulseDot extends StatefulWidget {
  const _PulseDot({required this.active});

  final bool active;

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _PulseDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _sync();
  }

  void _sync() {
    final animate =
        widget.active &&
        !(MediaQuery.maybeOf(context)?.disableAnimations ?? false);
    if (animate) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, _) {
          final t = _controller.value;
          return Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(
                alpha: widget.active ? 0.6 + 0.4 * t : 0.3,
              ),
              boxShadow: widget.active
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.35 * t),
                        blurRadius: 7,
                        spreadRadius: 1.5 * t,
                      ),
                    ]
                  : null,
            ),
          );
        },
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
      child: SizedBox.square(
        dimension: 84,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Platter ring that frames the transport control.
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: scheme.primary.withValues(alpha: 0.32),
                  width: 1,
                ),
              ),
            ),
            AnimatedContainer(
              duration: AppMotion.scale(context, AppMotion.fast),
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: scheme.onSurface,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: scheme.onSurface.withValues(alpha: 0.18),
                    blurRadius: 20,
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
                        snap.playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        key: ValueKey(snap.playing),
                        size: 36,
                        color: scheme.surface,
                      ),
              ),
            ),
          ],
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
          color: scheme.surfaceContainerLow.withValues(alpha: 0.62),
          borderRadius: BorderRadius.circular(AppRadii.xl),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
            width: 0.6,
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
                      MaterialPageRoute(
                        builder: (_) => LyricsScreen(track: track),
                      ),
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
                      MaterialPageRoute(
                        builder: (_) => const EqualizerScreen(),
                      ),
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
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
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
