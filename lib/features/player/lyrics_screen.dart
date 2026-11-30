import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/common.dart';
import '../../domain/lyrics.dart';
import '../../domain/models.dart';
import '../../playback/audio_engine.dart';
import '../metadata/track_info_screen.dart';

class LyricsScreen extends ConsumerStatefulWidget {
  const LyricsScreen({super.key, required this.track});

  final Track track;

  @override
  ConsumerState<LyricsScreen> createState() => _LyricsScreenState();
}

class _LyricsScreenState extends ConsumerState<LyricsScreen> {
  final _controller = ScrollController();
  final _lineKeys = <GlobalKey>[];
  late final ParsedLyrics _lyrics = parseLyrics(widget.track.lyrics);
  int? _active;

  @override
  void initState() {
    super.initState();
    _lineKeys.addAll(List.generate(_lyrics.lines.length, (_) => GlobalKey()));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _follow(int? active) {
    if (active == null || active == _active) return;
    _active = active;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final context = _lineKeys[active].currentContext;
      if (context == null) return;
      Scrollable.ensureVisible(
        context,
        alignment: 0.38,
        duration: AppMotion.scale(context, AppMotion.medium),
        curve: AppMotion.curve,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.read(servicesProvider).playback;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: ArtworkBackdrop(
        artworkKey: widget.track.artworkKey,
        blur: 64,
        opacity: 0.35,
        child: ColoredBox(
          color: scheme.surface.withValues(alpha: 0.82),
          child: SafeArea(
            child: FocusTraversalGroup(
              policy: OrderedTraversalPolicy(),
              child: Column(
                children: [
                  FocusTraversalOrder(
                    order: NumericFocusOrder(0),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                      child: Row(
                        children: [
                          FocusTraversalOrder(
                            order: NumericFocusOrder(0),
                            child: IconButton(
                              tooltip: 'Back',
                              onPressed: () => Navigator.of(context).maybePop(),
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  'LYRICS',
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        letterSpacing: 2,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${widget.track.title} · ${widget.track.displayArtist}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if (!_lyrics.isEmpty && _lyrics.synced)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 3),
                                    child: Text(
                                      'Tap a line to seek',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          FocusTraversalOrder(
                            order: NumericFocusOrder(1),
                            child: IconButton(
                              tooltip: 'Track information',
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      TrackInfoScreen(track: widget.track),
                                ),
                              ),
                              icon: const Icon(Icons.info_outline_rounded),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: _lyrics.isEmpty
                        ? FocusTraversalOrder(
                            order: NumericFocusOrder(1),
                            child: const EmptyState(
                              icon: Icons.lyrics_outlined,
                              title: 'No lyrics yet',
                              message: 'Embedded lyrics and LRC tags appear here automatically.',
                            ),
                          )
                        : ValueListenableBuilder<PlaybackSnapshot>(
                            valueListenable: service.snapshot,
                            builder: (context, snapshot, _) {
                              final active = _lyrics.synced
                                  ? _lyrics.indexAt(snapshot.position)
                                  : null;
                              _follow(active);
                              return FocusTraversalGroup(
                                policy: OrderedTraversalPolicy(),
                                child: ListView.builder(
                                  controller: _controller,
                                  padding: const EdgeInsets.fromLTRB(
                                    28,
                                    12,
                                    28,
                                    96,
                                  ),
                                  itemCount: _lyrics.lines.length,
                                  itemBuilder: (context, i) {
                                    final line = _lyrics.lines[i];
                                    final isActive = i == active;
                                    return FocusTraversalOrder(
                                      order: NumericFocusOrder(i.toDouble()),
                                      child: _LyricRow(
                                        key: _lineKeys[i],
                                        line: line,
                                        active: isActive,
                                        onTap: line.time == null
                                            ? null
                                            : () => service.seek(line.time!),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LyricRow extends StatelessWidget {
  const _LyricRow({
    super.key,
    required this.line,
    required this.active,
    this.onTap,
  });

  final LyricLine line;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.titleMedium!.copyWith(
      color: active ? scheme.primary : scheme.onSurface.withValues(alpha: 0.62),
      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
      height: 1.45,
    );
    return Semantics(
      button: onTap != null,
      label: line.text,
      child: AnimatedScale(
        scale: active ? 1.015 : 1,
        duration: AppMotion.scale(context, AppMotion.fast),
        curve: AppMotion.curve,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
            child: AnimatedDefaultTextStyle(
              duration: AppMotion.scale(context, AppMotion.fast),
              curve: AppMotion.curve,
              style: style,
              child: Text(line.text, textAlign: TextAlign.center),
            ),
          ),
        ),
      ),
    );
  }
}
