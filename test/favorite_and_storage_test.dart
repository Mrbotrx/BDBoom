import 'package:bdboom/models/media_item.dart';
import 'package:bdboom/providers/favorite_provider.dart';
import 'package:bdboom/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Favorites persist and prevent duplicates across restarts', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.init();

    final provider = FavoriteProvider(storageService: storage);
    provider.load();

    const channel = MediaItem(
      id: 'c1',
      title: 'Channel 24',
      streamUrl: 'https://cdn.example.com/c24.m3u8',
      type: MediaType.liveTv,
      category: 'News',
    );

    await provider.toggleFavorite(channel);
    expect(provider.isFavorite(channel), isTrue);
    expect(provider.favorites.length, 1);

    final restoredProvider = FavoriteProvider(storageService: storage);
    restoredProvider.load();
    expect(restoredProvider.favorites.length, 1);
    expect(restoredProvider.favorites.first.title, 'Channel 24');

    await restoredProvider.toggleFavorite(channel);
    expect(restoredProvider.favorites, isEmpty);
  });
}
