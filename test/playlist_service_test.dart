import 'package:bdboom/models/media_item.dart';
import 'package:bdboom/services/natok_service.dart';
import 'package:bdboom/services/network_service.dart';
import 'package:bdboom/services/playlist_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late PlaylistService playlistService;
  late NatokService natokService;

  setUp(() {
    playlistService = PlaylistService(networkService: NetworkService());
    natokService = NatokService();
  });

  test('Parses M3U8 with Bengali metadata, relative URLs, and deduplication',
      () async {
    const raw = '''
#EXTM3U
#EXTINF:-1 tvg-id="ch1" tvg-name="Somoy TV" tvg-logo="/logos/somoy.png" group-title="বাংলা নিউজ",সময় টিভি HD
live/somoy.m3u8
#EXTINF:-1 tvg-id="ch1_dup" tvg-logo="https://cdn.example.com/dup.png" group-title="News",Duplicate Somoy
https://stream.example.com/base/live/somoy.m3u8
#EXTINF:-1 tvg-id="malformed" group-title="Broken",Invalid Entry
not_a_valid_scheme://
#EXTINF:-1 group-title="Bangla Natok",ঈদের বিশেষ নাটক - ভালবাসা
https://cdn.example.com/natok/eid.mp4
''';

    final items = await playlistService.parsePlaylist(
      raw,
      defaultType: MediaType.liveTv,
      baseUri: Uri.parse('https://stream.example.com/base/playlist.m3u8'),
    );

    expect(items.length, 2);
    expect(items[0].title, 'সময় টিভি HD');
    expect(items[0].category, 'বাংলা নিউজ');
    expect(items[0].thumbnailUrl, 'https://stream.example.com/logos/somoy.png');
    expect(items[0].streamUrl, 'https://stream.example.com/base/live/somoy.m3u8');
    expect(items[1].title, 'ঈদের বিশেষ নাটক - ভালবাসা');
  });

  test('NatokService partitions Bangla Natok without classifying all movies',
      () {
    final sample = [
      const MediaItem(
        id: '1',
        title: 'Action Hero',
        streamUrl: 'https://cdn.example.com/m1.mp4',
        type: MediaType.movie,
        category: 'Bangla Movie',
      ),
      const MediaItem(
        id: '2',
        title: 'Moner Manush',
        streamUrl: 'https://cdn.example.com/n1.mp4',
        type: MediaType.movie,
        category: 'Bangla Natok',
      ),
      const MediaItem(
        id: '3',
        title: 'Eid Special নাটক',
        streamUrl: 'https://cdn.example.com/n2.mp4',
        type: MediaType.movie,
        category: 'Drama',
      ),
    ];

    final result = natokService.partitionVodContent(sample);
    expect(result.movies.length, 1);
    expect(result.movies.first.id, '1');
    expect(result.natoks.length, 2);
    expect(result.natoks.every((n) => n.type == MediaType.natok), isTrue);
  });
}
