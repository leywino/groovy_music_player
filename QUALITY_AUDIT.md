# Quality audit

Date: 2026-11-28. Branch `main`.

## Baseline

| Check | Result |
|---|---|
| `flutter --version` | 3.50.0 stable, Dart 3.14.0 |
| `flutter analyze` | No issues |
| `flutter test` | 132 passing (82 unit/widget + 5 lyrics + 5 backup + 2 audio handler + 38 golden) |
| `flutter test test/golden` | 38 passing without baseline updates |
| `flutter build apk --debug` | Passing |
| `flutter build apk --release` | Passing, debug-signing fallback |
| iOS build | Not runnable on Linux |
| Physical Android | A015, Android 17/SDK 37: partial validation (2026-11-28) |
| Android emulator | Blocked: crashes before boot on this host |
| Library benchmark | 10,000-track in-memory fixture passing |
| User-owned changes | `analysis_options.yaml` and logo PDF deletions preserved outside this work |

## What is strong

- Playback state is owned by one service with persisted queue/position and
  tested history, queue-removal, repeat and shuffle transitions.
- Library writes are transactional; scans are incremental, cancellation-safe
  and never delete user rows on a quick scan.
- Database access is reactive and indexed; no full-library loads for lists.
- Search keeps exact matches when fuzzy typo fallback adds results, including
  matches outside the fuzzy projection.
- Design tokens exist for colour, spacing, typography and motion, and 34 golden
  baselines cover screens, states, themes, text scaling and a tablet layout.
- All screens have empty/error/loading treatment, and the equalizer reports
  platform limits instead of faking availability.
- A deterministic 10,000-track benchmark gives measurable repository baselines.

## Gaps found

### Critical / correctness

1. **Partial runtime evidence.** Android 17 validation covered playback,
   background audio, notification and lock-screen controls, seek/queue/repeat,
   force-stop restore, equalizer/bass/virtualizer, sleep timer and track info.
   Bluetooth, headset unplug, incoming calls, audio-focus loss and iOS remain
   unverified. These are the largest remaining release risks.
2. **No release signing.** Release builds use the debug key. This is documented
   but must not be presented as production signing.
3. **iOS integration is unbuilt.** The SwiftPM setup has not been compiled or
   launched. Native bridge contracts are untested on iOS.

### Product

4. No bookmarks, waveform seekbar or offline rediscovery surface.

### Visual/accessibility

5. Semantics now cover navigation tabs, cards, track rows, player controls and
   lyrics, but focus-order regression coverage is still absent.
6. Icon-only controls carry tooltips and semantic labels; contrast has not been
   measured with an automated checker.
7. Landscape is enabled and covered by goldens (home, player) plus a
   large-text songs golden; physical-device landscape, foldables and dynamic
   safe areas remain unverified.

### Engineering

8. No database migration tests because the schema is still v1.
9. Cold start is measured on one Android device; scan, scroll, memory, battery
   and iOS budgets are still unmeasured.
10. CI runs goldens as a dedicated Linux job but cannot compare iOS rendering.
11. Integration tests exist but have never run on a device.

## Resolved since baseline

- Persistent mini player on pushed library, playlist, album, artist and
  track-info screens, with route-aware exclusion on the player and settings.
- Shared motion/radius/spacing tokens, pressable cards and haptic feedback.
- Home, library, player, queue, search and settings visual pass with 38
  reviewed goldens, including landscape and large-text coverage.
- Insights card navigated to the wrong screen; queue clear had no confirmation;
  search shelves ignored text scale; home shelves repeated albums.
- Navigation, card and player semantics, plus landscape orientation support.
- Lyrics for embedded plain text and LRC with active-line highlighting,
  auto-follow and tap-to-seek.
- Five-star ratings settable from track actions and shown in track information.
- Deterministic golden harness, 34 reviewed baselines and reusable fixtures.
- Home, library and tablet layout overflows and text-scaling defects.
- Album/artist track numbering and artwork-style preview correctness.
- All-time listening insight chart and monthly aggregation.
- Search exact-match loss during fuzzy fallback.
- Performance benchmark and documented budgets.
- Unused package-rename dev dependency removed.
- Versioned local backup/restore for settings, queue, named queue sessions,
  stats, ratings, playlists and history, with merge-safe restore and tests.
- Folder index exclusions and `cover`/`folder`/`albumart`/`front` artwork
  fallback on Android MediaStore and iOS sandbox folders.
- Named saved queue sessions with missing-track remapping and position restore.
- Swipe-to-remove on queue rows, covered by a widget test.
- Reorderable and hideable home sections with persisted preference order and
  a dedicated editor.
- Playlists surface unavailable tracks with a one-tap removal action, including
  entries imported from M3U files whose files no longer exist.
- Physical Android validation of playback, media session, lock screen,
  force-stop restore, queue, equalizer, sleep timer and artwork fallback.
- Device fixes for album artwork fallback, startup queue loss, equalizer
  preset levels and MediaStore sample rate, with regressions.
- Device, performance and golden testing documentation.

## Remediation order

1. Accessibility semantics, focus coverage and landscape goldens.
2. Scroll, scan, memory, battery and iOS performance budgets.
3. Remaining platform checks: Bluetooth/headset unplug, calls/audio focus,
   sleep-timer expiry and iOS on a macOS host.
