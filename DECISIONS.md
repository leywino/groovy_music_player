# Engineering decisions

Significant choices and their trade-offs. Newest first.

## Playback stack: `just_audio` + `audio_service`

**Decision:** Keep `just_audio` as the decoder/transport and `audio_service` for
media sessions, notifications and lock-screen commands, wrapped behind an
`AudioEngine` interface.

**Alternatives:** `media_kit` (desktop-oriented), `audioplayers` (weaker queue and
session support), fully native players per platform.

**Why:** Mature Android/iOS background support, one queue model, active
maintenance. The interface keeps the domain testable and leaves room to swap the
engine.

**Cost:** iOS gapless depends on the platform player; true crossfade (overlapping
decoders) is not provided by the engine. We expose only what works.

## Database: Drift over raw sqflite/Isar

**Decision:** Drift with typed tables, streams, transactions and migrations.

**Why:** Relational data (tracks, albums, artists, playlists, history) needs joins
and aggregates; reactive streams remove manual refresh plumbing; schema
migrations are first-class; works in unit tests with an in-memory executor.

**Cost:** Code generation (`build_runner`) and a generated `.g.dart` file.

## Media discovery: custom MediaStore bridge

**Decision:** Query `MediaStore.Audio` from Kotlin instead of `on_audio_query`.

**Why:** The package pinned an Android Gradle Plugin generation that blocked the
modern toolchain. The required query is small, and owning it gives control over
scoped-storage URIs, artwork and deletion.

**Cost:** Android-specific code to maintain; verified only by build and unit
tests in this environment.

## Metadata: `audio_metadata_reader`

**Decision:** Use it for reading and writing common tags, with a safe-write
pipeline built in `MetadataWriter`.

**Why:** Pure Dart, no Rust toolchain, supports MP3/FLAC/MP4/Vorbis/APE reading
and common setters. `metadata_god` required cargokit/Rust and was rejected.

**Limitation:** Album-artist writing is only available for Vorbis/APE through the
parser; MP3/MP4 album-artist edits are reported as unsupported rather than
faked. Original files are backed up to a temp copy and restored if validation
fails.

## iOS file access: document picker + sandbox copy

**Decision:** Import audio through `file_picker` and copy into
`Application Support/music`; scan that directory plus app Documents.

**Why:** iOS has no equivalent of a whole-device media scan. Copying gives stable,
durable access and works with the Files app; security-scoped bookmarks were not
needed for this product scope.

**Cost:** Duplicate storage for imported files; users manage imports explicitly.

## Gapless and crossfade

**Decision:** Build one concatenated `just_audio` source for the queue (gapless
between compatible files), and implement crossfade as volume fade transitions.

**Why:** No fake toggle. A true overlapping crossfade requires two players and
platform-specific mixing; it is deferred rather than shipped as an illusion.

## Equalizer: Android `AudioEffect`

**Decision:** Native Equalizer/BassBoost/Virtualizer attached to the just_audio
audio session via a method channel. iOS honestly reports unavailable.

**Why:** Real DSP with no extra dependency. iOS has no public app-level equalizer
API for arbitrary audio.

## State management: Riverpod + `ValueNotifier`

**Decision:** Riverpod for dependency injection and stream-backed library state;
a single `ValueNotifier<PlaybackSnapshot>` for high-frequency playback state.

**Why:** Playback position updates should not rebuild the provider graph. Riverpod
3's `AsyncValue.value` and auto-dispose streams fit the repository layer.

## Offline-only, no account

**Decision:** No network calls, accounts, telemetry or cloud sync.

**Why:** Product requirement and privacy posture. Listening data stays in SQLite
and can be cleared by the user.

## Android and iOS only

**Decision:** Delete web/desktop platform folders and plugins.

**Why:** Unsupported targets were unmaintained and muddied the product. Build,
tests and CI now cover only the two shipping platforms.
