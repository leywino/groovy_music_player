import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/app_harness.dart';

/// Deterministic harness for visual regression tests.
///
/// Fonts are loaded from the bundled files instead of the test Ahem font, the
/// viewport is fixed, and artwork fixtures are copied into the harness cache.
const goldenScreenKey = Key('golden-screen');

const phoneCompact = Size(360, 800);
const phoneStandard = Size(393, 852);
const phoneLarge = Size(430, 932);
const tablet = Size(800, 1280);

final _fixtureRoot = Directory('test/golden/fixtures');

Future<void> loadGoldenFonts() async {
  final families = {
    'Sora': [
      'assets/fonts/Sora-400.ttf',
      'assets/fonts/Sora-500.ttf',
      'assets/fonts/Sora-600.ttf',
      'assets/fonts/Sora-700.ttf',
      'assets/fonts/Sora-800.ttf',
    ],
    'Inter': [
      'assets/fonts/Inter-400.ttf',
      'assets/fonts/Inter-500.ttf',
      'assets/fonts/Inter-600.ttf',
      'assets/fonts/Inter-700.ttf',
    ],
  };
  for (final entry in families.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  // flutter_test renders icons with Ahem unless the Material font is loaded.
  // The test executable lives under the Flutter cache, but its depth varies
  // between `dart test` and `flutter test`.
  var cache = File(Platform.resolvedExecutable).parent;
  File? icons;
  for (var depth = 0; depth < 6 && icons == null; depth++) {
    cache = cache.parent;
    final candidate = File(
      '${cache.path}/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (candidate.existsSync()) icons = candidate;
  }
  if (icons != null) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }
}

Uint8List artworkFixture(String name) =>
    File('${_fixtureRoot.path}/artwork/$name.jpg').readAsBytesSync();

/// Seeds the three deterministic artwork fixtures and returns their keys.
({String neon, String sunset, String forest}) seedArtwork(TestHarness harness) {
  const keys = (neon: 'neon', sunset: 'sunset', forest: 'forest');
  for (final name in [keys.neon, keys.sunset, keys.forest]) {
    harness.seedArtwork(name, artworkFixture(name));
  }
  return keys;
}

Future<void> setViewport(
  WidgetTester tester, {
  Size size = phoneStandard,
  double pixelRatio = 1,
  double textScale = 1,
}) async {
  // [size] is expressed in logical pixels; Flutter's test view takes physical
  // pixels, so both values must be scaled together.
  tester.view.physicalSize = size * pixelRatio;
  tester.view.devicePixelRatio = pixelRatio;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

Widget goldenApp(
  TestHarness harness,
  Widget home, {
  bool dark = true,
  double textScale = 1,
  ThemeData? theme,
}) {
  return harness.wrap(
    RepaintBoundary(
      key: goldenScreenKey,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme ?? AppTheme.build(dark: dark, accent: accents.first.color),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
}

Widget goldenRoot(TestHarness harness, Widget app) =>
    harness.wrap(RepaintBoundary(key: goldenScreenKey, child: app));

/// Pumps enough frames for streams, artwork decoding and entry transitions.
Future<void> settleGolden(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.runAsync(() async {
    // Image decoding needs the real event loop; pre-resolve every file image
    // currently mounted so goldens never capture an undecoded artwork frame.
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element);
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  });
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Ends a golden test without leaving timers from the fake audio stream.
Future<void> closeGolden(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(milliseconds: 1));
}

Future<void> expectGolden(WidgetTester tester, String name) {
  return expectLater(
    find.byKey(goldenScreenKey),
    matchesGoldenFile('goldens/$name.png'),
  );
}
