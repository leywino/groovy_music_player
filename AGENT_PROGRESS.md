# AGENT_PROGRESS.md — Groovy 3.2 validation & hardening

Engineering handoff for Groovy 3.2: validation of the 3.1 experience overhaul,
real-device defects, accessibility, performance measurement, Android/data
reliability and iOS readiness. The 3.1 design is preserved unless a measured
defect requires a change. Read this before touching code in a new session.

## A. Project overview

- **Project:** Groovy — local-first Flutter music player for Android and iOS.
- **Objective:** raise the whole product experience — visual language, home,
  library, player, queue, search, lyrics, settings, motion, accessibility,
  responsive layouts and regression coverage — without changing playback,
  persistence or platform behaviour.
- **Branch:** `main`
- **Version:** `3.1.0+10` (3.2 is hardening; no release version bump yet)
- **Starting commit:** `b272e94`
- **Latest completed commit:** `b272e94` (3.1 final docs).
- **Working tree at start:** pre-existing user changes preserved and never
  committed with overhaul work:
  - `M analysis_options.yaml` (`macos/**`, `linux/**` analyzer excludes)
  - `D groovy-logo/pdf/logo-*.pdf` (4 unreferenced brand PDFs)
- **Last update:** 2026-11-29

## B. Overall progress

- [x] Initial architecture audit and baseline tests
- [x] Design system foundation (tokens, theme, shared controls)
- [x] Global mini-player and navigation
- [x] Home and library redesign
- [x] Full-screen player redesign
- [x] Queue, search and lyrics
- [x] Settings and secondary screens
- [x] Motion and haptics
- [x] Accessibility semantics and responsive layouts
- [x] Tests, goldens and final validation
- [ ] Physical-device validation of the 3.1 build (not possible here)
- [ ] Explicit focus-traversal regression coverage

## C. Current phase

**3.2 validation and hardening in progress.** See section K for the milestone
checklist and measured evidence.

## D. Completed work

### Checkpoint 0 — audit and baseline (2026-11-28)

- Inspected architecture, routes, theme, shared widgets, player, queue, search
  and the test/golden harness; verified 122 tests + 34 goldens at baseline.
- Recorded ten findings that drove the work (mini-player gaps, bare gesture
  detectors, wrong insights navigation, fixed search shelf heights, etc.).

### Checkpoint 1 — design system foundation

Files: `lib/core/theme/app_theme.dart`, `lib/core/widgets/common.dart`,
`lib/core/widgets/groovy_interaction.dart` (new).

- Added `AppRadii`, `AppMotion.scale` (reduced-motion aware), shared
  emphasized/gentle curves, input decoration and tooltip themes, 44 px targets.
- Added `GroovyHaptics` and `Pressable` (ink, press scale, semantic role).
- Added `ScreenHeader`; refined `SectionHeader`, `EmptyState`.
- Rebuilt `TrackTile`: active accent row + tint, equalizer, tabular duration,
  consistent heights, haptics, semantic label; removed duplicated duration
  formatting.
- Converted `AlbumCard` and `ArtistAvatar` to `Pressable`.

### Checkpoint 2 — mini-player and navigation

Files: `lib/features/player/mini_player.dart`,
`lib/features/player/player_scaffold.dart` (new),
`lib/features/shell/app_shell.dart`, `lib/app/routes.dart`, plus
`tracks_screen`, `album_detail_screen`, `artist_detail_screen`,
`playlists_screen`, `track_info_screen`.

- Mini player now lives on pushed screens via `PlayerScaffold`/
  `MiniPlayerBar`; shell hides it on the Settings tab.
- Mini player redesigned: tinted card, progress line, buffering state, animated
  play/pause and track text, swipe-up to open, shared artwork tag constant.
- Navigation items animate selection, expose `'<label> tab'` semantics, haptic
  on switch.
- Player route uses emphasized slide + fade transition with a route name.

### Checkpoint 3 — home, library and player

- Home: `ScreenHeader`, improved continue card with live progress and
  play/pause, album de-duplication in shelves, fixed insights destination,
  local-library note.
