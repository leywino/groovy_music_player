import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/artwork_view.dart';
import '../../core/widgets/groove.dart';
import '../../core/widgets/groovy_interaction.dart';
import '../../core/utils/format.dart';
import '../../domain/models.dart';
import '../../playback/playback_service.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel = 'See all',
    this.onAction,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.page,
      28,
      AppSpacing.page,
      14,
    ),
  });

  final String title;
  final String? subtitle;
  final String actionLabel;
  final VoidCallback? onAction;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4, right: 11),
            child: GrooveMark(size: 15),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleLarge),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(subtitle!, style: text.bodySmall),
                ],
              ],
            ),
          ),
          if (onAction != null)
            Semantics(
              button: true,
              label: 'See all $title',
              onTap: onAction,
              excludeSemantics: true,
              child: Material(
                color: scheme.surfaceContainerHigh.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(AppRadii.pill),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onAction,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 40),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(13, 0, 9, 0),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(actionLabel, style: text.labelMedium),
                          const SizedBox(width: 3),
                          const Icon(Icons.arrow_forward_rounded, size: 14),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Large page title used by top-level and collection screens.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.page,
      18,
      AppSpacing.page,
      18,
    ),
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GrooveMark(size: 19),
                const SizedBox(height: 10),
                Text(title, style: text.displaySmall),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(subtitle!, style: text.bodySmall),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The rings paint outside the icon box, so the empty state keeps
            // its compact footprint in short viewports.
            SizedBox(
              width: 72,
              height: 72,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: -38,
                    top: -38,
                    child: GrooveRings(
                      size: 148,
                      count: 3,
                      gap: 13,
                      opacity: 0.07,
                    ),
                  ),
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Icon(icon, size: 30, color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(title, style: text.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              message,
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: 24), action!],
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: Icons.error_outline_rounded,
    title: 'Something went wrong',
    message: message,
    action: onRetry == null
        ? null
        : FilledButton(onPressed: onRetry, child: const Text('Try again')),
  );
}

