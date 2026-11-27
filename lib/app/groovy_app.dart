import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/settings/settings.dart';
import '../core/theme/app_theme.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/shell/app_shell.dart';
import 'providers.dart';

class GroovyApp extends ConsumerWidget {
  const GroovyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return ValueListenableBuilder<AppSettings>(
      valueListenable: settings,
      builder: (context, value, _) {
        final accentIndex = value.accentIndex.clamp(0, accents.length - 1);
        final accent = accents[accentIndex].color;
        final mode = switch (value.theme) {
          ThemePreference.system => ThemeMode.system,
          ThemePreference.dark => ThemeMode.dark,
          ThemePreference.light => ThemeMode.light,
        };
        final darkTheme = AppTheme.build(dark: true, accent: accent);
        final lightTheme = AppTheme.build(dark: false, accent: accent);
        return MaterialApp(
          title: 'Groovy',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: lightTheme,
          darkTheme: darkTheme,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                disableAnimations:
                    value.reduceMotion || media.disableAnimations,
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: value.hasOnboarded
              ? const AppShell()
              : const OnboardingScreen(),
        );
      },
    );
  }
}
