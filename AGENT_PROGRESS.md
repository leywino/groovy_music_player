# AGENT_PROGRESS.md — Groovy 3.1 experience overhaul

This is the engineering handoff document for the Groovy 3.1 UI/UX overhaul. It is
updated at every checkpoint. A new session must read this file before touching
code.

## A. Project overview

- **Project:** Groovy — local-first Flutter music player for Android and iOS.
- **Objective:** elevate the entire product experience: visual language, home,
  library, player, queue, search, lyrics, settings, motion, accessibility,
  responsiveness and regression coverage. No functional regressions.
- **Branch:** `main`
- **Version:** `3.0.0+9` (pubspec `3.0.0+9`)
- **Starting commit:** `bbccb0b` (docs: record device visual review evidence)
- **Latest completed commit:** `bbccb0b` (updated as checkpoints land)
- **Working tree at start:** pre-existing user changes preserved, never commit
  them with overhaul work:
  - `M analysis_options.yaml` (adds `macos/**`, `linux/**` analyzer excludes)
  - `D groovy-logo/pdf/logo-*.pdf` (4 brand PDFs, unreferenced)
  - `?? current_status.md` (status snapshot generated for the user)
- **Last update:** 2026-11-28 (session 1)

## B. Overall progress

- [x] Initial architecture audit
- [x] Existing design-system audit
- [ ] Design system foundation
- [ ] Global mini-player + navigation
- [ ] Home and library redesign
- [ ] Full-screen player
- [ ] Queue, search and lyrics
- [ ] Settings and secondary screens
- [ ] Motion and haptics
- [ ] Accessibility and responsive layouts
- [ ] Tests, goldens and final validation

## C. Current phase

**Checkpoint 0 — audit and baseline.** Complete. Next: Checkpoint 1, design
system foundation.

## D. Completed work

### Checkpoint 0 — audit (2026-11-28)

- Read `ROADMAP.md`, `QUALITY_AUDIT.md`, `ARCHITECTURE.md`, `README.md`,
  `CHANGELOG.md`, `PERFORMANCE.md`, `VISUAL_QA.md`, `DEVICE_TESTING.md`.
- Inventoried the presentation layer (`lib/app`, `lib/core`, `lib/features`),
  the playback snapshot API, the test harness and golden harness.
- Verified baseline: `flutter analyze` clean; `flutter test` 122 passed,
  1 skipped; 34 golden baselines.
- Findings that drive the overhaul:
  1. Mini-player lives only in `AppShell`; every pushed route (album, artist,
     songs, playlists, search results detail) loses playback context.
  2. `AlbumCard` / `ArtistAvatar` use bare `GestureDetector` — no ripple, no
     button semantics.
  3. Mini-player has no track-change transition, no loading state, and repeats
     a hard-coded 44 px artwork.
  4. `TrackTile` formats duration inline, has no active-row treatment beyond a
     small icon, and its density varies between screens.
  5. Home "Listening insights" card navigates to `LibraryManagementScreen`
     instead of `InsightsScreen` — defect.
  6. Queue "clear" deletes instantly, without confirmation.
  7. Search result shelves use fixed pixel heights that ignore text scaling.
  8. Settings uses uppercase micro-labels and flat rows throughout.
  9. No haptics anywhere; reduced motion only wraps `MediaQuery`.
  10. `AppMotion` has three durations and one curve; no shared motion helpers.
- No source files modified.

## E. In-progress work

None.

## F. Design decisions

- Keep Riverpod, Drift, the playback service and all platform bridges. This is
  a presentation-layer and interaction overhaul only.
- Keep the existing `Scaffold`-based screens; do not introduce a router package.
- Mini-player strategy: one `MiniPlayer` component, hosted by the shell for
  tabs and by a new `PlayerScaffold` (bottomNavigationBar host) on pushed
  screens. Explicit host per screen; no fragile route-name string checks.
- Motion: extend `AppMotion` with shared durations/curves, plus a
  `motionDuration` helper that collapses to zero under reduced motion.
- Haptics: a single `GroovyHaptics` helper; only meaningful actions vibrate.
- Accessibility: icon-only controls get tooltips and explicit semantics;
  tappable cards become real buttons with ink feedback and min 44 px targets.

## G. Git commit history (this overhaul)

_None yet._

## H. Testing status

| Check | Result |
|---|---|
| `flutter analyze` | Pass (baseline, before changes) |
| `flutter test` | Pass — 122 passed, 1 skipped (baseline) |
| `flutter test test/golden` | Pass (34 baselines, baseline) |
| `dart format` | Run on touched files at each checkpoint |
| Builds | Not run in this session yet |
| Device | Not available in this session |

## I. Known issues and technical debt

- Pre-existing unverified platform behaviour (iOS build, Bluetooth/call focus,
  sleep-timer expiry) from `QUALITY_AUDIT.md` — not addressed here.
- Notification artwork uses an app-private `file://` URI (known, deferred).
- Golden baselines encode the old visual design; they will be regenerated per
  checkpoint only after visual review, never blindly.

## J. Next-session instructions

1. Read this file, then `git status --short` and `git log -5 --oneline`.
2. Inspect `lib/core/theme/app_theme.dart`, `lib/core/widgets/common.dart`,
   `lib/features/shell/app_shell.dart`, `lib/features/player/mini_player.dart`.
3. Continue at the first unchecked item in section B. The checklist is
   authoritative.
4. Preserve the three pre-existing user changes listed in section A; do not
   stage them.
5. Run `dart format`, `flutter analyze`, `flutter test` before each commit.
6. Do not regenerate goldens without visual review; record reviewed baselines
   in section D.
