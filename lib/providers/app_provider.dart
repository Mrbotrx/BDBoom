import 'package:flutter/foundation.dart';

import '../models/app_version.dart';
import '../services/storage_service.dart';
import '../services/update_service.dart';

class AppProvider extends ChangeNotifier {
  AppProvider({
    required StorageService storageService,
    required UpdateService updateService,
  })  : _storageService = storageService,
        _updateService = updateService;

  final StorageService _storageService;
  final UpdateService _updateService;

  int _navIndex = 0;
  AppVersion _currentVersion = const AppVersion(1, 0, 0);
  UpdateCheckResult? _availableUpdate;
  bool _isCheckingUpdate = false;
  String? _updateError;
  bool _preferLandscape = true;
  bool _autoCheckUpdates = true;

  int get navIndex => _navIndex;
  AppVersion get currentVersion => _currentVersion;
  UpdateCheckResult? get availableUpdate => _availableUpdate;
  bool get isCheckingUpdate => _isCheckingUpdate;
  String? get updateError => _updateError;
  bool get preferLandscape => _preferLandscape;
  bool get autoCheckUpdates => _autoCheckUpdates;
  UpdateService get updateService => _updateService;
  DateTime? get lastUpdateCheck => _storageService.getLastUpdateCheck();

  Future<void> initialize() async {
    _preferLandscape = _storageService.getPreferLandscapePlayer();
    _autoCheckUpdates = _storageService.getAutoCheckUpdates();
    _currentVersion = await _updateService.getCurrentInstalledVersion();
    notifyListeners();

    if (_autoCheckUpdates) {
      await checkForUpdates(silent: true);
    }
  }

  void setNavIndex(int index) {
    if (_navIndex == index) return;
    _navIndex = index;
    notifyListeners();
  }

  Future<void> setPreferLandscape(bool value) async {
    _preferLandscape = value;
    await _storageService.setPreferLandscapePlayer(value);
    notifyListeners();
  }

  Future<void> setAutoCheckUpdates(bool value) async {
    _autoCheckUpdates = value;
    await _storageService.setAutoCheckUpdates(value);
    notifyListeners();
  }

  Future<UpdateCheckResult?> checkForUpdates({bool silent = false}) async {
    if (_isCheckingUpdate) return null;
    _isCheckingUpdate = true;
    _updateError = null;
    if (!silent) notifyListeners();

    try {
      final result = await _updateService.checkForUpdates();
      _availableUpdate = result.hasUpdate ? result : null;
      return result;
    } catch (e) {
      if (!silent) {
        _updateError = e.toString();
      }
      return null;
    } finally {
      _isCheckingUpdate = false;
      notifyListeners();
    }
  }
}
