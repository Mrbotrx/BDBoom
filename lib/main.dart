import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'providers/app_provider.dart';
import 'providers/download_provider.dart';
import 'providers/favorite_provider.dart';
import 'providers/playlist_provider.dart';
import 'services/download_service.dart';
import 'services/live_tv_service.dart';
import 'services/media_source_service.dart';
import 'services/movie_service.dart';
import 'services/natok_service.dart';
import 'services/network_service.dart';
import 'services/playlist_service.dart';
import 'services/storage_service.dart';
import 'services/update_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF080808),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final storageService = StorageService();
  await storageService.init();

  final networkService = NetworkService();
  final sourceService = MediaSourceService();
  final playlistService = PlaylistService(networkService: networkService);
  final liveTvService = LiveTvService(
    playlistService: playlistService,
    sourceService: sourceService,
  );
  final movieService = MovieService(
    playlistService: playlistService,
    sourceService: sourceService,
  );
  final natokService = NatokService();
  final downloadService = DownloadService(storageService: storageService);
  final updateService = UpdateService(
    networkService: networkService,
    storageService: storageService,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppProvider>(
          create: (_) => AppProvider(
            storageService: storageService,
            updateService: updateService,
          )..initialize(),
        ),
        ChangeNotifierProvider<PlaylistProvider>(
          create: (_) => PlaylistProvider(
            liveTvService: liveTvService,
            movieService: movieService,
            natokService: natokService,
            storageService: storageService,
          )..loadAllPlaylists(),
        ),
        ChangeNotifierProvider<FavoriteProvider>(
          create: (_) => FavoriteProvider(storageService: storageService)..load(),
        ),
        ChangeNotifierProvider<DownloadProvider>(
          create: (_) => DownloadProvider(downloadService: downloadService)..init(),
        ),
      ],
      child: const BDBoomApp(),
    ),
  );
}
