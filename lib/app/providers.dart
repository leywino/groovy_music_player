import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/library_repository.dart';
import '../data/playlist_repository.dart';
import '../domain/models.dart';
import 'app_services.dart';

final servicesProvider = Provider<AppServices>(
  (ref) => throw StateError('AppServices must be overridden in ProviderScope'),
);

final settingsProvider = Provider(
  (ref) => ref.watch(servicesProvider).settings,
);

final playbackProvider = Provider(
  (ref) => ref.watch(servicesProvider).playback,
);

final scanControllerProvider = Provider(
  (ref) => ref.watch(servicesProvider).scan,
);

final libraryRepositoryProvider = Provider<LibraryRepository>(
  (ref) => ref.watch(servicesProvider).library,
);

final playlistRepositoryProvider = Provider<PlaylistRepository>(
  (ref) => ref.watch(servicesProvider).playlists,
);

final tracksProvider = StreamProvider<List<Track>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchTracks(),
);

final albumsProvider = StreamProvider<List<Album>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchAlbums(),
);

final artistsProvider = StreamProvider<List<Artist>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchArtists(),
);

final favoriteTracksProvider = StreamProvider<List<Track>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchFavoriteTracks(),
);

final recentlyAddedProvider = StreamProvider<List<Track>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchRecentlyAdded(),
);

final recentlyPlayedProvider = StreamProvider<List<Track>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchRecentlyPlayed(),
);

final mostPlayedProvider = StreamProvider<List<Track>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchMostPlayed(),
);

final playlistsProvider = StreamProvider<List<Playlist>>(
  (ref) => ref.watch(playlistRepositoryProvider).watchPlaylists(),
);

final trackCountProvider = StreamProvider<int>(
  (ref) => ref.watch(libraryRepositoryProvider).watchTrackCount(),
);
