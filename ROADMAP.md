# Roadmap

Status of the reconstruction. `Done` means implemented and covered by the
automated checks listed below; `Unverified` means implemented but not executable
in this Linux environment.

## Phase 0 — Audit and planning — Done

- [x] Inspect legacy tree, dependencies and platform configuration.
- [x] Verify Flutter 3.50.0 / Dart 3.14.0.
- [x] Record findings in `AUDIT.md`.
- [x] Define architecture, decisions and toolchain.
- [x] Create reconstruction branch and baseline commits.

## Phase 1 — Toolchain and foundation — Done

- [x] Flutter 3.50 project with Dart 3.14 constraints.
- [x] AGP 9.3.1, Gradle 9.5.0, Kotlin 2.4.20, Java 17, compileSdk 37, minSdk 24.
- [x] Remove web/desktop platform folders and stale platform files.
- [x] Android manifest, permissions, application ID `com.leywin.groovy`.
- [x] iOS deployment target 15.0, background audio, file sharing.
- [x] Dependency audit and removal of incompatible packages.
- [x] Composition root, typed errors, startup failure screen.
- [x] Unit/widget test harness with fake audio engine.

**Acceptance:** `flutter analyze` clean; debug APK builds; 122 automated tests pass.

## Phase 2 — Audio engine — Done (Android verified, iOS unverified)

- [x] `AudioEngine` abstraction over just_audio.
- [x] Queue, shuffle, repeat, seek, speed, sleep timer.
- [x] Background service, media session, notification and lock-screen controls.
- [x] Queue/position persistence and restore.
- [x] Audio focus, interruptions, headphone/Bluetooth unplug handling via
      `audio_session`/`audio_service` configuration.
- [x] Playback history lifecycle with completion/skip detection.
- [x] Error surfacing in snapshot and player UI.
- [x] Playback unit tests (16).

**Acceptance:** lifecycle tests pass; APK builds; native session, notification,
lock screen, background playback and force-stop restore verified on Android 17
(A015) on 2026-11-28. iOS remains unverified.

## Phase 3 — Library — Done

- [x] Android MediaStore bridge and iOS directory source.
- [x] Incremental scan, progress, cancellation, missing-file tracking.
- [x] Metadata and artwork extraction with isolate parsing.
- [x] Drift schema, indexes and reactive queries.
- [x] Search with indexed tokens and fuzzy fallback.
- [x] Duplicate detection and safe cleanup.

**Acceptance:** repository/scan tests (18) pass; scan does not delete user rows.

## Phase 4 — Core music functionality — Done

- [x] Songs, albums, artists, genres, folders.
- [x] Static and smart playlists, favorites, queue management.
- [x] M3U/M3U8 playlist import and export.
- [x] Playlist recovery for unavailable tracks, including M3U imports with
      missing files.
- [x] Recently added/played, most played.
- [x] Search with history and filters.
- [x] Playback history and statistics.

## Phase 5 — Design system — Done

- [x] Sora/Inter typography, ink/paper palette, six accents.
- [x] Spacing and motion tokens.
- [x] Artwork component, fallback gradients, palette extraction.
- [x] Shared cards, tiles, sheets, empty/error states.
- [x] Theme, accent, artwork-style and reduced-motion settings.

## Phase 6 — UI — Done

- [x] Onboarding and permission/import flow.
- [x] Home dashboard with continue listening and collections.
- [x] Library, album, artist, genre, folder and playlist screens.
- [x] Search, mini player, Now Playing, queue.
- [x] Equalizer, track info, metadata editor, insights, management, settings.
- [x] Widget tests for shell, navigation, Now Playing, album/artist details, search and theming.

## Phase 7 — Advanced functionality — Partial

- [x] Android equalizer, presets, bass boost, virtualizer with honest iOS state.
- [x] ReplayGain (track/album, clamped).
- [x] Playback speed and sleep timer.
- [x] Smart playlists, metadata editing, listening insights.
- [x] Gapless queue playback.
- [~] Crossfade implemented as fade transitions, not overlapping decoders.
- [~] Metadata writing supports common MP3/FLAC/MP4 fields; album-artist writes
      are limited by the parser on MP3/MP4 and reported.

