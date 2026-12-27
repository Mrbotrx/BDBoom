/// Encapsulates media playlist source resolution so raw playlist URLs
/// are never exposed to UI screens, logs, or user-facing error messages.
///
/// Architecture Note:
/// Public URLs bundled in an APK cannot be guaranteed secret. For production
/// source protection, route requests through a developer-controlled HTTPS
/// backend with authentication, rate limiting, and short-lived signed tokens.
class MediaSourceService {
  static const String _liveTvEndpoint =
      'https://raw.githubusercontent.com/Mrbotrx/VIP-m3u-playlist/refs/heads/main/Vip%20playlists/vip_kbpro.m3u8';

  static const String _moviesEndpoint =
      'https://raw.githubusercontent.com/Mrbotrx/All-playlist-pro/refs/heads/main/movie/deeptoplay/kb.m3u';

  Uri getLiveTvSourceUri() => Uri.parse(_liveTvEndpoint);

  Uri getMoviesSourceUri() => Uri.parse(_moviesEndpoint);
}
