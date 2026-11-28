# Device testing

Groovy targets Android and iOS only. Automated checks run on Linux; they cannot
prove media-session, notification, audio-focus or lock-screen behavior.

## Environment status

| Environment | Status |
|---|---|
| Linux host, Flutter 3.50.0 | Analysis, tests, goldens and Android builds run |
| Android emulator | Blocked: emulator SIGSEGVs before Android boots on this host |
| Physical Android device | A015, Android 17 (SDK 37), arm64-v8a, `00116648L009314` |
| macOS / Xcode / iOS simulator | Not available |
| Physical iPhone | Not available |

The 3.1 experience overhaul (mini-player hosting, landscape, redesigned player
and queue) has automated and golden coverage but was **not run on a physical
device**; the results below belong to the 3.0 build.

Android runtime verification is **partial**. Playback, background audio,
notification, lock screen, force-stop restore, queue, seek, repeat/shuffle,
equalizer, bass boost, sleep-timer scheduling and track information passed on
the device above. Bluetooth/headset unplug, calls, audio-focus loss, timer
expiry, large-font/landscape combinations and all iOS behavior remain
unverified.

## Android checklist

Prerequisites: Android 8.0+ device, USB debugging, a music folder containing
MP3/FLAC/M4A files, and a Bluetooth or wired headset.

### First launch
- [ ] Fresh install shows onboarding and requests audio permission only.
- [ ] Denying permission leaves the app usable with an explanation.
- [ ] Granting permission scans without blocking navigation.
- [ ] Android 13+ notification permission is requested separately.
- [ ] Scan progress, cancellation and completion states are correct.

### Library
- [ ] Tracks, albums, artists, genres, folders and playlists populate correctly.
- [ ] Artwork loads from embedded and folder images.
- [ ] Incremental rescan detects added, edited, renamed and deleted files.
- [ ] Deleted files appear as missing and can be purged.
- [ ] Duplicate view identifies duplicates without deleting automatically.
- [ ] Import, tag editing and M3U export succeed or fail with a clear message.

### Playback
- [ ] Play, pause, seek, next, previous and queue reorder are reliable.
- [ ] Shuffle and all repeat modes behave at queue boundaries.
- [ ] Locking the screen and backgrounding continue playback.
- [ ] Notification shows artwork, metadata and working controls.
- [ ] Lock-screen controls and headset buttons work.
- [ ] Bluetooth disconnect pauses; reconnect behaves predictably.
- [ ] Incoming call pauses and resumes per platform policy.
- [ ] Audio focus loss (another player, navigation prompt) pauses correctly.
- [ ] Force-stop and relaunch restore queue and position.
- [ ] Equalizer, bass boost and virtualizer attach to the active session.
- [ ] Sleep timer stops playback at expiry.
- [ ] Gapless queue transitions do not click or reorder metadata.

### UI and lifecycle
- [ ] Navigating all tabs, details, Now Playing and sheets has no overflow.
- [ ] Mini-player persists across tabs and expands correctly.
- [ ] Search keyboard does not cover results.
- [ ] Large font and display-size settings preserve controls.
- [ ] Dark/light/accent themes and reduced-motion setting apply.
- [ ] Process death during playback restores a coherent state.
- [ ] Battery optimization does not kill active playback unexpectedly.

Record device model, Android version, build hash, date and evidence paths.

## iOS checklist

Requires macOS with Xcode, CocoaPods or SwiftPM as resolved by Flutter, a
development team and a physical iPhone for audio validation.

### Build and import
- [ ] `flutter build ios --debug --no-codesign` succeeds on macOS.
- [ ] Signing and `com.leywin.groovy` bundle identifier are accepted.
- [ ] Document picker imports audio into the app sandbox.
- [ ] Imported files survive relaunch and appear after rescan.
- [ ] Large imports show progress and do not block the UI.
- [ ] Files shared through the Files app are handled correctly.

### Playback and system integration
- [ ] Background audio continues with the screen locked.
- [ ] Control Center and lock screen show correct metadata and artwork.
- [ ] Remote play/pause/next/previous commands work.
- [ ] AVAudioSession activates and deactivates cleanly.
- [ ] Interruptions (call, Siri, another app) pause and resume correctly.
- [ ] Route changes (headphones, Bluetooth, AirPods removal) pause correctly.
- [ ] Queue and position restore after termination.
- [ ] Sleep timer and fade transitions work in the background.
- [ ] Equalizer correctly reports unsupported status; no fake controls.

### UI
- [ ] Safe areas are respected on notched and Dynamic Island devices.
- [ ] Now Playing, queue, search and settings have no clipping.
- [ ] Document picker and sheets behave with keyboard and gestures.
- [ ] Light/dark themes and large text remain readable.

## Test matrix

| Class | Target |
|---|---|
| Small phone | 360–393 logical px, Android 8–13 |
| Large phone | 430 logical px, latest Android |
| Tablet | 800 logical px, Android tablet |
| iPhone | Notched and Dynamic Island models |
| iPad | If tablet layout is claimed |

Emulator/simulator results are useful for layout but do not count as audio,
notification or lock-screen verification. Physical devices are required for
those.

## Reporting a run

Append a dated section with:

