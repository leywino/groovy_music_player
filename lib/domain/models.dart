import 'dart:convert';

import '../core/db/groovy_database.dart';

String keyOf(String value) => value.trim().toLowerCase();

String folderKeyOf(String path) {
  final i = path.lastIndexOf(RegExp(r'[/\\]'));
  return i <= 0 ? path : path.substring(0, i);
}

String searchTextFor({
  required String title,
  required String artist,
  required String album,
  required String albumArtist,
  required String genre,
}) => [title, artist, album, albumArtist, genre].join(' ').toLowerCase();

class Track {
  const Track({
    required this.id,
    required this.path,
    required this.filePath,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumArtist,
    required this.albumKey,
    required this.artistKey,
    required this.genre,
    required this.folderPath,
    required this.duration,
    required this.trackNumber,
    required this.discNumber,
    required this.year,
    required this.dateAdded,
    required this.isFavorite,
    required this.rating,
    required this.playCount,
    this.skipCount = 0,
    required this.lastPlayedAt,
    required this.artworkKey,
    required this.bitrate,
    required this.sampleRate,
    required this.channels,
    required this.format,
    required this.sizeBytes,
    required this.mediaStoreId,
    this.lyrics,
    this.replayGainTrack,
    this.replayGainAlbum,
    this.isMissing = false,
  });

  final int id;
  final String path;
  final String filePath;
  final int? mediaStoreId;
  final String title;
  final String artist;
  final String album;
  final String albumArtist;
  final String albumKey;
  final String artistKey;
  final String genre;
  final String folderPath;
  final Duration duration;
  final int trackNumber;
  final int discNumber;
  final int year;
  final DateTime dateAdded;
  final bool isFavorite;
  final int rating;
  final int playCount;
  final int skipCount;
  final DateTime? lastPlayedAt;
  final String? artworkKey;
  final int bitrate;
  final int sampleRate;
  final int channels;
  final String format;
  final int sizeBytes;
  final String? lyrics;
  final double? replayGainTrack;
  final double? replayGainAlbum;
  final bool isMissing;

  factory Track.fromRow(TrackRow r) => Track(
    id: r.id,
    path: r.path,
    filePath: r.filePath,
    mediaStoreId: r.mediaStoreId,
    title: r.title,
    artist: r.artist,
    album: r.album,
    albumArtist: r.albumArtist,
    albumKey: r.albumKey,
    artistKey: r.artistKey,
    genre: r.genre,
    folderPath: r.folderPath,
    duration: Duration(milliseconds: r.durationMs),
    trackNumber: r.trackNumber,
    discNumber: r.discNumber,
    year: r.year,
    dateAdded: DateTime.fromMillisecondsSinceEpoch(r.dateAdded),
    isFavorite: r.isFavorite,
    rating: r.rating,
    playCount: r.playCount,
    skipCount: r.skipCount,
    lastPlayedAt: r.lastPlayedAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(r.lastPlayedAt!),
    artworkKey: r.artworkKey,
    bitrate: r.bitrate,
    sampleRate: r.sampleRate,
    channels: r.channels,
    format: r.format,
    sizeBytes: r.sizeBytes,
    lyrics: r.lyrics,
    replayGainTrack: r.replayGainTrack,
    replayGainAlbum: r.replayGainAlbum,
    isMissing: r.isMissing,
  );

  String get displayAlbum => album.isEmpty ? 'Unknown album' : album;
  String get displayArtist => artist.isEmpty ? 'Unknown artist' : artist;
  String get displayAlbumArtist =>
      albumArtist.isEmpty ? displayArtist : albumArtist;
  String get displayGenre => genre.isEmpty ? 'Uncategorized' : genre;
  bool get hasArtwork => artworkKey != null && artworkKey!.isNotEmpty;

  double? get effectiveReplayGain {
    final value = replayGainTrack ?? replayGainAlbum;
    if (value == null) return null;
    return value.clamp(-24.0, 12.0);
  }
}

class Album {
  const Album({
    required this.key,
    required this.title,
    required this.albumArtist,
    required this.year,
    required this.trackCount,
    required this.duration,
    required this.artworkKey,
  });
  final String key;
  final String title;
  final String albumArtist;
  final int year;
  final int trackCount;
  final Duration duration;
  final String? artworkKey;

  String get displayTitle => title.isEmpty ? 'Unknown album' : title;
}

class Artist {
  const Artist({
    required this.key,
    required this.name,
    required this.albumCount,
    required this.trackCount,
    required this.artworkKey,
  });
  final String key;
  final String name;
  final int albumCount;
  final int trackCount;
  final String? artworkKey;

  String get displayName => name.isEmpty ? 'Unknown artist' : name;
}

class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    required this.description,
    required this.isSmart,
    required this.rules,
    required this.artworkKey,
    required this.trackCount,
    required this.updatedAt,
  });
  final int id;
  final String name;
  final String description;
  final bool isSmart;
  final SmartRules? rules;
  final String? artworkKey;
  final int trackCount;
  final DateTime updatedAt;
}

enum SmartField {
  playCount('Play count'),
  lastPlayed('Last played'),
  dateAdded('Date added'),
  artist('Artist'),
  album('Album'),
  genre('Genre'),
  favorite('Favorite'),
  rating('Rating'),
  title('Title');

  const SmartField(this.label);
  final String label;
}

enum SmartOperator {
  is_('is'),
  contains('contains'),
  atLeast('at least'),
  atMost('at most'),
  inLastDays('in last N days'),
  notInLastDays('not in last N days');

  const SmartOperator(this.label);
  final String label;
}

class SmartRule {
  const SmartRule(this.field, this.operator, this.value);
  final SmartField field;
  final SmartOperator operator;
  final String value;

  Map<String, dynamic> toJson() => {
    'field': field.name,
    'operator': operator.name,
    'value': value,
  };

  factory SmartRule.fromJson(Map<String, dynamic> json) => SmartRule(
    SmartField.values.firstWhere(
      (f) => f.name == json['field'],
      orElse: () => SmartField.title,
    ),
    SmartOperator.values.firstWhere(
      (o) => o.name == json['operator'],
      orElse: () => SmartOperator.contains,
    ),
    '${json['value'] ?? ''}',
  );
}

class SmartRules {
  const SmartRules(this.rules);
  final List<SmartRule> rules;

  static const empty = SmartRules([]);

  String encode() => jsonEncode(rules.map((r) => r.toJson()).toList());

  factory SmartRules.decode(String? raw) {
    if (raw == null || raw.isEmpty) return empty;
    try {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      return SmartRules(list.map(SmartRule.fromJson).toList());
    } catch (_) {
      return empty;
    }
  }
}

enum TrackSort {
  title('Title'),
  artist('Artist'),
  album('Album'),
  dateAdded('Recently added'),
  duration('Duration'),
  playCount('Most played');

  const TrackSort(this.label);
  final String label;
}

enum PlaybackRepeatMode { off, all, one }
