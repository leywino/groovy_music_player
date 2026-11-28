# Current status

Snapshot: 2026-11-28 · branch `main` · version `3.1.0+10` · latest commit
`c80e344` (3.1 experience overhaul)

Groovy is a local-first Flutter music player for Android and iOS. No account,
no server, no streaming. This file is a point-in-time summary; `ROADMAP.md`,
`QUALITY_AUDIT.md` and `AGENT_PROGRESS.md` hold the detailed history.

## At a glance

| Area | Status |
|---|---|
| Foundation (Flutter 3.50 / Dart 3.14, Android + iOS only) | Done |
| Audio engine, background playback, media session | Done on Android; iOS unverified |
| Library indexing (MediaStore / iOS sandbox, incremental scans) | Done |
| Core music features (library, playlists, search, history) | Done |
| Design system and full screen set | Done |
| 3.1 product experience overhaul | Done, automated + golden verified |
| Performance and polish | Done, device budgets partly measured |
| Release hardening | In progress |
| Release readiness | **Not ready** — signing, device matrix and iOS remain open |

## Verified now (Linux host, this working copy)

| Check | Result |
|---|---|
| `dart format --set-exit-if-changed` | Clean, 0 files changed |
| `flutter analyze --fatal-infos` | No issues found |
| `flutter test` | 132 passed, 1 skipped, exit 0 |
| Golden baselines | 38 PNGs in `test/golden/goldens/`, passing without updates |
| Test declarations | 133 across 18 test files |
| Library benchmark | 10,000-track in-memory fixture passing |
| Dart source | 21,472 lines in `lib/`, 3,711 lines in `test/` |

Builds: the 3.1 debug APK builds on this host (`app-debug.apk`, 2026-11-28).
The last release APK build was 3.0 (debug-signing fallback); release was not
re-run for 3.1.

## What is implemented

**Experience (3.1)** — persistent mini player on pushed library, playlist,
album, artist and track-info screens with a shared artwork transition and
swipe-up expansion; responsive two-column player on tablet/landscape; swipe on
artwork to change tracks; motion tokens with reduced-motion support; pressable
cards and tasteful haptics; semantic labels for navigation, cards, track rows,
player controls and lyrics; landscape orientation; queue confirmation before
clearing; clearable search history; album de-duplication on home.

**Playback** — queue, shuffle, repeat, seek, speed, sleep timer, gapless queue
source, volume fades, ReplayGain, queue/position persistence, playback history
with skip/completion detection, error surfacing. Background service,
notification, lock screen and media buttons via `audio_service` /
`audio_session`.

**Library** — Android MediaStore bridge and iOS sandbox scan, incremental
scans with cancellation and progress, missing-file tracking without deleting
user rows, duplicate detection, folder exclusions, folder-artwork fallback,
artwork disk cache and palette extraction.

**Organization** — songs, albums, artists, genres, folders, favorites, static
and rule-based smart playlists, M3U/M3U8 import and export, recently
added/played, most played, search with exact-plus-fuzzy fallback, ratings,
offline plain/LRC lyrics with synced highlighting.

**System** — Android equalizer/presets/bass boost/virtualizer, track info,
metadata editor with atomic writes, listening insights, versioned JSON
backup/restore, named queue sessions, reorderable home sections, six accents,
light/dark/system themes, reduced motion.

## Device verification

Device evidence belongs to the 3.0 build: A015, Android 17 (SDK 37),
`com.leywin.groovy` 3.0.0+9. It covered onboarding and first scan, embedded and
fallback artwork, play/pause/seek/next/previous, queue select/remove, shuffle
and repeat-all, auto-advance, background playback, notification and lock-screen
controls, force-stop restore, equalizer presets and manual bands, bass boost,
virtualizer, sleep-timer set/cancel, lyrics empty state, track info, release
cold start (398–658 ms with restored queue) and Home at 130% font.

**The 3.1 overhaul has not been run on a physical device.** Safe areas,
landscape, keyboard insets and gestures still need a device pass.

## Open gaps

**Release blockers**
- No real release signing; release builds use the debug key.
- iOS has never been built or run (no macOS/Xcode here). Native bridge
  contracts are untested on iOS.
- Android device matrix incomplete: Bluetooth/headset unplug, incoming
  calls/audio-focus loss, sleep-timer expiry and the wider device range are
  unverified. The host emulator crashes before boot.

**Product / quality**
- Focus-traversal order has no automated coverage.
- Integration test exists but has never run on a device.
- Device budgets for scroll, scan, memory, battery and iOS are unmeasured.
- No database migration tests (schema is still v1).
- Crossfade is volume fades, not overlapping decoders; iOS has no equalizer.
- Metadata editing is limited by parser support (e.g. album artist on MP3/MP4).
- Notification artwork uses an app-private `file://` URI; SystemUI logs
  `FileNotFoundException` although artwork renders. Should move to a
  `FileProvider` `content://` URI.
- Settings remains a consistent but flat list; card grouping was deferred.
- Store metadata, screenshots and final packaging not produced.

## Working tree state

Only the preserved user changes are uncommitted:

- `analysis_options.yaml` — analyzer excludes for `macos/**` and `linux/**`.
- `groovy-logo/pdf/logo-{black,color,no-background,white}.pdf` — deleted. Not
  referenced by code, docs or build config.

## Suggested next steps

1. Run the 3.1 build on the Android device: mini player across screens, player
   expansion, landscape, large text, queue clear confirmation.
2. Add focus-traversal and contrast regression coverage.
3. Set up real release signing and produce store assets.
4. Build and smoke-test iOS on a macOS host before claiming iOS support.