```text
Device / OS / build:
Checks passed:
Checks failed:
Evidence (screenshots, logs):
Known limitations:
```

## Run — 2026-11-28 — A015, Android 17 (SDK 37)

Build: `com.leywin.groovy` 3.0.0+9. Debug APK for in-app checks and a release
APK (debug-signed) for cold-start timings. Final code commit for the run:
`fd7a351` plus the documentation update that records it. Evidence is under
`/tmp/opencode/device/` on the validation host (local-only; not committed).

| Area | Result | Evidence |
|---|---|---|
| Install, cold launch, onboarding | PASS | `01_launch.png`, `86_fresh_onboarding.png`, `87_onboarding3.png` |
| Permission-granted first scan | PASS | 51 tracks / 5 albums indexed; `88_scanned_home.png` |
| Distinct embedded artwork | PASS | forest/neon/sunset fixture covers on Home and album detail; `88_scanned_home.png`, `89_album.png` |
| Album artwork fallback across tracks | PASS | Paper Planes has no embedded cover but inherits Low Tide's sunset art; DB keys and `25_album_coastal.png` |
| Play, pause, next, previous | PASS | `25_album_coastal.png`, `26_playing_album.png`, `27_background.png`; media-session states observed |
| Seek | PASS | 50% seek produced position 16.8 s of a 30.041 s track; `48_seek.png` |
| Queue open, select, remove, reorder UI | PASS (select/remove; drag reorder unit-covered) | `46_queue_sheet.png`, `47_queue_switched.png` |
| Shuffle and repeat-all | PASS | both active; repeat-all wrapped from Low Tide back to Paper Planes; `51_repeat_play.png`, `52_state.png` |
| Auto-advance and queue boundaries | PASS | Paper Planes → Low Tide → Paper Planes under repeat-all; `53_equalizer.png`, `54_equalizer.png` |
| Background playback | PASS | media session PLAYING while HOME; `27_background.png` |
| Foreground notification controls | PASS | Previous/Pause/Next actions, artwork, category transport; notification dumps |
| Lock-screen controls and metadata | PASS | `28_lockscreen.png`, `29_shell.png` |
| Force-stop and restore | PASS after fix | failed before `cef0209`; after fix key survived and mini-player restored; `43_restored.png`, `44_restored_playing.png` |
| Equalizer enable and presets | PASS after fix | Rock: +5/+3/−1/+3/+5 dB; `66_eq_rock_fixed.png` |
| Manual equalizer band edit | PASS | +9 dB and preset selection cleared; `67_eq_manual.png` |
| Bass boost / virtualizer | PASS | Bass boost 57%; framework lists Equalizer, Dynamic Bass Boost, Virtualizer; `78_bass_real.png`, `79_bass_effect.png` |
| Sleep timer set, active info, cancel | PASS (expiry not waited) | 'Sleep timer set for 15 minutes'; `81_sleep_set.png`, `82_sleep_active.png`, `83_sleep_cancelled.png`, `100_sleep_after_cancel.png` |
| Lyrics empty state | PASS | `84_lyrics_empty.png` |
| Track information/sample rate | PASS after fix | `91_track_info.png` shows 44.1 kHz |
| Media-button key events | PASS | adb key events toggled play/pause and next/previous via media session |
| Release cold start and restored session | PASS | 658 / 522 / 398 / 404 ms with 51 tracks; `97_release_cold_start.png` |
| Home at 130% font | PASS | no overflow or clipping; `99_font_130.png` |
| Other screens at 130% / display scaling | NOT RUN | — |
| Headset unplug/Bluetooth loss | NOT RUN | protected `AUDIO_BECOMING_NOISY` broadcast rejected for shell; no headset available |
| Incoming call / audio focus loss | NOT RUN | placing a real call on the user device was not appropriate |
| Sleep-timer expiry | NOT RUN | 15-minute minimum was not waited out |
| Gapless audible transition | NOT RUN | subjective audio check not performed |
| Battery/background kill matrix | NOT RUN | requires longer soak and device controls |
| iOS build and runtime | NOT RUN | no macOS/Xcode/iOS device |

### Defects found and fixed during this run

1. Album artwork was attempted from only one track per album and was not
   applied to unchanged rows. Fixed in `f3eec70`; retested visually and in the
   database.
2. Playback restore deleted its saved state because startup speed application
   persisted an empty queue. Fixed in `cef0209`; force-stop restore retested.
3. Equalizer presets selected without updating band gains. Fixed in `7ae1349`;
   real preset levels and manual-edit clearing retested.
4. Android track info lacked sample rate. Fixed in `fd7a351`; retested at
   44.1 kHz after a fresh scan.

### Known issue not fixed

SystemUI logs repeated `ImageLoader FileNotFoundException` for the app-private
`file://` artwork URI used by the media item. Notification/lock-screen artwork
still renders because the bitmap is preloaded by `audio_service`, and no user
visible failure was observed. A future change should expose notification
artwork through a `FileProvider` `content://` URI.

### Still required before release

Real release signing, Bluetooth/headset and call/audio-focus checks, timer
expiry, font/landscape matrix, an iOS build and device run, store assets, and a
final soak test. This run does not establish release readiness.
