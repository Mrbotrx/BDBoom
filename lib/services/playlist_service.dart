import 'package:dio/dio.dart';
import '../models/media_item.dart';

class PlaylistService {
  final Dio _dio;

  PlaylistService({Dio? dio}) : _dio = dio ?? Dio();

  /// M3U/M3U8 পার্স করুন
  List<MediaItem> parseM3U(String content, {required String sourceType}) {
    final items = <MediaItem>[];
    final lines = content.split('\n');
    String? currentTitle;
    String? currentLogo;
    String? currentGroup;
    String? currentTvgName;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();

      if (line.startsWith('#EXTINF:')) {
        // #EXTINF:-1 tvg-id="" tvg-name="xxx" tvg-logo="xxx" group-title="xxx",Title
        final commaIndex = line.indexOf(',');
        if (commaIndex != -1) {
          currentTitle = line.substring(commaIndex + 1).trim();
        }

        final logoMatch = RegExp(r'tvg-logo="([^"]*)"').firstMatch(line);
        currentLogo = logoMatch?.group(1);

        final groupMatch = RegExp(r'group-title="([^"]*)"').firstMatch(line);
        currentGroup = groupMatch?.group(1);

        final tvgNameMatch = RegExp(r'tvg-name="([^"]*)"').firstMatch(line);
        currentTvgName = tvgNameMatch?.group(1);
      } else if (line.isNotEmpty &&
          !line.startsWith('#') &&
          currentTitle != null) {
        // URL লাইন
        final url = line;
        final id = '${sourceType}_${url.hashCode}_${items.length}';

        items.add(MediaItem(
          id: id,
          title: currentTitle,
          thumbnail: currentLogo,
          url: url,
          groupTitle: currentGroup,
          tvgLogo: currentLogo,
          tvgName: currentTvgName,
          isLive: sourceType == 'live',
          sourceType: sourceType,
        ));

        currentTitle = null;
        currentLogo = null;
        currentGroup = null;
        currentTvgName = null;
      }
    }

    return items;
  }

  /// দূরবর্তী প্লেলিস্ট লোড করুন
  Future<List<MediaItem>> loadPlaylist(
    String url, {
    required String sourceType,
  }) async {
    try {
      final response = await _dio.get(
        url,
        options: Options(
          responseType: ResponseType.plain,
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        return parseM3U(response.data.toString(), sourceType: sourceType);
      }
      return [];
    } catch (e) {
      // এরর গোপন করুন, UI কে জানান
      return [];
    }
  }
}
