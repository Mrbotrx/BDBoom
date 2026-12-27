import '../models/media_item.dart';
import '../models/playlist.dart';
import 'media_source_service.dart';
import 'playlist_service.dart';

class MovieService {
  MovieService({
    required PlaylistService playlistService,
    required MediaSourceService sourceService,
  })  : _playlistService = playlistService,
        _sourceService = sourceService;

  final PlaylistService _playlistService;
  final MediaSourceService _sourceService;

  Future<({Playlist playlist, String rawContent})> fetchMovieCatalog() async {
    final sourceUri = _sourceService.getMoviesSourceUri();
    final raw = await _playlistService.fetchRawPlaylist(sourceUri);
    final items = await parseRawMovies(raw, baseUri: sourceUri);
    return (
      playlist: Playlist(
        type: PlaylistType.movies,
        items: items,
        categories: _playlistService.extractCategories(items),
        fetchedAt: DateTime.now(),
      ),
      rawContent: raw,
    );
  }

  Future<List<MediaItem>> parseRawMovies(
    String rawContent, {
    Uri? baseUri,
  }) {
    return _playlistService.parsePlaylist(
      rawContent,
      defaultType: MediaType.movie,
      baseUri: baseUri ?? _sourceService.getMoviesSourceUri(),
    );
  }
}
