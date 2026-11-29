import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../domain/models.dart';
import '../library/album_detail_screen.dart';
import '../library/artist_detail_screen.dart';
import '../player/track_actions.dart';

enum SearchFilter { all, songs, albums, artists }

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  String _query = '';
  SearchFilter _filter = SearchFilter.all;
  List<Track> _songs = const [];
  bool _searching = false;
  List<String> _history = const [];

  @override
  void initState() {
    super.initState();
    _history = _loadHistory();
  }

  List<String> _loadHistory() {
    final raw = ref.read(servicesProvider).prefs.getString('search.history');
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List).cast<String>();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveHistory(String query) async {
    final next = [query, ..._history.where((q) => q != query)].take(8).toList();
    setState(() => _history = next);
    await ref
        .read(servicesProvider)
        .prefs
        .setString('search.history', jsonEncode(next));
  }

  void _onChanged(String value) {
    setState(() => _query = value.trim());
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      setState(() => _songs = const []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 180), () async {
      setState(() => _searching = true);
      final results = await ref
          .read(libraryRepositoryProvider)
          .search(value.trim());
      if (mounted) {
        setState(() {
          _songs = results;
          _searching = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final albums = (ref.watch(albumsProvider).value ?? const <Album>[])
        .where(
          (a) =>
              _query.isNotEmpty &&
              (a.title.toLowerCase().contains(_query.toLowerCase()) ||
                  a.albumArtist.toLowerCase().contains(_query.toLowerCase())),
        )
        .take(12)
        .toList();
    final artists = (ref.watch(artistsProvider).value ?? const <Artist>[])
        .where(
          (a) =>
              _query.isNotEmpty &&
              a.name.toLowerCase().contains(_query.toLowerCase()),
        )
        .take(12)
        .toList();
    final showSongs =
        _filter == SearchFilter.all || _filter == SearchFilter.songs;
    final showAlbums =
        _filter == SearchFilter.all || _filter == SearchFilter.albums;
    final showArtists =
        _filter == SearchFilter.all || _filter == SearchFilter.artists;
    final hasResults =
        _songs.isNotEmpty || albums.isNotEmpty || artists.isNotEmpty;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: FocusTraversalGroup(
          policy: OrderedTraversalPolicy(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FocusTraversalOrder(
                order: NumericFocusOrder(0),
                child: ScreenHeader(
                  title: 'Search',
                  subtitle: 'Songs, albums, artists and more',
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                ),
              ),
              FocusTraversalOrder(
                order: NumericFocusOrder(1),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: TextField(
                    controller: _controller,
                    focusNode: _focus,
                    onChanged: _onChanged,
                    onSubmitted: (value) {
                      if (value.trim().isNotEmpty) _saveHistory(value.trim());
                    },
                    textInputAction: TextInputAction.search,
                    onTapOutside: (_) => _focus.unfocus(),
                    decoration: InputDecoration(
                      hintText: 'Songs, albums, artists…',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _controller.clear();
                                _onChanged('');
                              },
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                ),
              ),
              if (_query.isNotEmpty)
                FocusTraversalOrder(
                  order: NumericFocusOrder(2),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        for (var i = 0; i < SearchFilter.values.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FocusTraversalOrder(
                              order: NumericFocusOrder(i.toDouble()),
                              child: ChoiceChip(
                                label: Text(switch (SearchFilter.values[i]) {
                                  SearchFilter.all => 'All',
                                  SearchFilter.songs => 'Songs',
                                  SearchFilter.albums => 'Albums',
                                  SearchFilter.artists => 'Artists',
                                }),
                                selected: _filter == SearchFilter.values[i],
                                onSelected: (_) =>
                                    setState(() => _filter = SearchFilter.values[i]),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: _query.isEmpty
                    ? _Browse(
                        history: _history,
                        onSearch: (value) {
                          _controller.text = value;
                          _onChanged(value);
                        },
                        onClearHistory: () async {
                          setState(() => _history = const []);
                          await ref
                              .read(servicesProvider)
                              .prefs
                              .remove('search.history');
                        },
                      )
                    : _searching && !hasResults
                    ? const Center(child: CircularProgressIndicator())
                    : !hasResults
                    ? const EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No matches',
                        message: 'Try another spelling, artist or album name.',
                      )
                    : ListView(
                        padding: const EdgeInsets.only(top: 8, bottom: 40),
                        children: _buildResultChildren(
                          textScale,
                          showArtists,
                          artists,
                          showAlbums,
                          albums,
                          showSongs,
                          _songs,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildResultChildren(
    double textScale,
    bool showArtists,
    List<Artist> artists,
    bool showAlbums,
    List<Album> albums,
    bool showSongs,
    List<Track> songs,
  ) {
    final children = <Widget>[];
    if (showArtists && artists.isNotEmpty) {
      children.add(
        FocusTraversalOrder(
          order: NumericFocusOrder(0),
          child: SectionHeader(
            title: 'Artists',
            subtitle: plural(artists.length, 'artist'),
          ),
        ),
      );
      children.add(
        SizedBox(
          height: 118 + 18 + 40 * textScale,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: artists.length,
            separatorBuilder: (_, _) => const SizedBox(width: 16),
            itemBuilder: (context, i) => FocusTraversalOrder(
              order: NumericFocusOrder((i + 1).toDouble()),
              child: ArtistAvatar(
                artist: artists[i],
                size: 108,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ArtistDetailScreen(
                      artistKey: artists[i].key,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    if (showAlbums && albums.isNotEmpty) {
      children.add(
        FocusTraversalOrder(
          order: NumericFocusOrder(0),
          child: SectionHeader(
            title: 'Albums',
            subtitle: plural(albums.length, 'album'),
          ),
        ),
      );
      children.add(
        SizedBox(
          height: 138 + 18 + 40 * textScale,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: albums.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, i) => FocusTraversalOrder(
              order: NumericFocusOrder((i + 1).toDouble()),
              child: AlbumCard(
                album: albums[i],
                size: 138,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AlbumDetailScreen(
                      albumKey: albums[i].key,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    if (showSongs && songs.isNotEmpty) {
      children.add(
        FocusTraversalOrder(
          order: NumericFocusOrder(0),
          child: SectionHeader(
            title: 'Songs',
            subtitle: plural(songs.length, 'track'),
            actionLabel: 'Play all',
            onAction: () {
              _saveHistory(_query);
              ref.read(playbackProvider).setQueue(songs);
            },
          ),
        ),
      );
      for (var i = 0; i < songs.length; i++) {
        children.add(
          FocusTraversalOrder(
            order: NumericFocusOrder((i + 1).toDouble()),
            child: TrackTile(
              track: songs[i],
              subtitle: '${songs[i].displayArtist} · ${songs[i].displayAlbum}',
              onTap: () {
                _saveHistory(_query);
                ref
                    .read(playbackProvider)
                    .playTrack(
                      songs[i],
                      context: songs,
                      startIndex: i,
                    );
              },
              onMore: () => showTrackActions(
                context,
                ref,
                songs[i],
                contextTracks: songs,
                index: i,
              ),
            ),
          ),
        );
      }
    }
    return children;
  }
}

class _Browse extends StatelessWidget {
  const _Browse({
    required this.history,
    required this.onSearch,
    required this.onClearHistory,
  });
  final List<String> history;
  final ValueChanged<String> onSearch;
  final VoidCallback onClearHistory;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      children: [
        if (history.isNotEmpty) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'RECENT SEARCHES',
                  style: text.labelSmall?.copyWith(
                    letterSpacing: 1.3,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              TextButton(
                onPressed: onClearHistory,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const Text('Clear'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final query in history)
                ActionChip(
                  avatar: const Icon(Icons.history_rounded, size: 15),
                  label: Text(query),
                  onPressed: () => onSearch(query),
                ),
            ],
          ),
          const SizedBox(height: 28),
        ],
        Text(
          'SEARCH TIPS',
          style: text.labelSmall?.copyWith(
            letterSpacing: 1.3,
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        for (final tip in const [
          (
            'Misspellings are forgiving',
            'Try "bealtes" — Groovy still finds The Beatles.',
          ),
          (
            'Everything is local',
            'Search covers songs, albums, artists, genres and folders.',
          ),
          (
            'Filter after searching',
            'Use the chips to focus on songs, albums or artists.',
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 16,
                  color: scheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tip.$1, style: text.titleSmall),
                      const SizedBox(height: 2),
                      Text(tip.$2, style: text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}