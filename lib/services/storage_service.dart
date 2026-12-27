import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/download_item.dart';
import '../models/media_item.dart';

class StorageService {
  static const String _keyFavorites = 'bdboom_favorites_v1';
  static const String _keyContinueWatching = 'bdboom_continue_watching_v1';
  static const String _keyRecentlyWatched = 'bdboom_recently_watched_v1';
  static const String _keyDownloads = 'bdboom_downloads_v1';
  static const String _keyLivePlaylistCache = 'bdboom_live_cache_v1';
  static const String _keyMoviePlaylistCache = 'bdboom_movie_cache_v1';
  static const String _keyLastUpdateCheck = 'bdboom_last_update_check_v1';
  static const String _keyPreferLandscape = 'bdboom_pref_landscape_v1';
  static const String _keyAutoCheckUpdates = 'bdboom_pref_auto_update_v1';

  late final SharedPreferences _prefs;
  bool _initialized = false;

  Future<void> init([SharedPreferences? overridePrefs]) async {
    if (_initialized) return;
    _prefs = overridePrefs ?? await SharedPreferences.getInstance();
    _initialized = true;
  }

  List<MediaItem> loadFavorites() {
    final raw = _prefs.getString(_keyFavorites);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveFavorites(List<MediaItem> items) async {
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await _prefs.setString(_keyFavorites, encoded);
  }

  List<ContinueWatchingItem> loadContinueWatching() {
    final raw = _prefs.getString(_keyContinueWatching);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => ContinueWatchingItem.fromJson(
              Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveContinueWatching(List<ContinueWatchingItem> items) async {
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await _prefs.setString(_keyContinueWatching, encoded);
  }

  List<MediaItem> loadRecentlyWatched() {
    final raw = _prefs.getString(_keyRecentlyWatched);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveRecentlyWatched(List<MediaItem> items) async {
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await _prefs.setString(_keyRecentlyWatched, encoded);
  }

  List<DownloadItem> loadDownloads() {
    final raw = _prefs.getString(_keyDownloads);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => DownloadItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveDownloads(List<DownloadItem> items) async {
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await _prefs.setString(_keyDownloads, encoded);
  }

  String? loadLivePlaylistCache() => _prefs.getString(_keyLivePlaylistCache);

  Future<void> saveLivePlaylistCache(String rawContent) =>
      _prefs.setString(_keyLivePlaylistCache, rawContent);

  String? loadMoviePlaylistCache() => _prefs.getString(_keyMoviePlaylistCache);

  Future<void> saveMoviePlaylistCache(String rawContent) =>
      _prefs.setString(_keyMoviePlaylistCache, rawContent);

  Future<void> clearPlaylistCache() async {
    await _prefs.remove(_keyLivePlaylistCache);
    await _prefs.remove(_keyMoviePlaylistCache);
  }

  DateTime? getLastUpdateCheck() {
    final raw = _prefs.getString(_keyLastUpdateCheck);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<void> setLastUpdateCheck(DateTime time) =>
      _prefs.setString(_keyLastUpdateCheck, time.toIso8601String());

  bool getPreferLandscapePlayer() => _prefs.getBool(_keyPreferLandscape) ?? true;

  Future<void> setPreferLandscapePlayer(bool value) =>
      _prefs.setBool(_keyPreferLandscape, value);

  bool getAutoCheckUpdates() => _prefs.getBool(_keyAutoCheckUpdates) ?? true;

  Future<void> setAutoCheckUpdates(bool value) =>
      _prefs.setBool(_keyAutoCheckUpdates, value);
}
