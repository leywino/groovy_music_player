import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/groove.dart';
import '../../core/widgets/groovy_interaction.dart';
import '../../playback/audio_engine.dart';
import '../../playback/playback_service.dart';
import 'now_playing_screen.dart';

/// Shared-element tag for the artwork that flies between the mini player and
/// the full-screen player.
const nowPlayingArtTag = 'now-playing-art';

class MiniPlayer extends ConsumerStatefulWidget {
  const MiniPlayer({super.key});

  @override
  ConsumerState<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends ConsumerState<MiniPlayer> {
  late final PlaybackService _service;
  PlaybackSnapshot _snap = const PlaybackSnapshot();
  String _signature = '';

  /// Ignore position ticks; the progress ring listens on its own.
  static String _signatureOf(PlaybackSnapshot snap) => [
    snap.current?.id,
    snap.playing,
    snap.buffering,
    snap.queueLength,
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

  void _open() {
    GroovyHaptics.tap();
    Navigator.of(context).push(nowPlayingRoute(const NowPlayingScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final track = _snap.current;
    return AnimatedSize(
      duration: AppMotion.scale(context, AppMotion.medium),
      curve: AppMotion.curve,
      alignment: Alignment.bottomCenter,
      child: track == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Semantics(
                button: true,
                label: 'Open player',
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.55),
                      width: 0.6,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: GestureDetector(
                    onVerticalDragEnd: (details) {
                      if ((details.primaryVelocity ?? 0) < -280) _open();
                    },
                    child: Material(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(23),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _open,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(7, 7, 3, 7),
                          child: Row(
                            children: [
                              Hero(
                                tag: nowPlayingArtTag,
                                child: ValueListenableBuilder<PlaybackSnapshot>(
                                  valueListenable: _service.snapshot,
                                  builder: (context, snap, _) =>
                                      GrooveProgressRing(
                                        progress: snap.progress,
                                        size: 50,
                                        strokeWidth: 3,
                                        trackColor: scheme.onSurface.withValues(
                                          alpha: 0.16,
                                        ),
                                        child: ArtworkView(
                                          artworkKey: track.artworkKey,
                                          size: 41,
                                          radius: 11,
                                          semanticLabel:
                                              '${track.title} cover art',
                                        ),
                                      ),
                                ),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: AnimatedSwitcher(
                                  duration: AppMotion.scale(
                                    context,
                                    AppMotion.fast,
                                  ),
                                  switchInCurve: AppMotion.curve,
                                  transitionBuilder: (child, animation) =>
                                      FadeTransition(
                                        opacity: animation,
                                        child: SlideTransition(
                                          position: Tween<Offset>(
                                            begin: const Offset(0, 0.18),
                                            end: Offset.zero,
                                          ).animate(animation),
                                          child: child,
                                        ),
                                      ),
                                  child: Column(
                                    key: ValueKey(track.id),
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        track.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: text.titleSmall,
                                      ),
                                      const SizedBox(height: 1),
                                      Row(
                                        children: [
                                          if (_snap.playing)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                right: 5,
                                              ),
                                              child: GrooveMark(
                                                size: 9,
                                                thickness: 1.3,
                                                color: scheme.primary,
                                              ),
                                            ),
                                          Expanded(
                                            child: Text(
                                              track.displayArtist,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: text.bodySmall,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: _snap.buffering
                                    ? null
                                    : _service.toggle,
                                tooltip: _snap.playing ? 'Pause' : 'Play',
                                icon: _snap.buffering
                                    ? const SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : AnimatedSwitcher(
                                        duration: AppMotion.fast,
                                        transitionBuilder: (child, animation) =>
                                            ScaleTransition(
                                              scale: animation,
                                              child: child,
                                            ),
                                        child: Icon(
                                          _snap.playing
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          key: ValueKey(_snap.playing),
                                          size: 27,
                                        ),
                                      ),
                              ),
                              IconButton(
                                onPressed: _service.next,
                                tooltip: 'Next track',
                                icon: const Icon(
                                  Icons.skip_next_rounded,
                                  size: 25,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// Bottom host for the mini player on pushed screens. Keeps safe-area spacing
/// consistent and collapses to nothing when playback has no track.
class MiniPlayerBar extends StatelessWidget {
  const MiniPlayerBar({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(top: false, child: MiniPlayer());
  }
}
