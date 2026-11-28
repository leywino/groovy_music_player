import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:groovy_music_player/core/db/groovy_database.dart';
import 'package:groovy_music_player/data/library_repository.dart';

const _enabled = bool.fromEnvironment('BENCHMARK');

/// Repository-level benchmark for large libraries.
///
/// Run with:
/// `flutter test --dart-define=BENCHMARK=true test/performance/library_benchmark_test.dart`
///
/// Results are host measurements on an in-memory database, not device numbers.
void main() {
  test('10k track library baseline', () async {
    final db = GroovyDatabase.memory();
    addTearDown(db.close);
    final library = LibraryRepository(db);

    final insert = Stopwatch()..start();
    await db.batch((b) {
      for (var i = 0; i < 10000; i++) {
        b.insert(
          db.tracks,
          TracksCompanion.insert(
            path: 'file:///music/$i.flac',
            title: 'Track ${i.toString().padLeft(5, '0')}',
            artist: Value('Artist ${i % 400}'),
            album: Value('Album ${i % 900}'),
            albumKey: Value('artist ${i % 400}|album ${i % 900}'),
            albumArtist: Value('Artist ${i % 400}'),
            artistKey: Value('artist ${i % 400}'),
            genre: Value('Genre ${i % 12}'),
            folderPath: Value('/music/artist ${i % 400}'),
            durationMs: const Value(210000),
            dateAdded: Value(1704067200000 + i),
            searchText: Value(
              'track ${i.toString().padLeft(5, '0')} artist ${i % 400} '
              'album ${i % 900}',
            ),
            playCount: Value(i % 50),
          ),
        );
      }
    });
    insert.stop();

    final firstPage = Stopwatch()..start();
    final page = await library.watchTracks(limit: 100).first;
    firstPage.stop();

    final albums = Stopwatch()..start();
    final albumList = await library.watchAlbums().first;
    albums.stop();

    final search = Stopwatch()..start();
    final hits = await library.search('track 09999');
    search.stop();

    final fuzzy = Stopwatch()..start();
    final typoHits = await library.search('trakc');
    fuzzy.stop();

    // ignore: avoid_print
    print(
      'BENCHMARK tracks=10000 insert=${insert.elapsedMilliseconds}ms '
      'first_page=${firstPage.elapsedMilliseconds}ms '
      'albums=${albums.elapsedMilliseconds}ms '
      'search=${search.elapsedMilliseconds}ms '
      'fuzzy=${fuzzy.elapsedMilliseconds}ms',
    );

    expect(page, hasLength(100));
    expect(albumList, isNotEmpty);
    expect(hits.map((t) => t.title), contains('Track 09999'));
    expect(typoHits, isNotEmpty);
  }, skip: !_enabled);
}
