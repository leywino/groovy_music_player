import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/core/settings/settings.dart';
import 'package:groovy_music_player/data/backup_service.dart';

import 'helpers/app_harness.dart';

void main() {
  test(
    'exports and restores playlists, stats, history, settings and queue',
    () async {
      final harness = await TestHarness.create();
      addTearDown(harness.dispose);
      final first = await harness.seedTrack(
        title: 'Aurora',
        artist: 'Nova',
        album: 'Night',
      );
      final second = await harness.seedTrack(
        title: 'Comet',
        artist: 'Nova',
        album: 'Night',
      );
      final services = harness.services;
      await services.library.setFavorite(first, true);
      await services.library.setRating(first, 5);
      final historyId = await services.history.recordStart(first, 'session');
      await services.history.updateProgress(historyId, 60000);
      await services.history.finish(
        historyId,
        msPlayed: 60000,
        completed: true,
        skipped: false,
      );
      final playlist = await services.playlists.create(
        name: 'Night drive',
        description: 'Late listens',
      );
      await services.playlists.addTracks(playlist, [first, second]);
      final queueTracks = await services.library.byIds([first, second]);
      await services.playback.setQueue(queueTracks, autoPlay: false);
      await services.queueSessions.save(
        name: 'Night route',
        tracks: queueTracks,
        index: 1,
        positionMs: 20000,
      );
      await services.settings.setTheme(ThemePreference.light);
      await services.settings.restore(
        services.settings.value.copyWith(hasOnboarded: true),
      );

      final backup = await services.backup.exportJson();
      final decoded = jsonDecode(backup) as Map<String, Object?>;
      expect(decoded['app'], 'groovy');
      expect(decoded['version'], BackupService.schemaVersion);

      // Wipe the mutable user state, then restore it.
      await services.library.setFavorite(first, false);
      await services.library.setRating(first, 0);
      await services.history.clearAll();
      await services.playlists.delete(playlist);
      await services.playback.clearQueue();
      for (final session in await services.queueSessions.list()) {
        await services.queueSessions.delete(session.id);
      }
      await services.library.setRating(second, 2);
      await services.settings.setTheme(ThemePreference.system);

      final report = await services.backup.restoreJson(backup);
      expect(report.tracksUpdated, 2);
      expect(report.playlistsAdded, 1);
      expect(report.historyAdded, 1);
      expect(report.queueRestored, isTrue);
      expect(report.queuesAdded, 1);

      final tracks = await services.library.byIds([first, second]);
      final aurora = tracks.firstWhere((t) => t.id == first);
      expect(aurora.isFavorite, isTrue);
      expect(aurora.rating, 5);
      expect(aurora.playCount, 1);
      expect(tracks.firstWhere((t) => t.id == second).rating, 0);

      final playlists = await services.playlists.watchPlaylists().first;
      final restored = playlists.single;
      expect(restored.name, 'Night drive');
      expect(restored.description, 'Late listens');
      expect(await services.playlists.tracks(restored.id), hasLength(2));

      final history = await services.history.watchSummary().first;
      expect(history.plays, 1);
      expect(services.playback.queue, hasLength(2));
      expect(services.settings.value.theme, ThemePreference.light);

      final sessions = await services.queueSessions.list();
      expect(sessions, hasLength(1));
      expect(sessions.single.name, 'Night route');
      expect(sessions.single.paths, hasLength(2));
      expect(sessions.single.index, 1);
      expect(sessions.single.positionMs, 20000);
    },
  );

  test('reimports history without duplicating entries', () async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    final track = await harness.seedTrack(title: 'Aurora');
    final historyId = await harness.services.history.recordStart(
      track,
      'session',
    );
    await harness.services.history.finish(
      historyId,
      msPlayed: 1000,
      completed: false,
      skipped: true,
    );
    final backup = await harness.services.backup.exportJson();

    final first = await harness.services.backup.restoreJson(
      backup,
      restoreQueue: false,
    );
    final second = await harness.services.backup.restoreJson(
      backup,
      restoreQueue: false,
    );
    expect(first.historyAdded, 0);
    expect(first.historySkipped, 1);
    expect(second.historySkipped, 1);
    expect((await harness.services.history.watchSummary().first).plays, 1);
  });

  test('restores a renamed copy instead of replacing a playlist', () async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    final track = await harness.seedTrack(title: 'Aurora');
    final id = await harness.services.playlists.create(name: 'Mix');
    await harness.services.playlists.addTracks(id, [track]);
    final backup = await harness.services.backup.exportJson();

    final report = await harness.services.backup.restoreJson(
      backup,
      restoreQueue: false,
    );
    expect(report.playlistsAdded, 1);
    final playlists = await harness.services.playlists.watchPlaylists().first;
    expect(
      playlists.map((p) => p.name),
      containsAll(['Mix', 'Mix (restored 2)']),
    );
  });

  test('rejects invalid and unsupported backups', () async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    await expectLater(
      harness.services.backup.restoreJson('not json'),
      throwsA(isA<BackupFormatException>()),
    );
    await expectLater(
      harness.services.backup.restoreJson(
        jsonEncode({'app': 'other', 'version': 1}),
      ),
      throwsA(isA<BackupFormatException>()),
    );
    await expectLater(
      harness.services.backup.restoreJson(
        jsonEncode({'app': 'groovy', 'version': 99}),
      ),
      throwsA(isA<BackupFormatException>()),
    );
  });

  test('malformed records are skipped without aborting the restore', () async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    final track = await harness.seedTrack(title: 'Aurora', artist: 'Nova');
    await harness.services.library.setFavorite(track, true);
    final backup = jsonDecode(
      await harness.services.backup.exportJson(),
    ) as Map<String, Object?>;

    final tracks = backup['tracks'] as List<Object?>;
    final entry = tracks.single as Map<String, Object?>;
    entry['favorite'] = 'yes';
    entry['rating'] = 'five';
    entry['playCount'] = 'many';
    entry['lastPlayedAt'] = 'yesterday';
    backup['history'] = [
      {'path': '/music/aurora.flac', 'startedAt': 'never'},
    ];
    backup['playlists'] = [
      {
        'name': 42,
        'tracks': [1, 2],
      },
    ];
    backup['queues'] = [
      {'id': 1, 'name': null, 'paths': 'not-a-list'},
    ];
    backup['settings'] = {'theme': 'nonsense', 'accent': []};

    // Wipe the stat, then restore the corrupt record. It must reset to defaults
    // and leave the rest of the library intact instead of throwing.
    await harness.services.library.setFavorite(track, false);
    final report = await harness.services.backup.restoreJson(
      jsonEncode(backup),
      restoreQueue: false,
    );
    expect(report.tracksUpdated, 1);
    final restored = (await harness.services.library.byIds([track])).single;
    expect(restored.isFavorite, isFalse);
    expect(restored.rating, 0);
    expect(restored.playCount, 0);
    expect(restored.lastPlayedAt, isNull);
    expect(await harness.services.playlists.watchPlaylists().first, isEmpty);
  });

  test('a failed track-stat restore rolls back every track', () async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    final first = await harness.seedTrack(title: 'Aurora', artist: 'Nova');
    final second = await harness.seedTrack(title: 'Comet', artist: 'Nova');
    final backup = await harness.services.backup.exportJson();
    await harness.services.library.setFavorite(first, true);
    await harness.services.library.setFavorite(second, true);

    await harness.db.customStatement(
      "CREATE TRIGGER fail_comet BEFORE UPDATE ON tracks "
      "WHEN OLD.title = 'Comet' BEGIN SELECT RAISE(ABORT, 'boom'); END",
    );
    await expectLater(
      harness.services.backup.restoreJson(backup, restoreQueue: false),
      throwsA(anything),
    );
    await harness.db.customStatement('DROP TRIGGER fail_comet');

    // Aurora was written first inside the transaction, but must be rolled back
    // together with the failed Comet update.
    final tracks = await harness.services.library.byIds([first, second]);
    expect(tracks.every((track) => track.isFavorite), isTrue);
  });

  test('settings round-trip preserves onboarding', () async {
    final harness = await TestHarness.create();
    addTearDown(harness.dispose);
    final settings = harness.services.settings;
    await settings.setAccent(3);
    await settings.setArtworkStyle(ArtworkStyle.circle);
    await settings.setFadeTransitions(false);
    final json = settings.value.toJson();
    final restored = AppSettings.fromJson(json);
    expect(restored.accentIndex, 3);
    expect(restored.artworkStyle, ArtworkStyle.circle);
    expect(restored.fadeTransitions, isFalse);
    await settings.restore(restored.copyWith(hasOnboarded: false));
    expect(settings.value.hasOnboarded, isTrue);
  });
}
