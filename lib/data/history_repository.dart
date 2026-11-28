import 'package:drift/drift.dart';

import '../core/db/groovy_database.dart';

class ListeningSummary {
  const ListeningSummary({
    required this.totalTime,
    required this.plays,
    required this.uniqueTracks,
  });
  final Duration totalTime;
  final int plays;
  final int uniqueTracks;
}

class DayPoint {
  const DayPoint(this.day, this.duration);
  final DateTime day;
  final Duration duration;
}

class RankedItem {
  const RankedItem({
    required this.name,
    required this.subtitle,
    required this.plays,
    required this.duration,
    this.artworkKey,
    this.key,
  });
  final String name;
  final String subtitle;
  final int plays;
  final Duration duration;
  final String? artworkKey;
  final String? key;
}

class GenreSlice {
  const GenreSlice(this.name, this.plays, this.duration);
  final String name;
  final int plays;
  final Duration duration;
}

class HistoryRepository {
  HistoryRepository(this._db);
  final GroovyDatabase _db;

  Future<int> recordStart(int trackId, String sessionId) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await _db
        .into(_db.playHistory)
        .insert(
          PlayHistoryCompanion.insert(
            trackId: trackId,
            startedAt: now,
            sessionId: Value(sessionId),
          ),
        );
    await _db.customUpdate(
      'UPDATE tracks SET play_count = play_count + 1, last_played_at = ? WHERE id = ?',
      variables: [Variable<int>(now), Variable<int>(trackId)],
      updates: {_db.tracks},
    );
    return id;
  }

  Future<void> updateProgress(int historyId, int msPlayed) async {
    await (_db.update(_db.playHistory)..where((h) => h.id.equals(historyId)))
        .write(PlayHistoryCompanion(msPlayed: Value(msPlayed)));
  }

  Future<void> finish(
    int historyId, {
    required int msPlayed,
    required bool completed,
    required bool skipped,
    int? trackId,
  }) async {
    await (_db.update(
      _db.playHistory,
    )..where((h) => h.id.equals(historyId))).write(
      PlayHistoryCompanion(
        msPlayed: Value(msPlayed),
        completed: Value(completed),
        skipped: Value(skipped),
      ),
    );
    if (skipped && trackId != null) {
      await _db.customUpdate(
        'UPDATE tracks SET skip_count = skip_count + 1 WHERE id = ?',
        variables: [Variable<int>(trackId)],
        updates: {_db.tracks},
      );
    }
  }

  Stream<ListeningSummary> watchSummary({DateTime? since}) {
    final where = since == null
        ? ''
        : 'WHERE h.started_at >= ${since.millisecondsSinceEpoch}';
    return _db
        .customSelect(
          '''
          SELECT COALESCE(SUM(h.ms_played), 0) AS total,
                 COUNT(*) AS plays,
                 COUNT(DISTINCT h.track_id) AS unique_tracks
          FROM play_history h $where
          ''',
          readsFrom: {_db.playHistory},
        )
        .watchSingle()
        .map(
          (row) => ListeningSummary(
            totalTime: Duration(milliseconds: row.read<int>('total')),
            plays: row.read<int>('plays'),
            uniqueTracks: row.read<int>('unique_tracks'),
          ),
        );
  }

  Future<List<DayPoint>> dailyListening({int days = 30}) async {
    final start = DateTime.now().subtract(Duration(days: days - 1));
    final startDay = DateTime(start.year, start.month, start.day);
    final rows = await _db
        .customSelect(
          '''
      SELECT date(started_at / 1000, 'unixepoch', 'localtime') AS day,
             COALESCE(SUM(ms_played), 0) AS total
      FROM play_history
      WHERE started_at >= ?
      GROUP BY day ORDER BY day
      ''',
          variables: [Variable<int>(startDay.millisecondsSinceEpoch)],
        )
        .get();
    final byDay = <String, int>{
      for (final row in rows) row.read<String>('day'): row.read<int>('total'),
    };
    return [
      for (var i = 0; i < days; i++)
        () {
          final day = startDay.add(Duration(days: i));
          final key =
              '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
          return DayPoint(day, Duration(milliseconds: byDay[key] ?? 0));
        }(),
    ];
  }

  /// Monthly totals ending at the most recent play, best for all-time views.
  Future<List<DayPoint>> monthlyListening({int months = 12}) async {
    final rows = await _db
        .customSelect(
          '''
      SELECT strftime('%Y-%m', started_at / 1000, 'unixepoch', 'localtime') AS month,
             COALESCE(SUM(ms_played), 0) AS total
      FROM play_history
      GROUP BY month
      ORDER BY month DESC
      LIMIT ?
      ''',
          variables: [Variable<int>(months)],
        )
        .get();
    if (rows.isEmpty) return const [];
    final byMonth = <String, int>{
      for (final row in rows) row.read<String>('month'): row.read<int>('total'),
    };
    final latest = rows.first.read<String>('month').split('-');
    final latestMonths = int.parse(latest[0]) * 12 + int.parse(latest[1]) - 1;
    return [
      for (var i = months - 1; i >= 0; i--)
        () {
          final index = latestMonths - i;
          final year = index ~/ 12;
          final month = index % 12 + 1;
          final key =
              '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
          return DayPoint(
            DateTime(year, month),
            Duration(milliseconds: byMonth[key] ?? 0),
          );
        }(),
    ];
  }

  Future<List<RankedItem>> topArtists({int days = 30, int limit = 10}) async {
    final cutoff = DateTime.now()
        .subtract(Duration(days: days))
        .millisecondsSinceEpoch;
    final rows = await _db
        .customSelect(
          '''
      SELECT t.artist AS name, COUNT(*) AS plays,
             COALESCE(SUM(h.ms_played), 0) AS total, MAX(t.artwork_key) AS art,
             t.artist_key AS key
      FROM play_history h JOIN tracks t ON t.id = h.track_id
      WHERE h.started_at >= ? AND t.artist != ''
      GROUP BY t.artist_key ORDER BY plays DESC LIMIT ?
      ''',
          variables: [Variable<int>(cutoff), Variable<int>(limit)],
        )
        .get();
    return rows
        .map(
          (r) => RankedItem(
            name: r.read<String>('name'),
            subtitle: 'Artist',
            plays: r.read<int>('plays'),
            duration: Duration(milliseconds: r.read<int>('total')),
            artworkKey: r.readNullable<String>('art'),
            key: r.readNullable<String>('key'),
          ),
        )
        .toList();
  }

  Future<List<RankedItem>> topAlbums({int days = 30, int limit = 10}) async {
    final cutoff = DateTime.now()
        .subtract(Duration(days: days))
        .millisecondsSinceEpoch;
    final rows = await _db
        .customSelect(
          '''
      SELECT t.album AS name, t.album_artist AS artist, COUNT(*) AS plays,
             COALESCE(SUM(h.ms_played), 0) AS total, MAX(t.artwork_key) AS art,
             t.album_key AS key
      FROM play_history h JOIN tracks t ON t.id = h.track_id
      WHERE h.started_at >= ? AND t.album != ''
      GROUP BY t.album_key ORDER BY plays DESC LIMIT ?
      ''',
          variables: [Variable<int>(cutoff), Variable<int>(limit)],
        )
        .get();
    return rows
        .map(
          (r) => RankedItem(
            name: r.read<String>('name'),
            subtitle: r.read<String>('artist'),
            plays: r.read<int>('plays'),
            duration: Duration(milliseconds: r.read<int>('total')),
            artworkKey: r.readNullable<String>('art'),
            key: r.readNullable<String>('key'),
          ),
        )
        .toList();
  }

  Future<List<RankedItem>> topTracks({int days = 30, int limit = 10}) async {
    final cutoff = DateTime.now()
        .subtract(Duration(days: days))
        .millisecondsSinceEpoch;
    final rows = await _db
        .customSelect(
          '''
      SELECT t.title AS name, t.artist AS artist, t.id AS track_id,
             COUNT(*) AS plays, COALESCE(SUM(h.ms_played), 0) AS total,
             MAX(t.artwork_key) AS art
      FROM play_history h JOIN tracks t ON t.id = h.track_id
      WHERE h.started_at >= ?
      GROUP BY t.id ORDER BY plays DESC LIMIT ?
      ''',
          variables: [Variable<int>(cutoff), Variable<int>(limit)],
        )
        .get();
    return rows
        .map(
          (r) => RankedItem(
            name: r.read<String>('name'),
            subtitle: r.read<String>('artist'),
            plays: r.read<int>('plays'),
            duration: Duration(milliseconds: r.read<int>('total')),
            artworkKey: r.readNullable<String>('art'),
            key: '${r.read<int>('track_id')}',
          ),
        )
        .toList();
  }

  Future<List<GenreSlice>> genreDistribution({int days = 30}) async {
    final cutoff = DateTime.now()
        .subtract(Duration(days: days))
        .millisecondsSinceEpoch;
    final rows = await _db
        .customSelect(
          '''
      SELECT t.genre AS genre, COUNT(*) AS plays,
             COALESCE(SUM(h.ms_played), 0) AS total
      FROM play_history h JOIN tracks t ON t.id = h.track_id
      WHERE h.started_at >= ? AND t.genre != ''
      GROUP BY t.genre ORDER BY plays DESC LIMIT 8
      ''',
          variables: [Variable<int>(cutoff)],
        )
        .get();
    return rows
        .map(
          (r) => GenreSlice(
            r.read<String>('genre'),
            r.read<int>('plays'),
            Duration(milliseconds: r.read<int>('total')),
          ),
        )
        .toList();
  }

  Future<List<int>> hourlyPattern({int days = 30}) async {
    final cutoff = DateTime.now()
        .subtract(Duration(days: days))
        .millisecondsSinceEpoch;
    final rows = await _db
        .customSelect(
          '''
      SELECT CAST(strftime('%H', started_at / 1000, 'unixepoch', 'localtime') AS INTEGER) AS hour,
             COALESCE(SUM(ms_played), 0) AS total
      FROM play_history WHERE started_at >= ?
      GROUP BY hour
      ''',
          variables: [Variable<int>(cutoff)],
        )
        .get();
    final result = List<int>.filled(24, 0);
    for (final row in rows) {
      final hour = row.read<int>('hour');
      if (hour >= 0 && hour < 24) result[hour] = row.read<int>('total');
    }
    return result;
  }

  Future<void> clearAll() async {
    await _db.delete(_db.playHistory).go();
    await _db
        .update(_db.tracks)
        .write(
          const TracksCompanion(
            playCount: Value(0),
            skipCount: Value(0),
            lastPlayedAt: Value(null),
          ),
        );
  }
}