- Library: header stats, section captions, pressable category cards, grouped
  list cards with dividers and tinted icons.
- Player: two-column landscape/tablet layout, artwork swipe to skip, unified
  action bar, active shuffle/repeat backgrounds, accessible favourite/artist
  controls, motion-scale-aware animations.

### Checkpoint 4 — queue, search, lyrics, settings

- Queue: confirm-before-clear, total count, current row highlight, auto-scroll
  only for long queues (no clipped first row), haptics on reorder.
- Search: clearable history, theme-driven field, play-all results, shelf
  heights respect text scaling, album/artist result counts.
- Lyrics: "tap a line to seek" hint, active-line scale semantics, reduced
  motion.
- Settings: screen header, sentence-case section labels, consistent spacing.

### Checkpoint 5 — tests, goldens, documentation

- Added `test/ui_experience_test.dart` (6 tests) covering mini-player
  persistence/exclusion, next control, queue confirmation, navigation semantics
  and collapsed empty state.
- Updated 34 goldens after review and added four: landscape home, landscape
  player, songs at 1.3× text, album detail with mini player. **38 baselines.**
- Updated `README`, `ROADMAP`, `CHANGELOG`, `QUALITY_AUDIT`, `VISUAL_QA`,
  `DEVICE_TESTING` and version strings (`3.1.0`).
- Enabled portrait + landscape orientations; added golden coverage.

## E. In-progress work

None. All intended 3.1 code and tests are complete.

## F. Design decisions

- Presentation-layer overhaul only. Riverpod, Drift, playback service, platform
  bridges and database schema untouched.
- Mini-player hosting is explicit per screen (`PlayerScaffold`), not a global
  overlay or route-name string checks. This keeps bottom insets and scrolling
  predictable and avoids duplicate mini players.
- Motion tokens are shared; every new animation calls `AppMotion.scale` so the
  reduced-motion setting is honoured.
- Haptics only on meaningful actions (tabs, taps, toggles, reorder), never on
  every pointer event.
- `Pressable` replaces bare gesture detectors on cards so semantics and ink
  feedback are consistent.
- Landscape is allowed at the application level; the player switches to a
  two-column layout at ≥720 logical px. Portrait remains the primary target.
- Goldens were regenerated only after contact-sheet review; the four new ones
  cover the new behaviours rather than the old visual language.

## G. Git commit history (this overhaul)

| Commit | Message | Work |
|---|---|---|
| `431f4a1` | docs: start Groovy 3.1 experience overhaul | audit + progress file |
| `c80e344` | feat(ui): overhaul product experience for 3.1 | design system, mini player, screens, tests, goldens, docs |
| `fc8c8ad` | docs: record 3.1 checkpoint hash | hash + status snapshot sync |

## H. Testing status

| Check | Result |
|---|---|
| `dart format --set-exit-if-changed lib test integration_test` | Pass (0 changed) |
| `flutter analyze --fatal-infos` | Pass — no issues |
| `flutter test` | **132 passed, 1 skipped**, exit 0 |
| `flutter test test/golden` | 38 baselines pass without updates |
| `flutter test test/ui_experience_test.dart` | 6/6 pass |
| `flutter build apk --debug` | Pass — `app-debug.apk` built (123 s) |
| Android release build | Not run in this session |
| iOS build | Not runnable on Linux |
| Physical device | Not available; 3.1 not device-validated |

## I. Known issues and technical debt

- 3.1 has no physical-device or iOS validation. Safe areas, landscape,
  keyboard insets and gestures need a device pass.
- Focus-traversal order has no automated coverage.
- Settings is functional and consistently grouped but still a flat list; a
  card-based grouping was intentionally deferred.
- Notification artwork still uses an app-private `file://` URI (known 3.0
  issue, unchanged).
- iOS build, Bluetooth/headset, call/audio-focus and sleep-timer expiry remain
  unverified (pre-existing).
- Performance was not re-measured; the mini player only rebuilds itself on
  progress updates, but no new benchmark was recorded.

## J. Next-session instructions (3.2)

