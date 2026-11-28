# Changelog

All notable changes to Groovy. The project was reconstructed in place for 3.0.

## 3.1.0 — Experience overhaul

### Added

- Persistent mini player on songs, albums, artists, genres, folders, playlists,
  album/artist details and track information, with a swipe-up gesture and a
  shared artwork transition into the full-screen player.
- Responsive full-screen player: two-column landscape/tablet layout, swipe on
  artwork to change tracks, unified queue/lyrics/equalizer/sleep/info bar.
- Shared motion, radius and spacing tokens; pressable cards with ink feedback
  and haptics; labelled navigation tabs and accessible player controls.
- Queue opens at the playing track for long queues, highlights the current row
  and asks for confirmation before clearing.
- Clearable recent searches, text-scale-aware search shelves and Play all from
  search results.
- Landscape orientation support with landscape and large-text golden coverage.

### Changed

- Redesigned home header and continue-listening card, unified track rows,
  album/artist cards, library index, queue rows, player controls and settings
  section labels.
- Search field now uses the shared input decoration theme.

### Fixed

- The home insights card opened library management instead of insights.
- The mini player disappeared on every pushed library screen.
- Home shelves repeated the same album cover for consecutive tracks.
- Queue auto-scroll clipped the first row when the sheet opened.
- Search result shelves overflowed at large text scales.

## 3.0.0

### Added

- New Flutter 3.50 / Dart 3.14 foundation targeting Android and iOS only.
- Local library indexing with incremental scans, scan progress/cancellation,
  missing-file tracking and duplicate detection.
- Artwork cache with palette extraction and artwork-derived Now Playing colors.
- Playback service with queue, shuffle, repeat, speed, sleep timer, fades,
  ReplayGain, persistence and history.
- Background playback, media session, notification and lock-screen controls.
- Android MediaStore and audio-effect bridges.
- Drift library schema, repositories, search and smart playlists.
- Full screen set: onboarding, home, library, albums, artists, genres, folders,
  playlists, search, Now Playing, queue, equalizer, track info, metadata editor,
  insights, library management and settings.
- Sora/Inter design system with light/dark/system themes and six accents.
- Metadata editor with atomic tag writes and backup/restore validation.
- Listening insights with daily, artist, album, track and genre breakdowns.
- M3U/M3U8 playlist import and export with path and unique-filename matching.
- Deterministic golden suite: 34 screen, component and state baselines across
  themes, text scaling, compact height and a tablet viewport.
- Monthly listening rhythm for all-time insights.
- Offline lyrics viewer for embedded plain text and LRC, with active-line
  highlighting, auto-follow and tap-to-seek.
- Five-star track ratings from track actions, shown in track information and
  usable by smart playlists.
- 10,000-track library benchmark with measured repository timings.
- Versioned local backup and restore: playlists, favourites, ratings, history,
  queue, named queue sessions, settings and playback statistics export to JSON
  and merge on import without deleting current data.
- Folder index exclusions managed from library management, and album artwork
  fallback from `cover`/`folder`/`albumart`/`front` images on Android and iOS.
- Playlist recovery UI for unavailable tracks, including M3U imports whose
  referenced files are gone.
- Swipe-to-remove queue rows alongside the existing remove controls.
- Named saved queue sessions with availability remapping and restore-position
  preservation.
- Reorderable and hideable Home sections with a dedicated editor and persisted
  ordering.
- Unit, repository, scan, media-session, widget and golden tests (122 tests).
- Documentation, CI workflow and branded launcher/splash assets.

### Fixed

- Release APK builds remove the stale generated plugin registrant first, so a
  preceding debug build cannot leak the dev-only integration-test plugin into
  release compilation.

- Playback history now tracks manual skips, natural completion and five-second
  progress checkpoints without duplicate records.
- Cancelled library scans no longer advance the incremental scan watermark.
- Search typo tolerance now matches common misspellings without false positives.
- Search keeps exact matches when fuzzy fallback finds additional results,
  including tracks outside the fuzzy projection window.
- Responsive layouts no longer overflow on compact phones, large text or
  tablet song lists; album and artist tracks show numbering when paused.
- R8 release builds no longer fail on optional Play Core references.
- Audio focus and the iOS audio session category are configured explicitly
  through `audio_session` during startup.
- Clearing the queue now resets the media session without a stale queue or an
  out-of-range index crash.
- Removing the playing track resumes the next track from its start, and
  removing the final queue entry clears the persisted queue.
- Library access checks now honor the storage permission on Android 12 and
  below, so the first-launch scan is not blocked on older devices.
- iOS quick scans now skip files untouched since the previous scan instead of
  parsing the whole sandbox on every launch.
- Rescans refresh ReplayGain values and lyrics from changed files.
- The artwork Hero transition no longer reuses the Hero wrapper as its own
  flight shuttle.
- Android no longer declares unused network or Bluetooth permissions.
- Android 13+ now requests notification permission during library setup so
  playback controls can appear.
- Album artwork falls back across tracks and applies to unchanged rows on a
  rescan, so an album cover is not lost when the first track has no embedded
  image.
- Applying the saved playback speed at startup no longer clears the persisted
  queue before it can be restored.
- Equalizer presets now display the band gains reported by the Android audio
  framework, and manual band edits clear the preset selection.
- Android track information reports the MediaStore sample rate when available.

### Changed

- Application ID, package name and display name now use `com.leywin.groovy` /
  Groovy.
- Android toolchain: AGP 9.3.1, Gradle 9.5.0, Kotlin 2.4.20, Java 17,
  compileSdk 37, minSdk 24.
- iOS deployment target 15.0 with background audio and file sharing.

### Removed

- Web, Windows, Linux and macOS targets and platform code.
- `on_audio_query`, `metadata_god` and other obsolete or incompatible packages.
- Legacy screens, tests, assets and platform-specific build configuration.

### Known limitations

- Android runtime checks were performed on one physical Android 17 device
  (A015). Bluetooth/headset unplug, call/audio-focus interruption, sleep-timer
  expiry and large-font/landscape combinations remain unverified.
- iOS builds and device behaviour are not verified in this environment.
- Crossfade is a volume fade, not overlapping-decoder crossfade.
- Equalizer is Android-only; iOS reports it as unavailable.
- Some tag fields (notably album artist on MP3/MP4) are not writable by the
  metadata parser and are reported as unsupported.
