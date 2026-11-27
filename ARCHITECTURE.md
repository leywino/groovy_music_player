# Architecture — Groovy 3.x

Groovy is a local-first Flutter application for Android and iOS. There is no
account, no server and no streaming dependency. The library database is the
source of truth; audio files remain on the device.

## Layers

```mermaid
flowchart TB
  subgraph Presentation
    Shell[App shell + mini player]
    Screens[Feature screens]
    Widgets[Design system widgets]
  end

  subgraph Application
    Providers[Riverpod providers]
    Settings[SettingsController]
    ScanCtl[ScanController]
    Services[AppServices]
  end

  subgraph Domain
    Models[Track / Album / Artist / Playlist / SmartRules]
    Utils[Fuzzy search, formatting, palette]
  end

  subgraph Data
    Library[LibraryRepository]
    Playlists[PlaylistRepository]
    History[HistoryRepository]
    Metadata[MetadataWriter]
    Scan[ScanService]
    DB[(Drift / SQLite)]
    Art[(ArtworkStore)]
  end

  subgraph Playback
    Service[PlaybackService]
    Engine[AudioEngine → just_audio]
    Handler[GroovyAudioHandler → audio_service]
    EQ[EqualizerController]
  end

  subgraph Platform
    Android[MediaStore + audio effects + media session]
    IOS[Documents + AVAudioSession + Now Playing]
  end

  Screens --> Providers --> Services
  Providers --> Library
  Providers --> Playlists
  Providers --> History
  Providers --> Service
  Library --> DB
  Playlists --> DB
  History --> DB
  Scan --> DB
  Scan --> Art
  Scan --> Platform
  Metadata --> Platform
  Service --> Engine
  Service --> Handler
  Service --> EQ
  EQ --> Android
  Service --> Models
  Handler --> Platform
```

Dependency direction is inward: features depend on repositories and the playback
service; repositories depend on Drift and domain models; domain has no Flutter or
package dependencies beyond pure Dart.

## Composition root

`AppServices.bootstrap()` in `lib/app/app_services.dart` wires the graph:

1. Shared preferences and `SettingsController`.
2. `GroovyDatabase` (Drift, WAL, foreign keys).
3. `ArtworkStore` in application support.
4. Platform `MediaSource` (Android MediaStore bridge or iOS directory source).
5. Repositories, `ScanService`, `ScanController`.
6. `PlaybackService` with `JustAudioEngine`, persistence and history adapters.
7. `AudioService.init` with `GroovyAudioHandler`.
8. `EqualizerController`, attached to the Android audio session when available.

The resulting graph is exposed through `servicesProvider`; widget tests override
it with a platform-free harness.

## Playback

```mermaid
sequenceDiagram
  participant UI
  participant PlaybackService
  participant AudioEngine
  participant Handler
  participant OS

  UI->>PlaybackService: playTrack / setQueue
  PlaybackService->>AudioEngine: load(uris, index, position)
  AudioEngine-->>PlaybackService: position / duration / processing
  PlaybackService-->>UI: ValueNotifier<PlaybackSnapshot>
  PlaybackService->>Handler: publish MediaItem + PlaybackState
  Handler->>OS: media notification / lock screen / Now Playing
  OS->>Handler: play, pause, skip, seek
  Handler->>PlaybackService: delegate command
```

Design points:

- `PlaybackService` owns queue, shuffle order, repeat mode, speed, sleep timer,
  fade transitions, ReplayGain gain and history lifecycle.
- `AudioEngine` isolates `just_audio`; a fake implementation drives unit tests.
- The queue is persisted to preferences as track IDs + index + position and
  restored on startup after the library is available.
- A single concatenated audio source provides gapless transitions between queue
  items; no fake "gapless" toggle is exposed.
- Crossfade is implemented as short volume fades on play/pause and track change,
  not as overlapping decoders. The UI labels it "fade transitions".
- History records are created on real playback start, updated periodically and
  closed as completed or skipped. Repeat-one/repeat-all starts a new history row.
- Equalizer, bass boost and virtualizer are Android `AudioEffect` APIs attached
  to the just_audio session. iOS reports the feature as unavailable.
