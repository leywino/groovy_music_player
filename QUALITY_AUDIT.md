# Quality audit

Date: 2026-11-28. Branch `rebuild/music-player`.

## Baseline

| Check | Result |
|---|---|
| `flutter --version` | 3.50.0 stable, Dart 3.14.0 |
| `flutter analyze` | No issues |
| `flutter test` | 89 passing (57 unit/widget + 2 audio handler + 30 golden) |
| `flutter test test/golden` | 30 passing without baseline updates |
| `flutter build apk --debug` | Passing |
| `flutter build apk --release` | Passing, debug-signing fallback |
| iOS build | Not runnable on Linux |
| Device/simulator run | Blocked: host emulator crashes before boot |
| Library benchmark | 10,000-track in-memory fixture passing |
| Working tree | Docs and benchmark additions uncommitted at audit time |

## What is strong

- Playback state is owned by one service with persisted queue/position and
  tested history, queue-removal, repeat and shuffle transitions.
- Library writes are transactional; scans are incremental, cancellation-safe
  and never delete user rows on a quick scan.
- Database access is reactive and indexed; no full-library loads for lists.
- Search keeps exact matches when fuzzy typo fallback adds results, including
  matches outside the fuzzy projection.
- Design tokens exist for colour, spacing, typography and motion, and 30 golden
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

4. Lyrics are stored during indexing but have no user interface.
5. Ratings are stored and supported by smart playlists but cannot be set in the
   UI.
6. No local backup/restore for playlists, favourites, ratings, history or
   settings.
7. No excluded-folder configuration and no folder artwork fallback.
8. No bookmarks, waveform seekbar or offline rediscovery surface.
9. Home sections cannot be reordered or hidden beyond two toggles.
10. Queue lacks swipe-to-remove and does not survive a second saved session.
11. M3U import/export exists, but missing-track recovery is not exposed.

### Visual/accessibility

12. Semantics, contrast and focus-order regression coverage is absent; only
    large-text rendering is covered by goldens.
13. Mini-player and Now Playing have no compact-height golden coverage.
14. Several icon-only controls rely on tooltips but not explicit semantic
    labels.
15. Landscape/tablet layouts are untested; Now Playing is portrait-locked at
    the application level.

### Engineering

16. No database migration tests because the schema is still v1.
17. No measured cold-start, scan, scroll, memory or battery budgets on devices.
18. CI does not yet run goldens as a dedicated job or upload visual diffs.
19. Integration tests exist but have never run on a device.
20. Golden baselines are Linux-only; iOS rendering is unverified.

## Resolved since baseline

- Deterministic golden harness, 30 reviewed baselines and reusable fixtures.
- Home, library and tablet layout overflows and text-scaling defects.
- Album/artist track numbering and artwork-style preview correctness.
- All-time listening insight chart and monthly aggregation.
- Search exact-match loss during fuzzy fallback.
- Performance benchmark and documented budgets.
- Unused package-rename dev dependency removed.
- Device, performance and golden testing documentation.

## Remediation order

1. Lyrics (offline LRC/plain) + rating controls.
2. Local backup/restore with versioned schema and tests.
3. Folder artwork and index exclusions.
4. Accessibility semantics and compact/landscape goldens.
5. Queue swipe actions and saved sessions; missing M3U track recovery.
6. Cold-start and device performance budgets.
7. Platform validation when a working device/macOS host is available.
