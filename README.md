# Groovy

A premium local music player for Android and iOS. Your files, your library,
your listening history — entirely on your device.

![Groovy](assets/images/logo.png)

## Highlights

- **Reliable background playback** with queue persistence, named saved queue
  sessions, media notifications,
  lock-screen controls, audio focus and interruption handling.
- **Offline library** indexed from Android MediaStore or iOS app storage, with
  incremental scans, duplicate detection, folder exclusions, folder artwork
  fallback and missing-file recovery.
- **Artwork-first interface**: immersive Now Playing, palette-derived backgrounds,
  shared artwork transitions, a persistent mini player across library screens,
  responsive landscape layouts and queue.
- **Smart organization**: albums, artists, genres, folders, favorites, recently
  added/played, most played, static and rule-based smart playlists, plus M3U
  playlist import and export.
- **Real audio features**: Android equalizer, bass boost, virtualizer, ReplayGain,
  playback speed, sleep timer, fade transitions and gapless queue playback.
- **Lyrics and ratings**: offline plain/LRC lyrics with synced highlighting and
  tap-to-seek, plus five-star ratings used by smart playlists.
- **Portable data**: versioned JSON backup and merge-safe restore of settings,
  queue, named queue sessions, stats, ratings, playlists and history.
- **Listening insights** built from local playback history, with a clear-history
  control.
- **Personalization**: light/dark/system themes, six accents, artwork shapes,
  reduced motion and reorderable, hideable home sections.

No account, no ads, no network calls, no streaming.

## Stack

Flutter 3.50 · Dart 3.14 · Riverpod 3 · just_audio + audio_service · Drift/SQLite
· Android MediaStore + AudioEffect · AVAudioSession

See [TOOLCHAIN.md](TOOLCHAIN.md) for exact versions.

## Development

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter run
```

Release builds should use the wrapper script so a stale generated plugin
registrant cannot leak the dev-only `integration_test` plugin into release
compilation:

```bash
tool/build_release.sh
```

Platforms are limited to Android and iOS. Android requires SDK 24+; iOS requires
15.0+. Building iOS needs macOS with Xcode.

## Documentation

- [AUDIT.md](AUDIT.md) — legacy findings
- [ARCHITECTURE.md](ARCHITECTURE.md) — modules, data flow, playback and indexing
- [ROADMAP.md](ROADMAP.md) — status and acceptance criteria
- [DECISIONS.md](DECISIONS.md) — trade-offs
- [TOOLCHAIN.md](TOOLCHAIN.md) — versions and compatibility
- [CHANGELOG.md](CHANGELOG.md) — release history
- [QUALITY_AUDIT.md](QUALITY_AUDIT.md) — quality baseline and open gaps
- [NAMIDA_BENCHMARK.md](NAMIDA_BENCHMARK.md) — feature benchmark
- [GOLDEN_TESTING.md](GOLDEN_TESTING.md) — visual regression system
- [VISUAL_QA.md](VISUAL_QA.md) — reviewed screens and defects
- [DEVICE_TESTING.md](DEVICE_TESTING.md) — on-device validation checklists
- [PERFORMANCE.md](PERFORMANCE.md) — measured library performance

## Verification status

132 automated tests (38 golden baselines), analysis, debug and release builds
pass on Linux. Android 17 device validation on an A015 covered onboarding,
library scanning and artwork fallback, playback, background audio, notification
and lock-screen controls, queue/seek/repeat/shuffle, force-stop restore,
equalizer presets, bass boost, virtualizer, sleep timer, lyrics empty state and
track information. The 3.1 experience overhaul has automated and golden
coverage but has not been re-validated on a physical device. Bluetooth/headset
unplug, call/audio-focus interruption, timer expiry and iOS remain unverified;
iOS cannot be built on Linux. See DEVICE_TESTING.md for evidence and
ROADMAP.md for remaining release checks.
