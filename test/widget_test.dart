import 'package:bdboom/app/app.dart';
import 'package:bdboom/providers/app_provider.dart';
import 'package:bdboom/providers/download_provider.dart';
import 'package:bdboom/providers/favorite_provider.dart';
import 'package:bdboom/providers/playlist_provider.dart';
import 'package:bdboom/services/download_service.dart';
import 'package:bdboom/services/live_tv_service.dart';
import 'package:bdboom/services/media_source_service.dart';
import 'package:bdboom/services/movie_service.dart';
import 'package:bdboom/services/natok_service.dart';
import 'package:bdboom/services/network_service.dart';
import 'package:bdboom/services/playlist_service.dart';
import 'package:bdboom/services/storage_service.dart';
import 'package:bdboom/services/update_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('BDBoomApp renders main bottom navigation shell', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.init();

    final mockClient = MockClient((_) async => http.Response('', 200));
    final network = NetworkService(client: mockClient);
    final source = MediaSourceService();
    final playlistService = PlaylistService(networkService: network);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AppProvider(
              storageService: storage,
              updateService: UpdateService(
                networkService: network,
                storageService: storage,
              ),
            ),
          ),
          ChangeNotifierProvider(
            create: (_) => PlaylistProvider(
              liveTvService: LiveTvService(
                playlistService: playlistService,
                sourceService: source,
              ),
              movieService: MovieService(
                playlistService: playlistService,
                sourceService: source,
              ),
              natokService: NatokService(),
              storageService: storage,
            ),
          ),
          ChangeNotifierProvider(
            create: (_) => FavoriteProvider(storageService: storage),
          ),
          ChangeNotifierProvider(
            create: (_) => DownloadProvider(
              downloadService: DownloadService(storageService: storage),
            ),
          ),
        ],
        child: const BDBoomApp(),
      ),
    );

    await tester.pump();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Live TV'), findsOneWidget);
    expect(find.text('Movies'), findsOneWidget);
    expect(find.text('Natok'), findsOneWidget);
    expect(find.text('Downloads'), findsOneWidget);
  });
}
