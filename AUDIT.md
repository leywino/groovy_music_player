# Audit — legacy Groovy

Audit performed before reconstruction on the legacy `firstproject` codebase.

## What existed

- Flutter app targeting Android, iOS, web, Windows, Linux and macOS.
- Monolithic `lib/` tree with UI, playback, database and platform code mixed together.
- `just_audio` + `audio_service` playback with no dedicated queue/service boundary.
- `on_audio_query` for Android media discovery and `metadata_god` for tag writing.
- Older Gradle/AGP/Kotlin configuration and default Flutter icons/branding.
- A single `feature_graph.png` and prose README as the only documentation.
- No tests, no CI, no consistent error handling or logging.
- Platform folders present but unmaintained; desktop/web targets could not be
  considered supported products.

## Findings

### Toolchain

- Flutter/Dart versions predated current stable and current language features.
- Gradle, AGP and Kotlin versions were mutually outdated. `on_audio_query`
  pulled an Android Gradle Plugin generation incompatible with a current
  toolchain, which blocked a clean upgrade.
- Android `compileSdk`, `targetSdk` and permission model were behind current
  platform requirements (scoped media permissions, foreground service types).
- iOS deployment target and background-audio configuration were stale.
- Six platform folders created maintenance and build surface for targets that
  were not part of the product.

### Architecture

- UI widgets owned playback and persistence concerns directly.
- No repository interfaces; database access leaked into screens.
- No incremental scan strategy: library refresh could rescan everything.
- Playback state was not persisted; queue and position were lost on restart.
- No audio focus/interruption policy beyond package defaults.
- Artwork decoding and metadata parsing ran on the UI isolate.

### Dependencies

| Package | Verdict | Reason |
| --- | --- | --- |
| `on_audio_query` | removed | AGP incompatibility; MediaStore bridge is small and auditable |
| `metadata_god` | removed | Rust/cargokit build requirement, poor fit for a pure Flutter toolchain |
| desktop/web plugins | removed | out of product scope |
| `just_audio`, `audio_service` | retained | maintained, correct background/media-session primitives |
| `sqflite`-style persistence | replaced | Drift provides typed queries, streams and migrations |

### Product gaps

- No queue screen, no smart playlists, no listening insights.
- No incremental indexing, duplicate/missing-file handling or scan progress.
- No equalizer, ReplayGain, sleep timer or playback speed.
- No onboarding, permission education or empty-state guidance.
- No cohesive design system; screens were template-shaped.
- No metadata editor or safe tag-writing path.

## Disposition

The legacy Dart source, tests and unsupported platform folders were removed.
Brand assets (logo files, splash artwork) and the project name were kept. The
repository was rebuilt on a new architecture rather than refactored in place.
The legacy branches remain available in Git for reference.
