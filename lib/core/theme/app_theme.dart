import 'package:material_ui/material_ui.dart';

class AppAccent {
  const AppAccent(this.name, this.color);
  final String name;
  final Color color;
}

const accents = <AppAccent>[
  AppAccent('Ember', Color(0xFFE8683F)),
  AppAccent('Violet', Color(0xFF8F7BFF)),
  AppAccent('Teal', Color(0xFF2FB6A8)),
  AppAccent('Rose', Color(0xFFE2648E)),
  AppAccent('Lime', Color(0xFF9DBD4B)),
  AppAccent('Sky', Color(0xFF4E9FDD)),
];

class AppColors {
  static const ink = Color(0xFF0B0B0E);
  static const inkRaised = Color(0xFF141418);
  static const inkSoft = Color(0xFF1C1C22);
  static const paper = Color(0xFFF6F2EB);
  static const paperRaised = Color(0xFFFFFFFF);
  static const textOnInk = Color(0xFFF6F2EC);
  static const textOnInkMuted = Color(0xA8F6F2EC);
  static const textOnPaper = Color(0xFF17161A);
  static const textOnPaperMuted = Color(0x9917161A);
}

class AppTheme {
  static ThemeData build({required bool dark, required Color accent}) {
    final surface = dark ? AppColors.ink : AppColors.paper;
    // Accents are also used for text (active rows, links and labels). Adjust a
    // brand accent just enough to keep 4.5:1 against the page background.
    final primary = _readableAccent(accent, surface);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: accent,
          brightness: dark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: primary,
          onPrimary: _onColor(primary),
          surface: surface,
          surfaceContainerLowest: dark
              ? const Color(0xFF08080A)
              : const Color(0xFFFBF9F5),
          surfaceContainerLow: dark
              ? AppColors.inkRaised
              : AppColors.paperRaised,
          surfaceContainer: dark ? AppColors.inkSoft : const Color(0xFFF0EBE3),
          surfaceContainerHigh: dark
              ? const Color(0xFF232329)
              : const Color(0xFFE9E3D9),
          onSurface: dark ? AppColors.textOnInk : AppColors.textOnPaper,
          onSurfaceVariant: dark
              ? AppColors.textOnInkMuted
              : AppColors.textOnPaperMuted,
          outline: dark ? const Color(0xFF34343C) : const Color(0xFFD8D1C6),
          outlineVariant: dark
              ? const Color(0xFF25252C)
              : const Color(0xFFE6DFD4),
        );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: dark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: scheme.surface,
      splashFactory: InkSparkle.splashFactory,
    );

    final text = _textTheme(base.textTheme, scheme);
    return base.copyWith(
      textTheme: text,
      primaryTextTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: text.headlineSmall,
        iconTheme: IconThemeData(color: scheme.onSurface, size: 22),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.8),
        thickness: 0.8,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(0, 40),
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(0, 48),
          side: BorderSide(color: scheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: text.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: scheme.onSurface,
          highlightColor: scheme.primary.withValues(alpha: 0.12),
          minimumSize: const Size(44, 44),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        hintStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        labelStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          borderSide: BorderSide(
            color: scheme.primary.withValues(alpha: 0.65),
            width: 1.2,
          ),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF2C2C34) : const Color(0xFF2A2521),
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        textStyle: text.labelSmall?.copyWith(color: Colors.white),
        waitDuration: const Duration(milliseconds: 420),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainer,
        side: BorderSide.none,
        selectedColor: scheme.primary.withValues(alpha: 0.18),
        labelStyle: text.labelMedium,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.outline.withValues(alpha: 0.45),
        thumbColor: scheme.onSurface,
        overlayColor: scheme.primary.withValues(alpha: 0.15),
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
        showValueIndicator: ShowValueIndicator.never,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: scheme.primary,
        selectionColor: scheme.primary.withValues(alpha: 0.24),
        selectionHandleColor: scheme.primary,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        textStyle: text.bodyMedium,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.onPrimary
              : scheme.onSurfaceVariant,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.surfaceContainerHigh,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.outlineVariant,
        linearMinHeight: 3,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: dark
            ? const Color(0xFF26262E)
            : const Color(0xFF241F1B),
        contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white),
        actionTextColor: accent,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        modalBackgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        showDragHandle: true,
        dragHandleColor: scheme.outline,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: text.headlineSmall,
        contentTextStyle: text.bodyMedium,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: scheme.onSurfaceVariant,
        textColor: scheme.onSurface,
        titleTextStyle: text.titleMedium,
        subtitleTextStyle: text.bodySmall,
        minVerticalPadding: 10,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        labelTextStyle: WidgetStatePropertyAll(text.labelSmall),
        elevation: 0,
      ),
    );
  }

  /// Picks the foreground with the stronger contrast, so filled accents stay
  /// readable across the full accent palette.
  static Color _onColor(Color color) {
    final onWhite = contrastRatio(Colors.white, color);
    final onBlack = contrastRatio(const Color(0xFF141014), color);
    return onWhite >= onBlack ? Colors.white : const Color(0xFF141014);
  }

  /// WCAG relative-luminance contrast ratio between two opaque colours.
  static double contrastRatio(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final lighter = la > lb ? la : lb;
    final darker = la > lb ? lb : la;
    return (lighter + 0.05) / (darker + 0.05);
  }

  static Color _readableAccent(Color accent, Color background) {
    if (contrastRatio(accent, background) >= 4.5) return accent;
    final backgroundIsLight = background.computeLuminance() > 0.5;
    var hsl = HSLColor.fromColor(accent);
    for (var step = 0; step < 24; step++) {
      final lightness = backgroundIsLight
          ? (hsl.lightness - 0.03).clamp(0.0, 1.0)
          : (hsl.lightness + 0.03).clamp(0.0, 1.0);
      hsl = hsl.withLightness(lightness);
      final candidate = hsl.toColor();
      if (contrastRatio(candidate, background) >= 4.5) return candidate;
    }
    return backgroundIsLight ? Colors.black : Colors.white;
  }

  static TextTheme _textTheme(TextTheme base, ColorScheme scheme) {
    TextStyle display(
      double size,
      FontWeight weight, {
      double height = 1.05,
      double spacing = -0.8,
    }) => TextStyle(
      fontFamily: 'Sora',
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
      color: scheme.onSurface,
    );
    TextStyle body(
      double size,
      FontWeight weight, {
      double height = 1.45,
      double spacing = 0,
      Color? color,
    }) => TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: spacing,
      color: color ?? scheme.onSurface,
    );
    return base.copyWith(
      displayLarge: display(56, FontWeight.w700, height: 1.0, spacing: -1.6),
      displayMedium: display(44, FontWeight.w700, spacing: -1.2),
      displaySmall: display(36, FontWeight.w700, spacing: -0.9),
      headlineLarge: display(30, FontWeight.w600, spacing: -0.6),
      headlineMedium: display(26, FontWeight.w600, spacing: -0.4),
      headlineSmall: display(22, FontWeight.w600, spacing: -0.3),
      titleLarge: body(18, FontWeight.w600, height: 1.3, spacing: -0.2),
      titleMedium: body(16, FontWeight.w600, height: 1.3),
      titleSmall: body(14, FontWeight.w600, height: 1.3),
      bodyLarge: body(16, FontWeight.w400),
      bodyMedium: body(14, FontWeight.w400),
      bodySmall: body(12.5, FontWeight.w400, color: scheme.onSurfaceVariant),
      labelLarge: body(14.5, FontWeight.w600, height: 1.2),
      labelMedium: body(12.5, FontWeight.w600, height: 1.2, spacing: 0.1),
      labelSmall: body(11, FontWeight.w500, height: 1.2, spacing: 0.2),
    );
  }
}

class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const page = 20.0;
  static const minTapTarget = 44.0;
}

class AppRadii {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 22.0;
  static const artwork = 14.0;
  static const sheet = 28.0;
  static const pill = 999.0;
}

class AppMotion {
  static const micro = Duration(milliseconds: 120);
  static const fast = Duration(milliseconds: 180);
  static const medium = Duration(milliseconds: 300);
  static const slow = Duration(milliseconds: 480);
  static const curve = Curves.easeOutCubic;
  static const emphasized = Cubic(0.2, 0, 0, 1);
  static const gentle = Curves.easeInOutCubic;

  /// Collapses motion when the platform or the user disables animations.
  static Duration scale(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
