import '../models/media_item.dart';
import 'playlist_service.dart';

class LiveTvService {
  static const String _playlistUrl =
      'https://raw.githubusercontent.com/Mrbotrx/VIP-m3u-playlist/refs/heads/main/Vip%20playlists/vip_kbpro.m3u8';

  final PlaylistService _playlistService;

  LiveTvService({PlaylistService? playlistService})
      : _playlistService = playlistService ?? PlaylistService();

  Future<List<MediaItem>> loadChannels() async {
    final items = await _playlistService.loadPlaylist(
      _playlistUrl,
      sourceType: 'live',
    );
    // ডুপ্লিকেট অপসারণ (url অনুযায়ী)
    final seen = <String>{};
    final unique = <MediaItem>[];
    for (final item in items) {
      if (seen.add(item.url)) {
        unique.add(item);
      }
    }
    return unique;
  }
}
