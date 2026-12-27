import 'dart:convert';
import 'dart:io';

import 'package:bdboom/models/app_version.dart';
import 'package:bdboom/services/network_service.dart';
import 'package:bdboom/services/storage_service.dart';
import 'package:bdboom/services/update_service.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('AppVersion compares semantic versions properly', () {
    final v100 = AppVersion.parse('1.0.0');
    final v101 = AppVersion.parse('v1.0.1');
    final v110 = AppVersion.parse('1.1.0+5');

    expect(v101 > v100, isTrue);
    expect(v110 > v101, isTrue);
    expect(v100 < v110, isTrue);
    expect(v100 == AppVersion.parse('1.0.0'), isTrue);
  });

  test('UpdateService detects GitHub release update and extracts SHA-256',
      () async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.init();

    const fakeHash =
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855';

    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/releases/latest')) {
        return http.Response(
          jsonEncode({
            'tag_name': 'v1.1.0',
            'body': '[mandatory] Security and Media3 playback improvements.',
            'assets': [
              {
                'name': 'app-release.apk',
                'browser_download_url':
                    'https://github.com/Mrbotrx/BDBoom-New/releases/download/v1.1.0/app-release.apk',
                'size': 24000000,
              },
              {
                'name': 'app-release.apk.sha256',
                'browser_download_url':
                    'https://github.com/Mrbotrx/BDBoom-New/releases/download/v1.1.0/app-release.apk.sha256',
                'size': 96,
              },
            ],
          }),
          200,
        );
      }

      if (request.url.path.endsWith('.sha256')) {
        return http.Response('$fakeHash  app-release.apk\n', 200);
      }

      return http.Response('Not Found', 404);
    });

    final updateService = UpdateService(
      networkService: NetworkService(client: mockClient),
      storageService: storage,
    );

    final result = await updateService.checkForUpdates();

    expect(result.hasUpdate, isTrue);
    expect(result.latestVersion, const AppVersion(1, 1, 0));
    expect(result.isMandatory, isTrue);
    expect(result.expectedSha256, fakeHash);
    expect(result.apkDownloadUrl, isNotNull);
  });

  test('UpdateService verifies file SHA-256 checksum accurately', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.init();

    final updateService = UpdateService(
      networkService: NetworkService(),
      storageService: storage,
    );

    final tempDir = await Directory.systemTemp.createTemp('bdboom_sha_test_');
    try {
      final sampleFile = File('${tempDir.path}/sample.apk');
      final bytes = utf8.encode('bdboom-apk-binary-payload');
      await sampleFile.writeAsBytes(bytes);

      final expectedHash = sha256.convert(bytes).toString();
      const wrongHash =
          '0000000000000000000000000000000000000000000000000000000000000000';

      expect(await updateService.verifyFileSha256(sampleFile, expectedHash), isTrue);
      expect(await updateService.verifyFileSha256(sampleFile, wrongHash), isFalse);
    } finally {
      await tempDir.delete(recursive: true);
    }
  });

  test('NetworkService throws friendly NetworkException on HTTP failure',
      () async {
    final mockClient = MockClient((_) async => http.Response('Server Error', 500));
    final networkService = NetworkService(client: mockClient);

    expect(
      () => networkService.fetchText(Uri.parse('https://example.com/list.m3u8')),
      throwsA(isA<NetworkException>()),
    );
  });
}
