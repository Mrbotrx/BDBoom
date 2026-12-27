import 'package:flutter/foundation.dart';

import '../models/media_item.dart';
import '../services/live_tv_service.dart';
import '../services/movie_service.dart';
import '../services/natok_service.dart';
import '../services/storage_service.dart';

class PlaylistProvider extends ChangeNotifier {
  PlaylistProvider({
    required LiveTvService liveTvService,
    required MovieService movieService,
    required NatokService natokService,
    required StorageService storageService,
  })  : _liveTvService = liveTvService,
        _movieService = movieService,
        _natokService = natokService,
        _storageService = storageService;

  final LiveTvService _liveTvService;
  final MovieService _movieService;
  final NatokService _natokService;
  final StorageService _storageService;

  List<MediaItem> _liveChannels = [];
  List<String> _liveCategories = ['All'];
  List<MediaItem> _movies = [];
  List<String> _movieCategories = ['All'];
  List<MediaItem> _natoks = [];
  List<String> _natokCategories = ['All'];

  List<ContinueWatchingItem> _continueWatching = [];
  List<MediaItem> _recentlyWatched = [];

  bool _isLoading = false;
  String? _liveError;
  String? _vodError;

  List<MediaItem> get liveChannels => _liveChannels;
  List<String> get liveCategories => _liveCategories;
  List<MediaItem> get movies => _movies;
  List<String> get movieCategories => _movieCategories;
  List<MediaItem> get natoks => _natoks;
  List<String> get natokCategories => _natokCategories;
  List<ContinueWatchingItem> get continueWatching => _continueWatching;
  List<MediaItem> get recentlyWatched => _recentlyWatched;
  bool get isLoading => _isLoading;
  String? get liveError => _liveError;
  String? get vodError => _vodError;

  List<MediaItem> get allSearchableItems => [
        ..._liveChannels,
        ..._movies,
        ..._natoks,
      ];

  List<MediaItem> get featuredItems {
    final featured = <MediaItem>[];
    if (_movies.isNotEmpty) featured.addAll(_movies.take(3));
    if (_natoks.isNotEmpty) featured.addAll(_natoks.take(2));
    if (_liveChannels.isNotEmpty) featured.addAll(_liveChannels.take(2));
    return featured;
  }

  Future<void> loadAllPlaylists({bool forceRefresh = false}) async {
    _isLoading = true;
    _liveError = null;
    _vodError = null;
    notifyListeners();

    _continueWatching = _storageService.loadContinueWatching();
    _recentlyWatched = _storageService.loadRecentlyWatched();

    if (!forceRefresh) {
      await _loadFromCacheIfAvailable();
      if (_liveChannels.isNotEmpty || _movies.isNotEmpty || _natoks.isNotEmpty) {
        notifyListeners();
      }
    }

    await Future.wait([
      refreshLiveTv(),
      refreshVodCatalog(),
    ]);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadFromCacheIfAvailable() async {
    final cachedLive = _storageService.loadLivePlaylistCache();
    if (cachedLive != null && cachedLive.isNotEmpty) {
      _liveChannels = await _liveTvService.parseRawLiveChannels(cachedLive);
      _liveCategories = _extractCategories(_liveChannels);
    }

    final cachedVod = _storageService.loadMoviePlaylistCache();
    if (cachedVod != null && cachedVod.isNotEmpty) {
      final vodItems = await _movieService.parseRawMovies(cachedVod);
      _applyVodPartition(vodItems);
    }
  }

  Future<void> refreshLiveTv() async {
    try {
      final result = await _liveTvService.fetchLiveChannels();
      _liveChannels = result.playlist.items;
      _liveCategories = result.playlist.categories;
      _liveError = null;
      await _storageService.saveLivePlaylistCache(result.rawContent);
    } catch (e) {
      if (_liveChannels.isEmpty) {
        _liveError = e.toString();
      }
    }
    notifyListeners();
  }

  Future<void> refreshVodCatalog() async {
    try {
      final result = await _movieService.fetchMovieCatalog();
      _applyVodPartition(result.playlist.items);
      _vodError = null;
      await _storageService.saveMoviePlaylistCache(result.rawContent);
    } catch (e) {
      if (_movies.isEmpty && _natoks.isEmpty) {
        _vodError = e.toString();
      }
    }
    notifyListeners();
  }

  void _applyVodPartition(List<MediaItem> vodItems) {
    final partitioned = _natokService.partitionVodContent(vodItems);
    _movies = partitioned.movies;
    _movieCategories = _extractCategories(_movies);
    _natoks = partitioned.natoks;
    _natokCategories = _natokService.extractNatokCategories(_natoks);
  }

  List<String> _extractCategories(List<MediaItem> items) {
    final seen = <String>{};
    final categories = <String>['All'];
    for (final item in items) {
      final cat = item.category.trim();
      if (cat.isNotEmpty && seen.add(cat)) {
        categories.add(cat);
      }
    }
    return categories;
  }

  Future<void> recordRecentlyWatched(MediaItem item) async {
    final updated = [
      item,
      ..._recentlyWatched.where((existing) => existing.id != item.id),
    ].take(25).toList();
    _recentlyWatched = updated;
    await _storageService.saveRecentlyWatched(updated);
    notifyListeners();
  }

  Future<void> saveContinueWatchingProgress(
    MediaItem item,
    int positionMs,
    int durationMs,
  ) async {
    if (item.isLive) return;
    if (durationMs <= 0 || positionMs < 3000) return;

    if (positionMs / durationMs >= 0.95) {
      _continueWatching =
          _continueWatching.where((e) => e.contentId != item.id).toList();
    } else {
      final entry = ContinueWatchingItem(
        contentId: item.id,
        mediaItem: item,
        positionMs: positionMs,
        durationMs: durationMs,
        lastWatchedAt: DateTime.now(),
      );
      _continueWatching = [
        entry,
        ..._continueWatching.where((e) => e.contentId != item.id),
      ].take(20).toList();
    }

    await _storageService.saveContinueWatching(_continueWatching);
    notifyListeners();
  }

  int getSavedPositionMs(String contentId) {
    for (final item in _continueWatching) {
      if (item.contentId == contentId) {
        return item.positionMs;
      }
    }
    return 0;
  }

  Future<void> clearCachedPlaylists() async {
    await _storageService.clearPlaylistCache();
    await loadAllPlaylists(forceRefresh: true);
  }
}
