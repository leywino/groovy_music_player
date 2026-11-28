# Quality audit

Date: 2026-11-28. Branch `rebuild/music-player`.

## Baseline

| Check | Result |
|---|---|
| `flutter --version` | 3.50.0 stable, Dart 3.14.0 |
| `flutter analyze` | No issues |
| `flutter test` | 96 passing (58 unit/widget + 5 lyrics + 2 audio handler + 31 golden) |
| `flutter test test/golden` | 30 passing without baseline updates |
| `flutter build apk --debug` | Passing |
| `flutter build apk --release` | Passing, debug-signing fallback |
| iOS build | Not runnable on Linux |
| Device/simulator run | Blocked: host emulator crashes before boot |
| Library benchmark | 10,000-track in-memory fixture passing |
| Working tree | Clean at audit update |

## What is strong

- Playback state is owned by one service with persisted queue/position and
  tested history, queue-removal, repeat and shuffle transitions.
- Library writes are transactional; scans are incremental, cancellation-safe
  and never delete user rows on a quick scan.
- Database access is reactive and indexed; no full-library loads for lists.
- Search keeps exact matches when fuzzy typo fallback adds results, including
  matches outside the fuzzy projection.
- Design tokens exist for colour, spacing, typography and motion, and 31 golden
  baselines cover screens, states, themes, text scaling and a tablet layout.
- All screens have empty/error/loading treatment, and the equalizer reports
  platform limits instead of faking availability.
- A deterministic 10,000-track benchmark gives measurable repository baselines.

## Gaps found

### Critical / correctness

1. **No runtime evidence.** Notification controls, lock-screen metadata, audio
   focus, headphone unplug, Bluetooth, process death and iOS background audio
   are unverified. This remains the largest release risk.
2. **No release signing.** Release builds use the debug key. This is documented
   but must not be presented as production signing.
3. **iOS integration is unbuilt.** The SwiftPM setup has not been compiled or
   launched. Native bridge contracts are untested on iOS.

### Product

4. No local backup/restore for playlists, favourites, ratings, history or
   settings.
5. No excluded-folder configuration and no folder artwork fallback.
6. No bookmarks, waveform seekbar or offline rediscovery surface.
7. Home sections cannot be reordered or hidden beyond two toggles.
8. Queue lacks swipe-to-remove and does not survive a second saved session.
9. M3U import/export exists, but missing-track recovery is not exposed.

### Visual/accessibility

10. Semantics, contrast and focus-order regression coverage is absent; only
    large-text rendering is covered by goldens.
11. Mini-player and Now Playing have no compact-height golden coverage.
12. Several icon-only controls rely on tooltips but not explicit semantic
    labels.
13. Landscape/tablet layouts are untested; Now Playing is portrait-locked at
    the application level.

### Engineering

14. No database migration tests because the schema is still v1.
15. No measured cold-start, scan, scroll, memory or battery budgets on devices.
16. CI runs goldens as a dedicated Linux job but cannot compare iOS rendering.
17. Integration tests exist but have never run on a device.

## Resolved since baseline

- Lyrics for embedded plain text and LRC with active-line highlighting,
  auto-follow and tap-to-seek.
- Five-star ratings settable from track actions and shown in track information.
- Deterministic golden harness, 31 reviewed baselines and reusable fixtures.
- Home, library and tablet layout overflows and text-scaling defects.
- Album/artist track numbering and artwork-style preview correctness.
- All-time listening insight chart and monthly aggregation.
- Search exact-match loss during fuzzy fallback.
- Performance benchmark and documented budgets.
- Unused package-rename dev dependency removed.
- Device, performance and golden testing documentation.

## Remediation order

1. Local backup/restore with versioned schema and tests.
2. Folder artwork and index exclusions.
3. Accessibility semantics and compact/landscape goldens.
4. Queue swipe actions and saved sessions; missing M3U track recovery.
5. Cold-start and device performance budgets.
6. Platform validation when a working device/macOS host is available.