1. Read section K first; it records what was actually verified and how.
2. Device target is the A015 over `adb connect 192.168.0.168:5555`.
3. Release APK is debug-signed; production signing keys are still unavailable.
4. Preserve `analysis_options.yaml` and the deleted logo PDFs; never stage them.
5. Do not claim iOS compatibility: no macOS/Xcode build has been run.

## J1. Legacy 3.1 next-session instructions

1. Read this file, then `git status --short` and `git log -5 --oneline`.
2. Inspect `lib/features/player/player_scaffold.dart`, `mini_player.dart`,
   `lib/core/widgets/common.dart`, `lib/core/widgets/groovy_interaction.dart`,
   and the 38 goldens in `test/golden/goldens/`.
3. Run `flutter analyze --fatal-infos` and `flutter test` before changing
   anything.
4. Validate on a physical Android device: mini player on library screens,
   player expansion, landscape, large text, queue clear confirmation and
   settings tab exclusion. Record results in `DEVICE_TESTING.md`.
5. Do not revert the explicit mini-player host design or the landscape support
   without a replacement that keeps both.
6. Preserve the pre-existing user changes from section A; never stage them.
7. If a visual change is intended, update goldens only after reviewing a
   contact sheet; add a baseline for new behaviour rather than replacing one.

## K. Groovy 3.2 — validation & hardening

### K1. Plan

- [x] Audit the 3.1 tree, commits, docs and pre-existing user changes.
- [x] Physical-device pass: navigation, mini player, player, landscape, large
      text, queue, notification, restore, cold start, memory.
- [x] Accessibility fixes: single semantics nodes on cards/tabs, contextual
      “See all”, decorative progress, contrast-safe accents, 44 px targets.
- [x] Accessibility tests: contrast, card labels, section actions, touch
      targets, slider, keyboard traversal, settings labels, reduced motion.
- [x] Sleep-timer expiry and cancel regression tests (injectable clock).
- [x] Database: v1 schema snapshot, fresh creation, indexes, reopen,
      constraints, cascade, rollback, partial rows.
- [x] Backup: malformed records no longer abort restore; failed track-stat
      restore rolls back atomically.
- [ ] Notification artwork `content://` verification on device.
- [ ] Scroll/queue/progress measurements and documented budgets.
- [ ] Release build verification and signing-blocker documentation.
- [ ] iOS readiness audit and build checklist.
- [ ] Full format/analyze/test/golden/coverage run and doc updates.

### K2. Device evidence (A015, Android 17/API 37)

- Release `3.1.0+10`, 1080×2400, density 420, connected over TCP
  `192.168.0.168:5555`.
- Verified: home/library/albums/album detail, mini player, full player,
  landscape player (`ROTATION_90`), settings without mini player, queue sheet
  and clear confirmation, notification with artwork, 130% text, force-stop
  restore preserving queue/mini player.
- Cold starts after force-stop: 435, 309, 367, 312 ms (`am start -W`).
- Memory after use: TOTAL PSS 201,967 KB; Native Heap 35,157 KB; Code
  26,876 KB.
- Confirmed defect: SystemUI artwork loader logged
  `ErrnoException: open failed: ENOENT` for the app-private file URI.
- Confirmed defect: screen readers announced duplicated card labels, ambiguous
  “See all” actions and a bare `14` progress value.
- Blocked: Bluetooth/headset unplug and incoming calls (protected system
  events); iOS build (no macOS/Xcode); production signing keys.

### K3. Defects fixed so far

- Card/tab semantics duplicated child text; now one actionable node.
- “See all” actions did not name their section; now “See all <section>”.
- Mini-player/continue-card progress exposed a meaningless numeric description;
  now decorative (`ExcludeSemantics`).
- Light-theme accents failed 4.5:1 when used as text; `AppTheme` now derives a
  contrast-safe accent, and `onPrimary` picks the higher-contrast foreground.
- Track-row overflow menu was 36 px; now ≥44 px.
- Malformed backup values (`favorite: "yes"`, non-numeric ratings, bad saved
  queues/settings) could abort a restore; they are now skipped/reset safely.
- Sleep-timer expiry had no regression coverage and used an uninjectable wall
  clock; added `clock` injection and expiry/cancel tests.
