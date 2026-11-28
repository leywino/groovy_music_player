import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/groovy_interaction.dart';
import '../../playback/audio_engine.dart';
import 'now_playing_screen.dart';

/// Shared-element tag for the artwork that flies between the mini player and
/// the full-screen player.
const nowPlayingArtTag = 'now-playing-art';

class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(playbackProvider);
    return ValueListenableBuilder<PlaybackSnapshot>(
      valueListenable: service.snapshot,
      builder: (context, snap, _) {
        final track = snap.current;
        return AnimatedSize(
          duration: AppMotion.scale(context, AppMotion.medium),
          curve: AppMotion.curve,
          alignment: Alignment.bottomCenter,
          child: track == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                  child: Semantics(
                    button: true,
                    label: 'Open player',
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outlineVariant
                              .withValues(alpha: 0.6),
                          width: 0.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.10),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: GestureDetector(
                        onVerticalDragEnd: (details) {
                          if ((details.primaryVelocity ?? 0) < -280) {
                            Navigator.of(
                              context,
                            ).push(nowPlayingRoute(const NowPlayingScreen()));
                          }
                        },
                        child: Material(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerLow,
                          borderRadius: BorderRadius.circular(20),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              GroovyHaptics.tap();
                              Navigator.of(
                                context,
                              ).push(nowPlayingRoute(const NowPlayingScreen()));
                            },
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  height: 2.5,
                                  child: ExcludeSemantics(
                                    child: LinearProgressIndicator(
                                      value: snap.progress.clamp(0.0, 1.0),
                                      backgroundColor: Colors.transparent,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    8,
                                    8,
                                    4,
                                    8,
                                  ),
                                  child: Row(
                                    children: [
                                      Hero(
                                        tag: nowPlayingArtTag,
                                        child: ArtworkView(
                                          artworkKey: track.artworkKey,
                                          size: 44,
                                          radius: 10,
                                          semanticLabel:
                                              '${track.title} cover art',
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: AnimatedSwitcher(
                                          duration: AppMotion.scale(
                                            context,
                                            AppMotion.fast,
                                          ),
                                          switchInCurve: AppMotion.curve,
                                          transitionBuilder:
                                              (child, animation) =>
                                                  FadeTransition(
                                                    opacity: animation,
                                                    child: SlideTransition(
                                                      position: Tween<Offset>(
                                                        begin: const Offset(
                                                          0,
                                                          0.18,
                                                        ),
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
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleSmall,
                                              ),
                                              const SizedBox(height: 1),
                                              Text(
                                                track.displayArtist,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: snap.buffering
                                            ? null
                                            : service.toggle,
                                        tooltip: snap.playing
                                            ? 'Pause'
                                            : 'Play',
                                        icon: snap.buffering
                                            ? const SizedBox.square(
                                                dimension: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                              )
                                            : AnimatedSwitcher(
                                                duration: AppMotion.fast,
                                                transitionBuilder:
                                                    (child, animation) =>
                                                        ScaleTransition(
                                                          scale: animation,
                                                          child: child,
                                                        ),
                                                child: Icon(
                                                  snap.playing
                                                      ? Icons.pause_rounded
                                                      : Icons
                                                            .play_arrow_rounded,
                                                  key: ValueKey(snap.playing),
                                                  size: 27,
                                                ),
                                              ),
                                      ),
                                      IconButton(
                                        onPressed: service.next,
                                        tooltip: 'Next track',
                                        icon: const Icon(
                                          Icons.skip_next_rounded,
                                          size: 25,
                                        ),
                                      ),
                                    ],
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
        );
      },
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
