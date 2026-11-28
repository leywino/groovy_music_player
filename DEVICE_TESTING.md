# Device testing

Groovy targets Android and iOS only. Automated checks run on Linux; they cannot
prove media-session, notification, audio-focus or lock-screen behavior.

## Environment status

| Environment | Status |
|---|---|
| Linux host, Flutter 3.50.0 | Analysis, tests, goldens and Android builds run |
| Android emulator | Blocked: emulator SIGSEGVs before Android boots on this host |
| Physical Android device | Not available |
| macOS / Xcode / iOS simulator | Not available |
| Physical iPhone | Not available |

No runtime device verification has been performed. Do not mark notification,
lock-screen, headphone, Bluetooth, interruption or background-audio behavior as
verified until the checks below pass on hardware.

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
