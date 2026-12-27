import 'package:bdboom/models/download_item.dart';
import 'package:bdboom/models/media_item.dart';
import 'package:bdboom/services/download_service.dart';
import 'package:bdboom/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DownloadService downloadService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.init();
    downloadService = DownloadService(storageService: storage);
  });

  test('Rejects Live TV, HLS/DASH, and DRM items from offline download', () {
    const liveItem = MediaItem(
      id: 'live1',
      title: 'Live Channel',
      streamUrl: 'https://cdn.example.com/live/stream.m3u8',
      type: MediaType.liveTv,
    );
    const hlsMovie = MediaItem(
      id: 'vod_hls',
      title: 'HLS Movie',
      streamUrl: 'https://cdn.example.com/movie/index.m3u8',
      type: MediaType.movie,
    );
    const drmMovie = MediaItem(
      id: 'vod_drm',
      title: 'Protected Movie',
      streamUrl: 'https://cdn.example.com/movie/video.mp4',
      type: MediaType.movie,
      hasDrm: true,
    );
    const validMp4 = MediaItem(
      id: 'vod_mp4',
      title: 'Bangla Cinema',
      streamUrl: 'https://cdn.example.com/movie/cinema.mp4',
      type: MediaType.movie,
    );

    expect(downloadService.validateDownloadEligibility(liveItem), isNotNull);
    expect(downloadService.validateDownloadEligibility(hlsMovie), isNotNull);
    expect(downloadService.validateDownloadEligibility(drmMovie), isNotNull);
    expect(downloadService.validateDownloadEligibility(validMp4), isNull);
  });

  test('DownloadItem serializes and calculates progress accurately', () {
    const media = MediaItem(
      id: 'm1',
      title: 'Test MP4',
      streamUrl: 'https://cdn.example.com/test.mp4',
      type: MediaType.movie,
    );

    final item = DownloadItem(
      id: 'm1',
      mediaItem: media,
      localFilePath: '/data/user/0/com.bdboom.app/files/test_m1.mp4',
      status: DownloadStatus.downloading,
      receivedBytes: 500,
      totalBytes: 1000,
      createdAt: DateTime(2026, 1, 1),
    );

    expect(item.progress, 0.5);

    final restored = DownloadItem.fromJson(item.toJson());
    expect(restored.status, DownloadStatus.paused);
    expect(restored.receivedBytes, 500);
    expect(restored.totalBytes, 1000);
  });
}
