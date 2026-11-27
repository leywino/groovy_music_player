import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/core/utils/format.dart';
import 'package:groovy_music_player/core/utils/fuzzy.dart';
import 'package:groovy_music_player/domain/models.dart';

void main() {
  group('formatDuration', () {
    test('formats minutes and hours', () {
      expect(formatDuration(const Duration(seconds: 65)), '1:05');
      expect(
        formatDuration(const Duration(hours: 2, minutes: 3, seconds: 4)),
        '2:03:04',
      );
      expect(
        formatDuration(const Duration(minutes: 3), hours: true),
        '0:03:00',
      );
    });

    test('formats totals, counts and bytes', () {
      expect(formatTotalDuration(const Duration(minutes: 75)), '1 hr 15 min');
      expect(formatTotalDuration(const Duration(minutes: 8)), '8 min');
      expect(formatCount(999), '999');
      expect(formatCount(1500), '1.5K');
      expect(formatCount(12000), '12K');
      expect(formatCount(2500000), '2.5M');
      expect(formatBytes(512), '512 B');
      expect(formatBytes(2048), '2.0 KB');
      expect(formatBytes(5 * 1024 * 1024), '5.0 MB');
    });
  });

  group('fuzzy matching', () {
    test('scores exact, prefix, substring and token matches', () {
      expect(fuzzyScore('nova', 'Nova'), 1);
      expect(fuzzyScore('nov', 'Nova'), 0.95);
      expect(fuzzyScore('ova', 'Nova'), 0.85);
      expect(fuzzyScore('artist', 'The Artist Collective'), 0.85);
      expect(fuzzyScore('collective', 'The Artist Collective'), 0.85);
      expect(fuzzyScore('the', 'The Artist Collective'), 0.95);
    });

    test('tolerates small typos in long words', () {
      expect(fuzzyScore('midnite', 'Midnight City'), greaterThan(0.25));
      expect(fuzzyScore('beetles', 'The Beatles'), greaterThan(0.25));
    });

    test('rejects unrelated terms and empty queries', () {
      expect(fuzzyScore('', 'Nova'), 0);
      expect(fuzzyScore('zzzzzz', 'Midnight City'), 0);
    });

    test('levenshtein respects its bound', () {
      expect(levenshtein('kitten', 'sitting'), -1);
      expect(levenshtein('kitten', 'sitting', maxDistance: 3), 3);
      expect(levenshtein('kitten', 'sitting', maxDistance: 2), -1);
      expect(levenshtein('abc', 'abc'), 0);
    });
  });

  group('smart rules', () {
    test('round-trips through JSON and ignores invalid input', () {
      const rules = SmartRules([
        SmartRule(SmartField.genre, SmartOperator.is_, 'Jazz'),
        SmartRule(SmartField.playCount, SmartOperator.atLeast, '5'),
      ]);
      final decoded = SmartRules.decode(rules.encode());
      expect(decoded.rules, hasLength(2));
      expect(decoded.rules.first.field, SmartField.genre);
      expect(decoded.rules.last.operator, SmartOperator.atLeast);
      expect(SmartRules.decode('not json').rules, isEmpty);
      expect(SmartRules.decode(null).rules, isEmpty);
    });
  });

  group('Track model', () {
    test('clamps replay gain and exposes display fallbacks', () {
      final track = Track(
        id: 1,
        path: 'a',
        filePath: 'a',
        title: 'A',
        artist: '',
        album: '',
        albumArtist: '',
        albumKey: '',
        artistKey: '',
        genre: '',
        folderPath: '',
        duration: Duration.zero,
        trackNumber: 0,
        discNumber: 0,
        year: 0,
        dateAdded: DateTime(2024),
        isFavorite: false,
        rating: 0,
        playCount: 0,
        lastPlayedAt: null,
        artworkKey: null,
        bitrate: 0,
        sampleRate: 0,
        channels: 0,
        format: '',
        sizeBytes: 0,
        mediaStoreId: null,
        replayGainTrack: 40,
      );
      expect(track.effectiveReplayGain, 12.0);
      expect(track.displayArtist, 'Unknown artist');
      expect(track.displayAlbum, 'Unknown album');
      expect(track.hasArtwork, isFalse);
    });
  });
}
