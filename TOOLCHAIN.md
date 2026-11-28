# Toolchain

Verified against the development machine during reconstruction.

| Component | Version / requirement |
| --- | --- |
| Flutter | 3.50.0, stable |
| Dart | 3.14.0 (bundled) |
| Android Gradle Plugin | 9.3.1 |
| Gradle wrapper | 9.5.0 (`-all`) |
| Kotlin Gradle Plugin | 2.4.20 |
| Java | 17 source/target (toolchain verified with JDK 25) |
| compileSdk | 37 |
| targetSdk | 36 (`flutter.targetSdkVersion`) |
| minSdk | 24 (Android 7.0) |
| Android build tools | 35 / 36 / 36.1 installed |
| Android SDK platforms | 33–37 installed |
| iOS deployment target | 15.0 |
| Swift | 5.0 |
| Xcode | 26 or newer (required by Flutter 3.50 / iOS 15 target) |
| CocoaPods | Not required by the project; Flutter 3.50 uses Swift Package Manager for plugins |

## Project configuration

- `environment.sdk: ^3.14.0` in `pubspec.yaml`, matching the bundled Dart SDK.
- `android/settings.gradle.kts` declares AGP 9.3.1 and Kotlin 2.4.20.
- `android/gradle/wrapper/gradle-wrapper.properties` pins Gradle 9.5.0.
- `android/app/build.gradle.kts` uses `compileSdk = 37`, `minSdk = 24`,
  `targetSdk = flutter.targetSdkVersion`, Java/Kotlin 17.
- `android/gradle.properties` keeps the Flutter template flags
  `android.newDsl=false` and `android.builtInKotlin=false` required by this
  Flutter/AGP combination.
- Release APKs are built with `tool/build_release.sh`, which deletes only the
  generated `GeneratedPluginRegistrant.java` before building. Debug builds
  register `integration_test`; a stale registrant combined with Gradle's
  release exclusion of dev plugins otherwise fails with
  `package dev.flutter.plugins.integration_test does not exist`.
- Release builds enable R8/minification and read signing values from
  `android/key.properties` when present.
- iOS deployment target and Swift version are set in `ios/Runner.xcodeproj`.
  Background audio, file sharing and open-in-place are declared in
  `ios/Runner/Info.plist`.

## Compatibility notes

- Flutter 3.50.0 and Dart 3.14.0 were confirmed as official stable releases in
  the configured environment before reconstruction.
- `on_audio_query` was removed because its Android build configuration is
  incompatible with AGP 9.x. Android media discovery is implemented natively.
- `metadata_god` was removed because it requires a Rust/cargokit build step.
- `material_ui` is the Material package shipped with Flutter 3.50; application
  imports use `package:material_ui/material_ui.dart`.
- The Android wrapper script and jar are force-tracked so CI and clean clones use
  the pinned Gradle 9.5.0 wrapper directly.

## Verification status

- Android: `flutter analyze`, unit/widget tests and `flutter build apk --debug`
  pass on Linux.
- iOS: the project is configured, but building or running it requires macOS with
  Xcode. iOS behaviour (background audio, interruptions, lock screen) is **not**
  verified in this environment.
- Physical-device integration tests have not been executed.
