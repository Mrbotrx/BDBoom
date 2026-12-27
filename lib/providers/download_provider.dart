import 'package:flutter/foundation.dart';

import '../models/download_item.dart';
import '../models/media_item.dart';
import '../services/download_service.dart';

class DownloadProvider extends ChangeNotifier {
  DownloadProvider({required DownloadService downloadService})
      : _downloadService = downloadService;

  final DownloadService _downloadService;

  List<DownloadItem> _downloads = [];
  int _usedStorageBytes = 0;

  List<DownloadItem> get downloads => List.unmodifiable(_downloads);
  int get usedStorageBytes => _usedStorageBytes;

  Future<void> init() async {
    _downloads = await _downloadService.loadDownloadHistory();
    _usedStorageBytes = await _downloadService.calculateUsedStorageBytes();
    notifyListeners();
  }

  DownloadItem? findByMediaId(String mediaId) {
    for (final d in _downloads) {
      if (d.id == mediaId) return d;
    }
    return null;
  }

  Future<String?> enqueueDownload(MediaItem item) async {
    final validationError = _downloadService.validateDownloadEligibility(item);
    if (validationError != null) {
      return validationError;
    }

    final existing = findByMediaId(item.id);
    if (existing != null) {
      if (existing.status == DownloadStatus.completed) {
        return 'Already downloaded for offline viewing.';
      }
      if (existing.status == DownloadStatus.downloading) {
        return 'Download is already in progress.';
      }
      await resumeDownload(existing.id);
      return null;
    }

    final filePath = await _downloadService.buildTargetFilePath(item);
    final newItem = DownloadItem(
      id: item.id,
      mediaItem: item,
      localFilePath: filePath,
      status: DownloadStatus.queued,
      createdAt: DateTime.now(),
    );

    _downloads = [newItem, ..._downloads];
    await _downloadService.saveDownloadHistory(_downloads);
    notifyListeners();

    _runDownload(newItem);
    return null;
  }

  Future<void> pauseDownload(String id) async {
    _downloadService.pauseDownload(id);
    _updateItem(
      id,
      (item) => item.copyWith(status: DownloadStatus.paused),
    );
    await _downloadService.saveDownloadHistory(_downloads);
  }

  Future<void> resumeDownload(String id) async {
    final item = findByMediaId(id);
    if (item == null) return;
    _runDownload(item);
  }

  Future<void> deleteDownload(String id) async {
    final item = findByMediaId(id);
    if (item == null) return;
    await _downloadService.cancelAndDeleteDownload(item);
    _downloads = _downloads.where((d) => d.id != id).toList();
    await _downloadService.saveDownloadHistory(_downloads);
    _usedStorageBytes = await _downloadService.calculateUsedStorageBytes();
    notifyListeners();
  }

  Future<void> _runDownload(DownloadItem target) async {
    await _downloadService.startOrResumeDownload(
      target,
      onProgress: (updated) {
        _updateItem(target.id, (_) => updated);
      },
    );
    await _downloadService.saveDownloadHistory(_downloads);
    _usedStorageBytes = await _downloadService.calculateUsedStorageBytes();
    notifyListeners();
  }

  void _updateItem(String id, DownloadItem Function(DownloadItem) transform) {
    _downloads = _downloads
        .map((item) => item.id == id ? transform(item) : item)
        .toList();
    notifyListeners();
  }
}
