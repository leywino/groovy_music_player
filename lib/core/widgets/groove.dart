import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Groovy's signature motif: a lathe-cut groove. Three tapered bars that read
/// as concentric rings seen edge-on. Every static mark is a single
/// [CustomPaint] with no animation so lists stay cheap.
class GrooveMark extends StatelessWidget {
  const GrooveMark({super.key, this.size = 16, this.color, this.thickness});

  final double size;
  final Color? color;
  final double? thickness;

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? Theme.of(context).colorScheme.primary;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(size, size * 0.8),
        painter: _GrooveMarkPainter(
          color: resolved,
          thickness: thickness ?? math.max(1.6, size * 0.13),
        ),
      ),
    );
  }
}

class _GrooveMarkPainter extends CustomPainter {
  const _GrooveMarkPainter({required this.color, required this.thickness});

  final Color color;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    final gap = math.max(thickness * 0.95, 1.4);
    final total = thickness * 3 + gap * 2;
    final top = (size.height - total) / 2;
    final paint = Paint()..color = color;
    const widths = [1.0, 0.72, 0.44];
    for (var i = 0; i < widths.length; i++) {
      final width = size.width * widths[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, top + i * (thickness + gap), width, thickness),
          Radius.circular(thickness / 2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GrooveMarkPainter old) =>
      old.color != color || old.thickness != thickness;
}

/// Uppercase section kicker with the Groovy mark in front.
class GrooveKicker extends StatelessWidget {
  const GrooveKicker(
    this.label, {
    super.key,
    this.trailing,
    this.padding = EdgeInsets.zero,
  });

  final String label;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          GrooveMark(size: 12, color: scheme.primary.withValues(alpha: 0.85)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                letterSpacing: 1.4,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Compact metadata chip used for format and quality facts.
class GrooveTag extends StatelessWidget {
  const GrooveTag({
    super.key,
    required this.label,
    this.icon,
    this.accent = false,
  });

  final String label;
  final IconData? icon;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent
            ? scheme.primary.withValues(alpha: 0.14)
            : scheme.surfaceContainerHigh.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: accent
              ? scheme.primary.withValues(alpha: 0.28)
              : scheme.outlineVariant.withValues(alpha: 0.45),
          width: 0.6,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 11,
              color: accent ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 0.3,
              fontWeight: FontWeight.w600,
              color: accent ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Static concentric hairline rings. Used behind artwork, empty states and
/// feature cards to carry the living-on-a-record idea.
class GrooveRings extends StatelessWidget {
  const GrooveRings({
    super.key,
    required this.size,
    this.color,
    this.count = 3,
    this.gap = 12,
    this.startInset = 0,
    this.opacity = 0.18,
  });

  final double size;
  final Color? color;
  final int count;
  final double gap;
  final double startInset;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _RingsPainter(
          color:
              color ??
              Theme.of(context).colorScheme.onSurface
                  .withValues(alpha: opacity),
          count: count,
          gap: gap,
          startInset: startInset,
        ),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter({
    required this.color,
    required this.count,
    required this.gap,
    required this.startInset,
  });

  final Color color;
  final int count;
  final double gap;
  final double startInset;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final outer = math.min(size.width, size.height) / 2;
    for (var i = 0; i < count; i++) {
      final radius = outer - startInset - i * gap;
      if (radius <= 2) break;
      paint.color = color.withValues(alpha: color.a * (1 - i / (count + 1)));
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingsPainter old) =>
      old.color != color ||
      old.count != count ||
      old.gap != gap ||
      old.startInset != startInset;
}

/// Wraps artwork in a platter of hairline rings that extend past its bounds
/// without affecting layout.
class GroovePlatter extends StatelessWidget {
  const GroovePlatter({
    super.key,
    required this.size,
    required this.child,
    this.spread = 14,
    this.color,
  });

  final double size;
  final Widget child;
  final double spread;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lineColor = color ?? scheme.onSurface.withValues(alpha: 0.16);
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        ExcludeSemantics(
          child: CustomPaint(
            size: Size.square(size + spread * 2),
            painter: _PlatterPainter(
              color: lineColor,
              inner: size,
              spread: spread,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _PlatterPainter extends CustomPainter {
  const _PlatterPainter({
    required this.color,
    required this.inner,
    required this.spread,
  });

  final Color color;
  final double inner;
  final double spread;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final start = inner / 2 + 5;
    final end = inner / 2 + spread;
    var index = 0;
    for (var r = start; r <= end + 0.5; r += (spread - 5) / 3) {
      paint.color = color.withValues(
        alpha: (color.a * (1 - index * 0.22)).clamp(0.0, 1.0),
      );
      canvas.drawCircle(center, r, paint);
      index++;
    }
  }

  @override
  bool shouldRepaint(covariant _PlatterPainter old) =>
      old.color != color || old.inner != inner || old.spread != spread;
}

/// Circular progress arc with a gap at the top. Repaints only its own layer.
class GrooveProgressRing extends StatelessWidget {
  const GrooveProgressRing({
    super.key,
    required this.progress,
    required this.size,
    required this.child,
    this.strokeWidth = 2.4,
    this.color,
    this.trackColor,
    this.gap = 0.5,
  });

  final double progress;
  final double size;
  final Widget child;
  final double strokeWidth;
  final Color? color;
  final Color? trackColor;

  /// Gap at the top of the ring, in radians.
  final double gap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _ProgressRingPainter(
            progress: progress.clamp(0.0, 1.0),
            color: color ?? scheme.primary,
            trackColor: trackColor ?? scheme.onSurface.withValues(alpha: 0.10),
            strokeWidth: strokeWidth,
            gap: gap,
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
    required this.gap,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = trackColor;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2 + gap / 2,
      math.pi * 2 - gap,
      false,
      paint,
    );
    if (progress <= 0) return;
    paint.color = color;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2 + gap / 2,
      (math.pi * 2 - gap) * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth ||
      old.gap != gap;
}

/// Ambient hairline rings behind the player. Deliberately independent of the
/// artwork palette so it paints once and never animates.
class GrooveAura extends StatelessWidget {
  const GrooveAura({super.key, required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final line = color ?? Theme.of(context).colorScheme.onSurface;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(painter: _AuraPainter(color: line)),
        ),
        child,
      ],
    );
  }
}

class _AuraPainter extends CustomPainter {
  const _AuraPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.18);
    final maxRadius = math.max(size.width, size.height) * 1.15;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    var index = 0;
    for (var radius = size.width * 0.24; radius < maxRadius; radius += 26) {
      paint.color = color.withValues(alpha: 0.042 - (index % 4) * 0.007);
      canvas.drawCircle(center, radius, paint);
      index++;
    }
  }

  @override
  bool shouldRepaint(covariant _AuraPainter old) => old.color != color;
}

/// Seek track shaped like a lathe: a soft active run, then hairline groove
/// ticks across the remaining time. Kept as a [SliderTrackShape] so the
/// platform slider keeps handling gestures, semantics and RTL.
class GrooveSliderTrackShape extends SliderTrackShape {
  const GrooveSliderTrackShape();

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final overlayWidth =
        sliderTheme.overlayShape
            ?.getPreferredSize(isEnabled, isDiscrete)
            .width ??
        0;
    final trackHeight = sliderTheme.trackHeight ?? 4;
    return Rect.fromLTWH(
      offset.dx + overlayWidth / 2,
      offset.dy + (parentBox.size.height - trackHeight) / 2,
      math.max(0, parentBox.size.width - overlayWidth),
      trackHeight,
    );
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
  }) {
    final rect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    if (rect.isEmpty) return;
    final canvas = context.canvas;
    final radius = Radius.circular(rect.height / 2);
    final inactive =
        sliderTheme.inactiveTrackColor ??
        sliderTheme.disabledInactiveTrackColor ??
        const Color(0x33000000);
    final active =
        sliderTheme.activeTrackColor ??
        sliderTheme.disabledActiveTrackColor ??
        const Color(0xFF000000);

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, radius),
      Paint()..color = inactive,
    );

