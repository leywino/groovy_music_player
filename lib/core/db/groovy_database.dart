import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'groovy_database.g.dart';

/// Canonical track row. Album and artist entities are derived from this table
/// so the library can never contain orphaned albums or artists.
@DataClassName('TrackRow')
class Tracks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get path => text().unique()();
  TextColumn get filePath => text().withDefault(const Constant(''))();
  IntColumn get mediaStoreId => integer().nullable()();

  TextColumn get title => text()();
  TextColumn get album => text().withDefault(const Constant(''))();
  TextColumn get albumKey => text().withDefault(const Constant(''))();
  TextColumn get albumArtist => text().withDefault(const Constant(''))();
  TextColumn get artist => text().withDefault(const Constant(''))();
  TextColumn get artistKey => text().withDefault(const Constant(''))();
  TextColumn get genre => text().withDefault(const Constant(''))();
  TextColumn get folderKey => text().withDefault(const Constant(''))();
  TextColumn get folderPath => text().withDefault(const Constant(''))();

  IntColumn get trackNumber => integer().withDefault(const Constant(0))();
  IntColumn get discNumber => integer().withDefault(const Constant(0))();
  IntColumn get durationMs => integer().withDefault(const Constant(0))();
  IntColumn get year => integer().withDefault(const Constant(0))();
  IntColumn get bitrate => integer().withDefault(const Constant(0))();
  IntColumn get sampleRate => integer().withDefault(const Constant(0))();
  IntColumn get channels => integer().withDefault(const Constant(0))();
  TextColumn get format => text().withDefault(const Constant(''))();

  IntColumn get sizeBytes => integer().withDefault(const Constant(0))();
  IntColumn get dateAdded => integer().withDefault(const Constant(0))();
  IntColumn get dateModified => integer().withDefault(const Constant(0))();

  /// Content-addressed artwork file name in the artwork cache, if any.
  TextColumn get artworkKey => text().nullable()();
  TextColumn get searchText => text().withDefault(const Constant(''))();

  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  IntColumn get rating => integer().withDefault(const Constant(0))();
  IntColumn get playCount => integer().withDefault(const Constant(0))();
  IntColumn get skipCount => integer().withDefault(const Constant(0))();
  IntColumn get lastPlayedAt => integer().nullable()();
  RealColumn get replayGainTrack => real().nullable()();
  RealColumn get replayGainAlbum => real().nullable()();
  TextColumn get duplicateKey => text().nullable()();
  BoolColumn get isMissing => boolean().withDefault(const Constant(false))();
  TextColumn get lyrics => text().nullable()();
}

@DataClassName('PlaylistRow')
class Playlists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  BoolColumn get isSmart => boolean().withDefault(const Constant(false))();
  TextColumn get rulesJson => text().nullable()();
  TextColumn get artworkKey => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
}

@DataClassName('PlaylistItemRow')
class PlaylistItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get playlistId =>
      integer().references(Playlists, #id, onDelete: KeyAction.cascade)();
  IntColumn get trackId =>
      integer().references(Tracks, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  IntColumn get addedAt => integer()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {playlistId, trackId},
  ];
}

@DataClassName('PlayHistoryRow')
class PlayHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get trackId =>
      integer().references(Tracks, #id, onDelete: KeyAction.cascade)();
  IntColumn get startedAt => integer()();
  IntColumn get msPlayed => integer().withDefault(const Constant(0))();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  BoolColumn get skipped => boolean().withDefault(const Constant(false))();
  TextColumn get sessionId => text().withDefault(const Constant(''))();
}

@DataClassName('AppMetaRow')
class AppMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Tracks, Playlists, PlaylistItems, PlayHistory, AppMeta])
class GroovyDatabase extends _$GroovyDatabase {
  GroovyDatabase(super.executor);
  GroovyDatabase.memory() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 1;

  static Future<GroovyDatabase> open() async {
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, 'groovy.db'));
    return GroovyDatabase(_openConnection(file));
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX idx_tracks_album ON tracks(album_key)',
      );
      await customStatement(
        'CREATE INDEX idx_tracks_artist ON tracks(artist_key)',
      );
      await customStatement('CREATE INDEX idx_tracks_genre ON tracks(genre)');
      await customStatement(
        'CREATE INDEX idx_tracks_folder ON tracks(folder_key)',
      );
      await customStatement(
        'CREATE INDEX idx_tracks_added ON tracks(date_added)',
      );
      await customStatement(
        'CREATE INDEX idx_tracks_played ON tracks(last_played_at)',
      );
      await customStatement(
        'CREATE INDEX idx_history_time ON play_history(started_at)',
      );
      await customStatement(
        'CREATE INDEX idx_history_track ON play_history(track_id)',
      );
      await customStatement(
        'CREATE INDEX idx_playlist_items ON playlist_items(playlist_id, position)',
      );
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA journal_mode = WAL');
    },
  );
}

QueryExecutor _openConnection(File file) {
  return NativeDatabase.createInBackground(file);
}