class SectionSkeleton extends StatelessWidget {
  const SectionSkeleton({super.key, this.height = 170});
  final double height;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainer;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Row(
        children: [
          for (var i = 0; i < 3; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i == 2 ? 0 : 12),
                child: Container(
                  height: height,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class PlayingIndicator extends StatefulWidget {
  const PlayingIndicator({
    super.key,
    required this.trackId,
    this.size = 16,
    this.fallback,
  });
  final int trackId;
  final double size;

  /// Shown when this track is not the current one, typically a track number.
  final Widget? fallback;

  @override
  State<PlayingIndicator> createState() => _PlayingIndicatorState();
}

class _PlayingIndicatorState extends State<PlayingIndicator> {
  bool _isCurrent = false;
  bool _playing = false;
  late final PlaybackService _service;

  @override
  void initState() {
    super.initState();
    _service = ProviderScope.containerOf(
      context,
      listen: false,
    ).read(playbackProvider);
    _service.snapshot.addListener(_onSnapshot);
    _onSnapshot();
  }

  void _onSnapshot() {
    final snap = _service.snapshot.value;
    final current = snap.current?.id == widget.trackId;
    if (current != _isCurrent || snap.playing != _playing) {
      if (mounted) {
        setState(() {
          _isCurrent = current;
          _playing = snap.playing;
        });
      }
    }
  }

  @override
  void dispose() {
    _service.snapshot.removeListener(_onSnapshot);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isCurrent) return widget.fallback ?? const SizedBox.shrink();
    final color = Theme.of(context).colorScheme.primary;
    if (!_playing) {
      return Icon(Icons.graphic_eq_rounded, size: widget.size, color: color);
    }
    return _Bars(color: color, size: widget.size);
  }
}

class _Bars extends StatefulWidget {
  const _Bars({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  State<_Bars> createState() => _BarsState();
}

class _BarsState extends State<_Bars> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) => Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.only(right: 2),
              child: Container(
                width: 2.5,
                height:
                    widget.size *
                    (0.35 + 0.55 * ((_controller.value + i * 0.27) % 1.0)),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class TrackTile extends ConsumerStatefulWidget {
  const TrackTile({
    super.key,
    required this.track,
    required this.onTap,
    this.onMore,
    this.showArtwork = true,
    this.showIndex,
    this.index,
    this.subtitle,
    this.dense = false,
  });

  final Track track;
  final VoidCallback onTap;
  final VoidCallback? onMore;
  final bool showArtwork;
  final bool? showIndex;
  final int? index;
  final String? subtitle;
  final bool dense;

  @override
  ConsumerState<TrackTile> createState() => _TrackTileState();
}

class _TrackTileState extends ConsumerState<TrackTile> {
  late bool _favorite = widget.track.isFavorite;
  late final PlaybackService _service;
  bool _isCurrent = false;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _service = ref.read(playbackProvider);
    _service.snapshot.addListener(_onSnapshot);
    _onSnapshot();
  }

  @override
  void didUpdateWidget(covariant TrackTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track.isFavorite != widget.track.isFavorite) {
      _favorite = widget.track.isFavorite;
    }
    if (oldWidget.track.id != widget.track.id) {
      _onSnapshot();
    }
  }

  void _onSnapshot() {
    final snap = _service.snapshot.value;
    final current = snap.current?.id == widget.track.id;
    final playing = current && snap.playing;
    if (!mounted || (current == _isCurrent && playing == _playing)) return;
    setState(() {
      _isCurrent = current;
      _playing = playing;
    });
  }

  @override
  void dispose() {
    _service.snapshot.removeListener(_onSnapshot);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final track = widget.track;
    final showIndex = widget.showIndex ?? false;
    final active = _isCurrent;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      selected: active,
      child: RepaintBoundary(
        child: AnimatedContainer(
          duration: AppMotion.scale(context, AppMotion.fast),
          curve: AppMotion.curve,
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
          decoration: BoxDecoration(
            color: active
                ? scheme.primary.withValues(alpha: dark ? 0.10 : 0.07)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadii.lg),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                GroovyHaptics.tap();
                widget.onTap();
              },
              onLongPress: widget.onMore,
              borderRadius: BorderRadius.circular(AppRadii.lg),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: widget.dense ? 52 : 60),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 10,
                        child: Center(
                          child: active
                              ? const GrooveSpine(height: 20)
                              : const SizedBox(height: 20),
                        ),
                      ),
                      if (showIndex)
                        SizedBox(
                          width: 30,
                          child: Center(
                            child: active
                                ? PlayingIndicator(trackId: track.id, size: 16)
                                : Text(
                                    '${widget.index ?? 1}',
                                    style: text.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                          ),
                        ),
                      if (widget.showArtwork)
                        ArtworkView(
                          artworkKey: track.artworkKey,
                          size: widget.dense ? 40 : 48,
                          radius: 10,
                          semanticLabel: '${track.title} artwork',
                        ),
                      if (widget.showArtwork || showIndex)
                        const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: active
                                    ? scheme.primary
                                    : scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.subtitle ?? track.displayArtist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_favorite) ...[
                        const SizedBox(width: 8),
                        Icon(
                          Icons.favorite_rounded,
                          size: 14,
                          color: scheme.primary,
                        ),
                      ],
                      const SizedBox(width: 8),
                      Text(
                        formatDuration(track.duration),
                        style: text.bodySmall?.copyWith(
                          color: active
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (widget.onMore != null)
                        IconButton(
                          onPressed: widget.onMore,
                          iconSize: 20,
                          color: scheme.onSurfaceVariant,
                          icon: const Icon(Icons.more_horiz_rounded),
                          tooltip: 'More actions',
                        )
                      else
                        const SizedBox(width: 6),
                    ],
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

class AlbumCard extends StatelessWidget {
  const AlbumCard({
    super.key,
    required this.album,
    required this.onTap,
    this.size,
  });

  final Album album;
  final VoidCallback onTap;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final dimension = size ?? 148;
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.lg),
      semanticLabel:
          '${album.displayTitle}${album.albumArtist.isEmpty ? '' : ' by ${album.albumArtist}'}',
      child: SizedBox(
        width: dimension,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ArtworkView(
              artworkKey: album.artworkKey,
              size: dimension,
              semanticLabel: '${album.title} cover',
            ),
            const SizedBox(height: 9),
            Text(
              album.displayTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.titleSmall?.copyWith(color: scheme.onSurface),
            ),
            const SizedBox(height: 2),
            Text(
              album.albumArtist.isEmpty ? 'Unknown artist' : album.albumArtist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class ArtistAvatar extends StatelessWidget {
  const ArtistAvatar({
    super.key,
    required this.artist,
    required this.onTap,
    this.size = 130,
  });

  final Artist artist;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(size / 2),
      semanticLabel: '${artist.displayName}, ${artist.trackCount} tracks',
      child: SizedBox(
        width: size,
        child: Column(
          children: [
            ArtworkView(
              artworkKey: artist.artworkKey,
              size: size,
              radius: size / 2,
              semanticLabel: '${artist.name} artwork',
            ),
            const SizedBox(height: 9),
            Text(
              artist.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: text.titleSmall,
            ),
            const SizedBox(height: 2),
            Text(
              '${artist.trackCount} tracks',
              style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class MiniSectionScaffold extends StatelessWidget {
  const MiniSectionScaffold({
    super.key,
    required this.title,
    required this.child,
  });
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: child,
    );
  }
}

Future<void> showGroovySheet(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
        ),
        child: builder(context),
      ),
    ),
  );
}

void showGroovySnackBar(
  BuildContext context,
  String message, {
  SnackBarAction? action,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: action,
        duration: const Duration(seconds: 3),
      ),
    );
}

class SheetHeading extends StatelessWidget {
  const SheetHeading({super.key, required this.title, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