## Phase 8 — Performance and polish — Done

- [x] Artwork disk cache with bounded in-memory decoded cache.
- [x] Indexed database queries and streaming lists.
- [x] Isolate metadata parsing.
- [x] Animation durations/curves centralized; reduced-motion support.
- [x] Empty, loading, error and permission-denied states.
- [x] Responsive grids and stable mini-player layout.

## Phase 10 — Release-quality hardening — In progress

- [x] Deterministic golden harness with 34 reviewed baselines.
- [x] Responsive phone/tablet and 1.3× text golden coverage.
- [x] 10,000-track library benchmark and documented repository budgets.
- [x] Release cold start measured on Android 17 (A015): 398–658 ms with a
  restored queue. Debug-build 4.7 s is explicitly not treated as representative.
- [x] Home verified at 130% system font without overflow.
- [x] Device, visual QA, golden and performance documentation.
- [x] Search keeps exact matches when fuzzy fallback adds results.
- [x] Offline LRC/plain lyrics viewer with active-line highlighting and seek.
- [x] Star ratings settable from track actions and visible in track info.
- [x] Versioned local JSON backup/restore for playlists, stats, history, queue,
      named queue sessions and settings.
- [x] Folder exclusions with destructive-free rescans and folder artwork fallback
      (`cover`/`folder`/`albumart`/`front`) on Android and iOS.
- [x] Named saved queue sessions with availability remapping.
- [x] Reorderable and hideable home sections with persisted ordering.
- [x] Compact-height Now Playing and queue golden coverage.
- [x] Accessibility semantics for navigation, cards, track rows and player
  controls.
- [x] Landscape orientation with landscape and large-text golden coverage.
- [ ] Explicit focus traversal coverage.
- [ ] Real release signing and store packaging.
- [ ] Remaining device matrix: Bluetooth/headset unplug, calls/audio focus,
  sleep-timer expiry, large-font/landscape and iOS.

## Phase 9 — Verification and release — In progress

- [x] `dart format`, `flutter analyze`, full test suite.
- [x] Android debug APK build.
- [x] Android release APK builds with R8 and debug-signing fallback.
- [ ] Android release signing with a real keystore (credentials not present).
- [ ] iOS build on macOS/Xcode (`Unverified`).
- [x] Physical Android playback, notification, lock screen, background audio,
  queue/seek/repeat, force-stop restore and equalizer checks (A015, Android 17).
- [ ] Headset unplug, Bluetooth route loss and call/audio-focus interruption
  checks (protected system events; not automatable with adb on the test device).
- [ ] Sleep-timer expiry (scheduling and cancellation verified; 15-minute
  minimum was not waited out).
- [x] Documentation synchronized with implementation.
- [x] CI workflow for analyze/tests/Android build and iOS compile job.
- [ ] Store metadata, screenshots and final release packaging.

## Phase 11 — Product experience overhaul (3.1) — Done

- [x] Persistent mini player on pushed library screens, with a shared artwork
  transition and swipe-up to open the player.
- [x] Navigation, motion and haptic primitives; pressable cards and labelled
  controls.
- [x] Home, library, album/artist, player, queue, search and settings surfaces
  redesigned around shared components.
- [x] Responsive two-column player and landscape support.
- [x] Regression tests for mini-player visibility, queue clear confirmation,
  playback controls and navigation semantics.
- [x] Four new goldens (landscape home/player, large-text songs, player-coupled
  album detail); 38 baselines total.

**Acceptance:** `dart format`, `flutter analyze --fatal-infos` and 132 tests
pass; goldens reviewed; device re-validation still required.

## Known limitations

- iOS cannot be built or exercised on Linux. No claim of device verification.
- Android runtime verification was performed on one Android 17 device (A015).
  The host emulator still crashes before boot, and iOS cannot be built here.
  Bluetooth/headset unplug, calls/audio focus, sleep-timer expiry and the wider
  device matrix remain unverified.
- True crossfade and iOS equalizer are not offered; the UI states this.
- Metadata editing availability varies by container format and parser support.
- The app icon set was generated from the brand logo; store review assets are
  still required.
