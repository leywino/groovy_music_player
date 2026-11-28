# Quality audit

Date: 2026-11-28. Branch `rebuild/music-player`.

## Baseline

| Check | Result |
|---|---|
| `flutter --version` | 3.50.0 stable, Dart 3.14.0 |
| `flutter analyze` | No issues |
| `flutter test` | 57 passing |
| `flutter build apk --debug` | Passing |
| `flutter build apk --release` | Passing, debug-signing fallback |
| iOS build | Not runnable on Linux |
| Device/simulator run | Blocked: host emulator crashes before boot |
| Working tree at audit | `pubspec.lock` modified after package rename to `com.leywin.groovy` |

## What is strong

- Playback state is owned by one service with persisted queue/position and
  tested history transitions.
- Library writes are transactional; scans are incremental, cancellation-safe
  and never delete user rows on a quick scan.
- Database access is reactive and indexed; no full-library loads for lists.
- Design tokens exist for colour, spacing, typography and motion.
- All screens have empty/error/loading treatment, and the equalizer reports
  platform limits instead of faking availability.
- 57 automated tests cover playback, repositories, scan, M3U, search and key
  widget flows.

## Gaps found

### Critical / correctness

1. **No runtime evidence.** Notification controls, lock-screen metadata, audio
   focus, headphone unplug, Bluetooth, process death and iOS background audio
   are unverified. This remains the largest release risk.
2. **No golden visual regression system.** Widget tests assert text but cannot
   catch overflow, clipping, contrast or layout regressions.
3. **No release signing.** Release builds use the debug key. This is documented
   but must not be presented as production signing.
4. **iOS integration is unbuilt.** The SwiftPM setup has not been compiled or
   launched. Native bridge contracts are untested on iOS.

### Product

5. Lyrics are stored during indexing but have no user interface.
6. Ratings are stored and supported by smart playlists but cannot be set in the
   UI.
7. No local backup/restore for playlists, favourites, ratings, history or
   settings.
8. No excluded-folder configuration and no folder artwork fallback.
9. No bookmarks, waveform seekbar or offline rediscovery surface.
10. Home sections cannot be reordered or hidden beyond two toggles.
11. Queue lacks swipe-to-remove and does not survive a second saved session.

### Visual/accessibility

12. No large-text, contrast, semantics or focus regression coverage.
13. Mini-player and Now Playing have no compact-height golden coverage.
14. Several icon-only controls rely on tooltips but not explicit semantic
    labels.
15. Landscape/tablet layouts are untested; Now Playing is portrait-locked at
    the application level.

### Engineering

16. `change_app_package_name` remains in dev dependencies after the package
    rename; it is not needed at runtime or build time.
17. No database migration tests because the schema is still v1.
18. No performance fixtures or measured budgets.
19. CI does not run golden tests or produce visual diffs.
20. Integration tests exist but have never run on a device.

## Remediation order

1. Deterministic golden harness and baselines for components and primary
   screens.
2. Lyrics (offline LRC/plain) + rating controls.
3. Local backup/restore with versioned schema and tests.
4. Folder artwork/index exclusions.
5. Accessibility semantics and large-text goldens.
6. Performance fixtures and measured budgets.
7. Platform validation when a working device/macOS host is available.
