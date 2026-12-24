import '../models/media_item.dart';
import 'playlist_service.dart';

class MovieService {
  static const String _playlistUrl =
      'https://raw.githubusercontent.com/Mrbotrx/All-playlist-pro/refs/heads/main/movie/deeptoplay/kb.m3u';

  final PlaylistService _playlistService;

  MovieService({PlaylistService? playlistService})
      : _playlistService = playlistService ?? PlaylistService();

  Future<List<MediaItem>> loadMovies() async {
    final items = await _playlistService.loadPlaylist(
      _playlistUrl,
      sourceType: 'movie',
    );
    return items;
  }

  Future<List<MediaItem>> loadNatok() async {
    final all = await loadMovies();
    // group-title বা title এ "নাটক", "natok", "bangla" থাকলে নাটক হিসেবে চিহ্নিত করুন
    return all.where((item) {
      final group = (item.groupTitle ?? '').toLowerCase();
      final title = item.title.toLowerCase();
      return group.contains('natok') ||
          group.contains('নাটক') ||
          group.contains('bangla') ||
          title.contains('natok') ||
          title.contains('নাটক');
    }).toList();
  }
}
