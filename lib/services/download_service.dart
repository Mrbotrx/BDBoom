import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../models/download_item.dart';
import '../models/media_item.dart';
import 'storage_service.dart';

class DownloadService {
  DownloadService({
    required StorageService storageService,
    Dio? dio,
  })  : _storageService = storageService,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(minutes: 10),
                followRedirects: true,
              ),
            );

  final StorageService _storageService;
  final Dio _dio;
  final Map<String, CancelToken> _activeTokens = {};

  Future<Directory> getPrivateDownloadDirectory() async {
    final baseDir = await getApplicationSupportDirectory();
    final downloadDir = Directory('${baseDir.path}/bdboom_media_downloads');
    if (!await downloadDir.exists()) {
      await downloadDir.create(recursive: true);
    }
    return downloadDir;
  }

  Future<List<DownloadItem>> loadDownloadHistory() async {
    final stored = _storageService.loadDownloads();
    final validated = <DownloadItem>[];
    for (final item in stored) {
      if (item.status == DownloadStatus.completed) {
        final file = File(item.localFilePath);
        if (await file.exists()) {
          validated.add(item);
        }
      } else {
        validated.add(item);
      }
    }
    if (validated.length != stored.length) {
      await _storageService.saveDownloads(validated);
    }
    return validated;
  }

  Future<void> saveDownloadHistory(List<DownloadItem> items) {
    return _storageService.saveDownloads(items);
  }

  String? validateDownloadEligibility(MediaItem item) {
    if (item.isLive) {
      return 'Live TV streams cannot be downloaded offline.';
    }
    if (item.hasDrm) {
      return 'DRM-protected content cannot be downloaded.';
    }
    final lower = item.streamUrl.toLowerCase();
    if (lower.contains('.m3u8') || lower.contains('.mpd')) {
      return 'Streaming manifests (HLS/DASH) cannot be downloaded.';
    }
    if (!item.isDirectDownloadable) {
      return 'Only direct MP4 media files are supported for download.';
    }
    return null;
  }

  Future<String> buildTargetFilePath(MediaItem item) async {
    final dir = await getPrivateDownloadDirectory();
    final safeName = item.title
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
    final fileName =
        '${safeName.isEmpty ? 'bdboom_video' : safeName}_${item.id}.mp4';
    return '${dir.path}/$fileName';
  }

  Future<DownloadItem> startOrResumeDownload(
    DownloadItem item, {
    required void Function(DownloadItem updated) onProgress,
  }) async {
    final token = CancelToken();
    _activeTokens[item.id] = token;

    final targetFile = File(item.localFilePath);
    int existingBytes = 0;
    if (await targetFile.exists()) {
      existingBytes = await targetFile.length();
    }

    var current = item.copyWith(
      status: DownloadStatus.downloading,
      receivedBytes: existingBytes,
      errorMessage: null,
    );
    onProgress(current);

    try {
      final headers = <String, dynamic>{
        ...item.mediaItem.headers,
        if (existingBytes > 0) 'Range': 'bytes=$existingBytes-',
      };

      final response = await _dio.get<ResponseBody>(
        item.mediaItem.streamUrl,
        cancelToken: token,
        options: Options(
          responseType: ResponseType.stream,
          headers: headers,
          validateStatus: (status) =>
              status != null && (status == 200 || status == 206),
        ),
      );

      final isPartial = response.statusCode == 206;
      if (!isPartial && existingBytes > 0) {
        existingBytes = 0;
        if (await targetFile.exists()) {
          await targetFile.delete();
        }
      }

      final contentLengthHeader =
          response.headers.value(Headers.contentLengthHeader);
      final parsedChunkLen = int.tryParse(contentLengthHeader ?? '') ?? 0;
      final totalBytes = isPartial
          ? (existingBytes + parsedChunkLen)
          : (parsedChunkLen > 0 ? parsedChunkLen : item.totalBytes);

      final sink = targetFile.openWrite(
        mode: isPartial ? FileMode.append : FileMode.write,
      );

      int received = existingBytes;
      final stream = response.data?.stream;
      if (stream == null) {
        await sink.close();
        throw const FileSystemException('Empty download stream.');
      }

      var lastEmitMs = 0;
      await for (final chunk in stream) {
        if (token.isCancelled) {
          break;
        }
        sink.add(chunk);
        received += chunk.length;
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        if (nowMs - lastEmitMs >= 200 || received == totalBytes) {
          lastEmitMs = nowMs;
          current = current.copyWith(
            status: DownloadStatus.downloading,
            receivedBytes: received,
            totalBytes: totalBytes,
          );
          onProgress(current);
        }
      }

      await sink.flush();
      await sink.close();

      if (token.isCancelled) {
        return current;
      }

      current = current.copyWith(
        status: DownloadStatus.completed,
        receivedBytes: received,
        totalBytes: totalBytes > 0 ? totalBytes : received,
      );
      onProgress(current);
      return current;
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        return current;
      }
      final message = e.type == DioExceptionType.connectionError
          ? 'Internet connection interrupted during download.'
          : 'Download failed (${e.message ?? 'network error'}).';
      current = current.copyWith(
        status: DownloadStatus.failed,
        errorMessage: message,
      );
      onProgress(current);
      return current;
    } on FileSystemException catch (e) {
      current = current.copyWith(
        status: DownloadStatus.failed,
        errorMessage: 'Insufficient storage or file error: ${e.message}',
      );
      onProgress(current);
      return current;
    } finally {
      _activeTokens.remove(item.id);
    }
  }

  void pauseDownload(String id) {
    _activeTokens[id]?.cancel('paused');
    _activeTokens.remove(id);
  }

  Future<void> cancelAndDeleteDownload(DownloadItem item) async {
    _activeTokens[item.id]?.cancel('cancelled');
    _activeTokens.remove(item.id);
    final file = File(item.localFilePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<int> calculateUsedStorageBytes() async {
    final dir = await getPrivateDownloadDirectory();
    if (!await dir.exists()) return 0;
    int total = 0;
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File) {
        total += await entity.length();
      }
    }
    return total;
  }
}
