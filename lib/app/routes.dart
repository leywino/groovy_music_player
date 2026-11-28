import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

Route<T> groovyRoute<T>(Widget page, {bool fullscreen = false}) {
  return PageRouteBuilder<T>(
    pageBuilder: (_, animation, _) => page,
    transitionDuration: AppMotion.medium,
    reverseTransitionDuration: AppMotion.fast,
    transitionsBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: AppMotion.curve);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: fullscreen ? const Offset(0, 0.06) : const Offset(0.04, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

Route<T> nowPlayingRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    settings: const RouteSettings(name: 'now-playing'),
    opaque: false,
    barrierColor: Colors.black.withValues(alpha: 0.35),
    transitionDuration: const Duration(milliseconds: 400),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (_, animation, _, child) {
      final slide = CurvedAnimation(
        parent: animation,
        curve: AppMotion.emphasized,
      );
      final fade = CurvedAnimation(
        parent: animation,
        curve: const Interval(0, 0.55, curve: Curves.easeOut),
      );
      return FadeTransition(
        opacity: fade,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.12),
            end: Offset.zero,
          ).animate(slide),
          child: child,
        ),
      );
    },
  );
}
