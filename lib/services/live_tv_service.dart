import '../models/media_item.dart';
import '../models/playlist.dart';
import 'media_source_service.dart';
import 'playlist_service.dart';

class LiveTvService {
  LiveTvService({
    required this._playlistService,
    required this._sourceService,
  });

  final PlaylistService _playlistService;
  final MediaSourceService _sourceService;

  Future<({Playlist playlist, String rawContent})> fetchLiveChannels() async {
    final sourceUri = _sourceService.getLiveTvSourceUri();
    final raw = await _playlistService.fetchRawPlaylist(sourceUri);
    final items = await parseRawLiveChannels(raw, baseUri: sourceUri);
    return (
      playlist: Playlist(
        type: PlaylistType.liveTv,
        items: items,
        categories: _playlistService.extractCategories(items),
        fetchedAt: DateTime.now(),
      ),
      rawContent: raw,
    );
  }

  Future<List<MediaItem>> parseRawLiveChannels(
    String rawContent, {
    Uri? baseUri,
  }) {
    return _playlistService.parsePlaylist(
      rawContent,
      defaultType: MediaType.liveTv,
      baseUri: baseUri ?? _sourceService.getLiveTvSourceUri(),
    );
  }
}
