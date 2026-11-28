import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app_services.dart';
import 'app/groovy_app.dart';
import 'app/providers.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('[groovy] ${details.exception}');
  };
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  PaintingBinding.instance.imageCache.maximumSizeBytes = 96 << 20;
  PaintingBinding.instance.imageCache.maximumSize = 320;

  try {
    final services = await AppServices.bootstrap();
    runApp(
      ProviderScope(
        overrides: [servicesProvider.overrideWithValue(services)],
        child: const GroovyApp(),
      ),
    );
  } catch (error, stack) {
    debugPrint('[groovy] bootstrap failed: $error\n$stack');
    runApp(_BootstrapFailure(error: error));
  }
}

class _BootstrapFailure extends StatelessWidget {
  const _BootstrapFailure({required this.error});
  final Object error;

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.build(dark: true, accent: accents.first.color);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.music_off_rounded, size: 44),
                const SizedBox(height: 18),
                Text(
                  'Groovy could not start',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'The local library could not be opened. Restarting the app '
                  'usually fixes this.\n\n$error',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