    final thumbX = thumbCenter.dx.clamp(rect.left, rect.right);
    final activeRect = textDirection == TextDirection.rtl
        ? Rect.fromLTRB(thumbX, rect.top, rect.right, rect.bottom)
        : Rect.fromLTRB(rect.left, rect.top, thumbX, rect.bottom);
    if (activeRect.width > 0.5) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(activeRect, radius),
        Paint()
          ..shader = LinearGradient(
            colors: [active.withValues(alpha: 0.55), active],
          ).createShader(activeRect),
      );
    }

    // Groove ticks over the unplayed remainder.
    if (rect.width > 48) {
      final tickPaint = Paint()
        ..color = inactive.withValues(alpha: 0.85)
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round;
      final from = textDirection == TextDirection.rtl
          ? rect.left + 6
          : math.max(rect.left + 6, thumbX + 6);
      final to = textDirection == TextDirection.rtl
          ? math.min(rect.right - 6, thumbX - 6)
          : rect.right - 6;
      final half = math.max(1.5, rect.height * 0.9);
      for (var x = from; x < to; x += 8) {
        canvas.drawLine(
          Offset(x, rect.center.dy - half),
          Offset(x, rect.center.dy + half),
          tickPaint,
        );
      }
    }

    // A bright playhead cap makes the active edge read at a glance.
    if (activeRect.width > 2) {
      canvas.drawCircle(
        Offset(thumbX, rect.center.dy),
        rect.height * 0.55,
        Paint()..color = active,
      );
    }
  }

  @override
  bool get isRounded => true;
}

/// Three animated bars used as the "now playing" spine on an active row.
class GrooveSpine extends StatelessWidget {
  const GrooveSpine({super.key, this.width = 3, this.height = 22});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              Expanded(
                child: Container(
                  margin: EdgeInsets.only(bottom: i == 2 ? 0 : 2.5),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
