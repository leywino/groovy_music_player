import 'dart:math' as math;
import 'dart:ui';

String formatDuration(Duration d, {bool hours = false}) {
  final total = d.inSeconds;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  if (h > 0 || hours) {
    return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
  return '$m:${s.toString().padLeft(2, '0')}';
}

String formatTotalDuration(Duration d) {
  if (d.inHours > 0) {
    return '${d.inHours} hr ${d.inMinutes % 60} min';
  }
  return '${d.inMinutes} min';
}

String formatCount(int value) {
  if (value >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1)}M';
  }
  if (value >= 1000) {
    return '${(value / 1000).toStringAsFixed(value >= 10000 ? 0 : 1)}K';
  }
  return '$value';
}

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB'];
  var value = bytes / 1024;
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return '${value.toStringAsFixed(1)} ${units[unit]}';
}

String relativeDate(DateTime date, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final diff = current.difference(date);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} hr ago';
  if (diff.inDays == 1) return 'Yesterday';
  if (diff.inDays < 7) return '${diff.inDays} days ago';
  if (diff.inDays < 365) {
    return '${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][date.month - 1]} ${date.day}';
  }
  return '${date.year}';
}

String plural(int n, String singular, [String? plural]) =>
    n == 1 ? '$n $singular' : '$n ${plural ?? '${singular}s'}';

/// Deterministic, pleasant gradient colors derived from artwork pixels.
class ArtworkPalette {
  const ArtworkPalette({
    required this.primary,
    required this.secondary,
    required this.isDark,
  });
  final Color primary;
  final Color secondary;
  final bool isDark;

  static const fallback = ArtworkPalette(
    primary: Color(0xFFCE6A3A),
    secondary: Color(0xFF4A2C22),
    isDark: true,
  );

  static ArtworkPalette fromPixels(List<int> rgba) {
    if (rgba.length < 16) return fallback;
    double r = 0, g = 0, b = 0, weight = 0;
    double r2 = 0, g2 = 0, b2 = 0, weight2 = 0;
    for (var i = 0; i < rgba.length; i += 16) {
      final rr = rgba[i], gg = rgba[i + 1], bb = rgba[i + 2];
      final max = math.max(rr, math.max(gg, bb));
      final min = math.min(rr, math.min(gg, bb));
      final saturation = max == 0 ? 0 : (max - min) / max;
      final luminance = (0.2126 * rr + 0.7152 * gg + 0.0722 * bb) / 255;
      if (luminance < 0.04 || luminance > 0.96) continue;
      final w = 0.25 + saturation;
      r += rr * w;
      g += gg * w;
      b += bb * w;
      weight += w;
      if (saturation > 0.3) {
        r2 += rr * saturation;
        g2 += gg * saturation;
        b2 += bb * saturation;
        weight2 += saturation;
      }
    }
    if (weight == 0) return fallback;
    final primary = weight2 > 0
        ? Color.fromARGB(
            255,
            (r2 / weight2).round(),
            (g2 / weight2).round(),
            (b2 / weight2).round(),
          )
        : Color.fromARGB(
            255,
            (r / weight).round(),
            (g / weight).round(),
            (b / weight).round(),
          );
    final hsl = _rgbToHsl(primary);
    final saturated = _hslToColor(
      hsl.$1,
      hsl.$2.clamp(0.35, 0.9),
      hsl.$3.clamp(0.35, 0.62),
    );
    final secondary = _hslToColor(
      (hsl.$1 + 0.12) % 1,
      (hsl.$2 * 0.8).clamp(0.25, 0.7),
      0.16,
    );
    final luminance = primary.computeLuminance();
    return ArtworkPalette(
      primary: saturated,
      secondary: secondary,
      isDark: luminance < 0.5,
    );
  }

  static (double, double, double) _rgbToHsl(Color color) {
    final r = color.r, g = color.g, b = color.b;
    final max = math.max(r, math.max(g, b));
    final min = math.min(r, math.min(g, b));
    final l = (max + min) / 2;
    if (max == min) return (0, 0, l);
    final d = max - min;
    final s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
    double h;
    if (max == r) {
      h = (g - b) / d + (g < b ? 6 : 0);
    } else if (max == g) {
      h = (b - r) / d + 2;
    } else {
      h = (r - g) / d + 4;
    }
    return (h / 6, s, l);
  }

  static Color _hslToColor(double h, double s, double l) {
    double hue(double p, double q, double t) {
      if (t < 0) t += 1;
      if (t > 1) t -= 1;
      if (t < 1 / 6) return p + (q - p) * 6 * t;
      if (t < 1 / 2) return q;
      if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6;
      return p;
    }

    if (s == 0) {
      return Color.fromARGB(
        255,
        (l * 255).round(),
        (l * 255).round(),
        (l * 255).round(),
      );
    }
    final q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    final p = 2 * l - q;
    return Color.fromARGB(
      255,
      (hue(p, q, h + 1 / 3) * 255).round(),
      (hue(p, q, h) * 255).round(),
      (hue(p, q, h - 1 / 3) * 255).round(),
    );
  }
}
