import 'package:flutter/foundation.dart';

import '../models/media_item.dart';
import '../services/storage_service.dart';

class FavoriteProvider extends ChangeNotifier {
  FavoriteProvider({required StorageService storageService})
      : _storageService = storageService;

  final StorageService _storageService;
  List<MediaItem> _favorites = [];

  List<MediaItem> get favorites => List.unmodifiable(_favorites);

  List<MediaItem> get favoriteChannels =>
      _favorites.where((e) => e.type == MediaType.liveTv).toList();

  List<MediaItem> get favoriteMovies =>
      _favorites.where((e) => e.type == MediaType.movie).toList();

  List<MediaItem> get favoriteNatoks =>
      _favorites.where((e) => e.type == MediaType.natok).toList();

  void load() {
    _favorites = _storageService.loadFavorites();
    notifyListeners();
  }

  bool isFavorite(MediaItem item) {
    return _favorites.any(
      (f) => f.id == item.id || f.streamUrl == item.streamUrl,
    );
  }

  Future<void> toggleFavorite(MediaItem item) async {
    if (isFavorite(item)) {
      _favorites = _favorites
          .where((f) => f.id != item.id && f.streamUrl != item.streamUrl)
          .toList();
    } else {
      _favorites = [item, ..._favorites];
    }
    await _storageService.saveFavorites(_favorites);
    notifyListeners();
  }

  Future<void> removeFavorite(MediaItem item) async {
    _favorites = _favorites
        .where((f) => f.id != item.id && f.streamUrl != item.streamUrl)
        .toList();
    await _storageService.saveFavorites(_favorites);
    notifyListeners();
  }
}
