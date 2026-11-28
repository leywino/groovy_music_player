import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/settings/settings.dart';
import '../utils/format.dart';

class ArtworkView extends ConsumerWidget {
  const ArtworkView({
    super.key,
    required this.artworkKey,
    required this.size,
    this.radius,
    this.artworkStyle,
    this.heroTag,
    this.fit = BoxFit.cover,
    this.semanticLabel,
  });

  final String? artworkKey;
  final double size;
  final double? radius;
  final ArtworkStyle? artworkStyle;
  final Object? heroTag;
  final BoxFit fit;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style =
        artworkStyle ?? ref.watch(settingsProvider).value.artworkStyle;
    final theme = Theme.of(context);
    final effectiveRadius = switch (style) {
      ArtworkStyle.circle => size / 2,
      ArtworkStyle.square => radius ?? 4,
      ArtworkStyle.rounded => radius ?? (size * 0.12).clamp(6, 20),
    };
    final store = ref.watch(servicesProvider).artwork;
    final bytes = store.memoryImage(artworkKey ?? '');
    final file = bytes == null ? store.fileFor(artworkKey) : null;
    Widget image;
    if (bytes == null && file == null) {
      image = _FallbackArtwork(seed: artworkKey ?? '', size: size);
    } else {
      final cacheWidth = (size * MediaQuery.devicePixelRatioOf(context))
          .round();
      image = bytes != null
          ? Image.memory(
              bytes,
              width: size,
              height: size,
              fit: fit,
              cacheWidth: cacheWidth,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) =>
                  _FallbackArtwork(seed: artworkKey ?? '', size: size),
            )
          : Image.file(
              file!,
              width: size,
              height: size,
              fit: fit,
              cacheWidth: cacheWidth,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) =>
                  _FallbackArtwork(seed: artworkKey ?? '', size: size),
            );
    }
    image = ClipRRect(
      borderRadius: BorderRadius.circular(effectiveRadius),
      child: SizedBox.square(dimension: size, child: image),
    );
    image = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(effectiveRadius),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
          width: 0.5,
        ),
      ),
      child: image,
    );
    if (heroTag != null) {
      final artwork = image;
      image = Hero(
        tag: heroTag!,
        flightShuttleBuilder: (_, animation, _, _, _) =>
            FadeTransition(opacity: animation, child: artwork),
        child: image,
      );
    }
    return Semantics(label: semanticLabel, image: true, child: image);
  }
}

class _FallbackArtwork extends StatelessWidget {
  const _FallbackArtwork({required this.seed, required this.size});
  final String seed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final hash = seed.isEmpty
        ? 7
        : seed.codeUnits.fold<int>(7, (a, b) => a * 31 + b);
    final hue = (hash.abs() % 360).toDouble();
    final accent = HSLColor.fromAHSL(1, hue, 0.38, 0.42).toColor();
    final accent2 = HSLColor.fromAHSL(
      1,
      (hue + 38) % 360,
      0.45,
      0.18,
    ).toColor();
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent, accent2],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.graphic_eq_rounded,
          color: Colors.white.withValues(alpha: 0.82),
          size: math.min(size * 0.32, 46),
        ),
      ),
    );
  }
}

class ArtworkBackdrop extends ConsumerWidget {
  const ArtworkBackdrop({
    super.key,
    required this.artworkKey,
    required this.child,
    this.blur = 48,
    this.opacity = 0.5,
  });

  final String? artworkKey;
  final Widget child;
  final double blur;
  final double opacity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final store = ref.watch(servicesProvider).artwork;
    final bytes = store.memoryImage(artworkKey ?? '');
    final file = bytes == null ? store.fileFor(artworkKey) : null;
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: scheme.surface),
        if (bytes != null || file != null)
          ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: bytes != null
                ? Image.memory(
                    bytes,
                    fit: BoxFit.cover,
                    cacheWidth: 240,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  )
                : Image.file(
                    file!,
                    fit: BoxFit.cover,
                    cacheWidth: 240,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                scheme.surface.withValues(alpha: 0.35),
                scheme.surface.withValues(alpha: 0.82),
                scheme.surface,
              ],
              stops: const [0, 0.55, 1],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

final _paletteCache = <String, Future<ArtworkPalette>>{};

final artworkPaletteProvider = FutureProvider.family<ArtworkPalette, String?>((
  ref,
  key,
) async {
  if (key == null || key.isEmpty) return ArtworkPalette.fallback;
  final cached = _paletteCache[key];
  if (cached != null) return cached;
  final future = _extractPalette(ref, key);
  _paletteCache[key] = future;
  if (_paletteCache.length > 20) {
    _paletteCache.remove(_paletteCache.keys.first);
  }
  return future;
});

Future<ArtworkPalette> _extractPalette(Ref ref, String key) async {
  final store = ref.read(servicesProvider).artwork;
  final memory = store.memoryImage(key);
  final file = memory == null ? store.fileFor(key) : null;
  if (memory == null && file == null) return ArtworkPalette.fallback;
  try {
    final bytes = memory ?? await file!.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 56);
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    frame.image.dispose();
    codec.dispose();
    if (data == null) return ArtworkPalette.fallback;
    return ArtworkPalette.fromPixels(data.buffer.asUint8List());
  } catch (_) {
    return ArtworkPalette.fallback;
  }
}
