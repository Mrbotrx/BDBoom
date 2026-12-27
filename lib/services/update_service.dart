import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../models/app_version.dart';
import 'network_service.dart';
import 'storage_service.dart';

class UpdateException implements Exception {
  const UpdateException(this.message);
  final String message;

  @override
  String toString() => message;
}

class UpdateService {
  UpdateService({
    required NetworkService networkService,
    required StorageService storageService,
    Dio? dio,
  })  : _networkService = networkService,
        _storageService = storageService,
        _dio = dio ?? Dio();

  static const String _latestReleaseApiUrl =
      'https://api.github.com/repos/Mrbotrx/BDBoom-New/releases/latest';
  static const MethodChannel _updaterChannel =
      MethodChannel('com.bdboom.app/updater');

  final NetworkService _networkService;
  final StorageService _storageService;
  final Dio _dio;

  Future<AppVersion> getCurrentInstalledVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return AppVersion.parse(info.version);
    } catch (_) {
      return const AppVersion(1, 0, 0);
    }
  }

  Future<UpdateCheckResult> checkForUpdates() async {
    final currentVersion = await getCurrentInstalledVersion();
    final releaseJson = await _networkService.fetchJson(
      Uri.parse(_latestReleaseApiUrl),
      headers: const {'Accept': 'application/vnd.github+json'},
    );

    await _storageService.setLastUpdateCheck(DateTime.now());

    final tagName = (releaseJson['tag_name'] as String?) ?? '0.0.0';
    final latestVersion = AppVersion.parse(tagName);
    final releaseNotes = (releaseJson['body'] as String?)?.trim() ?? '';
    final isMandatory = _detectMandatoryUpdate(releaseNotes);

    final assets = (releaseJson['assets'] as List<dynamic>?) ?? const [];
    String? apkUrl;
    int apkSize = 0;
    String? shaAssetUrl;

    for (final rawAsset in assets) {
      if (rawAsset is! Map) continue;
      final name = ((rawAsset['name'] as String?) ?? '').toLowerCase();
      final downloadUrl = rawAsset['browser_download_url'] as String?;
      if (downloadUrl == null) continue;

      if (name.endsWith('.apk') && apkUrl == null) {
        apkUrl = downloadUrl;
        apkSize = (rawAsset['size'] as num?)?.toInt() ?? 0;
      } else if (name.endsWith('.sha256') && shaAssetUrl == null) {
        shaAssetUrl = downloadUrl;
      }
    }

    String? expectedSha256 = _extractSha256FromText(releaseNotes);
    if (expectedSha256 == null && shaAssetUrl != null) {
      try {
        final shaFileText =
            await _networkService.fetchText(Uri.parse(shaAssetUrl));
        expectedSha256 = _extractSha256FromText(shaFileText);
      } catch (_) {
        // Handled safely during checksum validation before install.
      }
    }

    final hasUpdate = latestVersion > currentVersion && apkUrl != null;

    return UpdateCheckResult(
      currentVersion: currentVersion,
      latestVersion: latestVersion,
      hasUpdate: hasUpdate,
      isMandatory: isMandatory,
      releaseNotes:
          releaseNotes.isEmpty ? 'Bug fixes and performance improvements.' : releaseNotes,
      apkDownloadUrl: apkUrl,
      expectedSha256: expectedSha256,
      apkSizeBytes: apkSize,
    );
  }

  bool _detectMandatoryUpdate(String notes) {
    final lower = notes.toLowerCase();
    return lower.contains('[mandatory]') || lower.contains('force_update');
  }

  String? _extractSha256FromText(String text) {
    final match = RegExp(r'\b([a-fA-F0-9]{64})\b').firstMatch(text);
    return match?.group(1)?.toLowerCase();
  }

  Future<bool> verifyFileSha256(File file, String expectedSha256) async {
    if (!await file.exists()) return false;
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString().toLowerCase() == expectedSha256.trim().toLowerCase();
  }

  Future<File> downloadAndVerifyApk(
    UpdateCheckResult update, {
    required void Function(double progress) onProgress,
    CancelToken? cancelToken,
  }) async {
    final url = update.apkDownloadUrl;
    final expectedHash = update.expectedSha256;

    if (url == null || url.isEmpty) {
      throw const UpdateException('No compatible APK found in this release.');
    }
    if (expectedHash == null || expectedHash.length != 64) {
      throw const UpdateException(
        'Release SHA-256 verification checksum is missing. Installation blocked for security.',
      );
    }

    final tempDir = await getTemporaryDirectory();
    final apkFile = File('${tempDir.path}/bdboom_update_${update.latestVersion}.apk');
    if (await apkFile.exists()) {
      await apkFile.delete();
    }

    try {
      await _dio.download(
        url,
        apkFile.path,
        cancelToken: cancelToken,
        onReceiveProgress: (received, total) {
          final effectiveTotal = total > 0 ? total : update.apkSizeBytes;
          if (effectiveTotal > 0) {
            onProgress((received / effectiveTotal).clamp(0.0, 1.0));
          }
        },
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        throw const UpdateException('Update download cancelled.');
      }
      throw const UpdateException(
        'Failed to download update APK. Please check your internet connection.',
      );
    }

    final valid = await verifyFileSha256(apkFile, expectedHash);
    if (!valid) {
      if (await apkFile.exists()) {
        await apkFile.delete();
      }
      throw const UpdateException(
        'APK checksum mismatch! The downloaded file may be corrupted or tampered with.',
      );
    }

    return apkFile;
  }

  Future<bool> canRequestPackageInstalls() async {
    final granted =
        await _updaterChannel.invokeMethod<bool>('canRequestPackageInstalls');
    return granted ?? false;
  }

  Future<void> openUnknownSourcesSettings() async {
    await _updaterChannel.invokeMethod<bool>('openUnknownSourcesSettings');
  }

  Future<String> launchInstaller(File verifiedApkFile) async {
    final status = await _updaterChannel.invokeMethod<String>(
      'installApk',
      {'filePath': verifiedApkFile.path},
    );
    return status ?? 'cancelled';
  }
}
