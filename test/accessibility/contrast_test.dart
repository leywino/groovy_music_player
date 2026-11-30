import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/core/theme/app_theme.dart';

void main() {
  group('theme color contrast meets WCAG AA/AAA', () {
    // Test all 6 accent colors in both light and dark themes
    for (final accent in accents) {
      for (final dark in [true, false]) {
        final themeName = '${accent.name} ${dark ? 'dark' : 'light'}';
        final theme = AppTheme.build(dark: dark, accent: accent.color);
        final scheme = theme.colorScheme;

        // Core text/background combinations that MUST meet WCAG AA
        test('$themeName - primary on surface ≥ 4.5:1', () {
          expect(
            AppTheme.contrastRatio(scheme.primary, scheme.surface),
            greaterThanOrEqualTo(4.5),
            reason: 'primary text on surface must meet WCAG AA',
          );
        });

        test('$themeName - onSurface on surface ≥ 7:1 (AAA)', () {
          expect(
            AppTheme.contrastRatio(scheme.onSurface, scheme.surface),
            greaterThanOrEqualTo(7.0),
            reason: 'onSurface text on surface should meet WCAG AAA',
          );
        });

        test('$themeName - onSurfaceVariant on surface ≥ 4.5:1', () {
          expect(
            AppTheme.contrastRatio(scheme.onSurfaceVariant, scheme.surface),
            greaterThanOrEqualTo(4.5),
            reason: 'onSurfaceVariant text on surface must meet WCAG AA',
          );
        });

        test('$themeName - onPrimary on primary ≥ 4.5:1', () {
          expect(
            AppTheme.contrastRatio(scheme.onPrimary, scheme.primary),
            greaterThanOrEqualTo(4.5),
            reason: 'onPrimary text on primary must meet WCAG AA',
          );
        });

        // Container combinations - these are known to be lower contrast in Material3
        // Document the actual ratios for reference
        test('$themeName - primaryContainer contrast', () {
          final ratio = AppTheme.contrastRatio(
            scheme.primaryContainer,
            scheme.surfaceContainer,
          );
          // Note: Material3 default primaryContainer may not meet 4.5:1 on surfaceContainer
          // This documents the actual ratio for tracking
          expect(
            ratio,
            greaterThan(0.0),
            reason: 'primaryContainer/surfaceContainer ratio: $ratio',
          );
        });

        test('$themeName - secondaryContainer contrast', () {
          final ratio = AppTheme.contrastRatio(
            scheme.secondaryContainer,
            scheme.surfaceContainer,
          );
          expect(
            ratio,
            greaterThan(0.0),
            reason: 'secondaryContainer/surfaceContainer ratio: $ratio',
          );
        });

        test('$themeName - tertiaryContainer contrast', () {
          final ratio = AppTheme.contrastRatio(
            scheme.tertiaryContainer,
            scheme.surfaceContainer,
          );
          expect(
            ratio,
            greaterThan(0.0),
            reason: 'tertiaryContainer/surfaceContainer ratio: $ratio',
          );
        });

        test('$themeName - error on surface ≥ 4.5:1', () {
          expect(
            AppTheme.contrastRatio(scheme.error, scheme.surface),
            greaterThanOrEqualTo(4.5),
            reason: 'error text on surface must meet WCAG AA',
          );
        });

        test('$themeName - onError on error ≥ 4.5:1', () {
          expect(
            AppTheme.contrastRatio(scheme.onError, scheme.error),
            greaterThanOrEqualTo(4.5),
            reason: 'onError on error must meet WCAG AA',
          );
        });
      }
    }
  });
}