- Media sessions: `audio_service` publishes the queue and controls; Android uses
  a foreground `mediaPlayback` service, iOS uses the audio background mode and
  remote command center.

## Library indexing

```mermaid
flowchart LR
  Permission --> Discover
  Discover -->|incremental sinceMs| Compare
  Discover -->|full| Compare
  Compare -->|new/changed| Parse[Parse tags in isolates]
  Parse --> Artwork[Extract artwork]
  Artwork --> Write[DB transaction]
  Compare -->|unseen on full scan| Missing[Mark isMissing]
  Write --> Notify[Drift streams update UI]
  Missing --> Notify
```

- Android discovery uses a `MediaStore` query through `groovy/media`; the playable
  URI is `content://` while `filePath` is retained for writes.
- iOS scans app Documents and `Application Support/music`. Files imported through
  the document picker are copied into the app sandbox, which is required for
  durable access.
- Metadata parsing runs in short-lived isolates in batches, keeping the UI
  isolate responsive.
- Full scans mark unseen rows `isMissing` instead of deleting them, preserving
  favorites, play counts and playlist membership. Reappearing files are restored.
  Users can purge missing rows explicitly.
- Incremental scans use `dateModified` + size and never mark unseen rows missing.
- Artwork is cached by album key; pruning happens only after a full scan.
- Scans can be cancelled between discovery and persistence phases.

## Persistence

Drift database (`lib/core/db/groovy_database.dart`), schema version 1:

| Table | Purpose |
| --- | --- |
| `tracks` | canonical metadata, file paths, artwork key, favorites, counters, missing flag |
| `playlists` | static and smart playlists, rules JSON, artwork |
| `playlist_items` | ordered membership, cascade on playlist/track delete |
| `play_history` | per-play rows with progress/completion/skip and session ID |
| `app_meta` | scan timestamps and small key/value state |

Indexes cover track/album/artist/genre/folder keys, favorites, play counts and
history timestamps. Large lists are exposed as Drift `Stream`s; screens never
load the full library into memory.

## Search

`LibraryRepository.search` runs indexed `LIKE` token queries first, then a bounded
fuzzy pass over a projection (max 5,000 rows) using Levenshtein distance. Results
are grouped by artists, albums and tracks in the UI. Debounce is 180 ms; recent
searches are stored locally.

## Design system

- Sora for display type, Inter for body.
- Ink/paper bases plus six accent identities; Material 3 color schemes.
- `AppSpacing`, `AppMotion` tokens.
- Artwork component with deterministic fallback gradients, palette extraction and
  Hero transitions.
- Reduced-motion setting maps to `MediaQuery.disableAnimations`.
- Portrait-first phone layout with adaptive grids; no unsupported platform code.

## Platform integration

### Android

- `MainActivity : AudioServiceActivity` registers two method channels:
  - `groovy/media`: MediaStore audio query, artwork (thumbnail/embedded), delete.
  - `groovy/audio_effects`: equalizer/bass boost/virtualizer lifecycle.
- Manifest declares media read permission, foreground media playback service,
  wake lock, notifications and Bluetooth connect.
- Release builds enable R8 and use a `key.properties` signing config when present;
  otherwise they fall back to debug signing for local verification.

### iOS

- Deployment target 15.0, Swift 5.0, audio background mode enabled.
- File sharing and open-in-place enabled so users can add music via Files.
- `audio_session` configures playback category and interruption handling;
  `audio_service` drives Now Playing and remote commands.
- No Podfile: Flutter 3.50 uses Swift Package Manager for plugin integration.

## Error handling

- `main.dart` installs Flutter and platform error handlers and renders a bootstrap
  failure screen with the error.
- Repository and scan failures surface as typed results/stream errors and UI
  empty/error states; scans report progress and cancellation.
- Metadata writes use a temporary backup, read-back validation and restore on
  failure. Unsupported tag fields are reported rather than silently dropped.
- Playback engine errors are stored in `PlaybackSnapshot.error` and shown in the
  player; the service keeps the queue intact.
