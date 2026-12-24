import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app/app.dart';
import 'providers/app_provider.dart';
import 'providers/playlist_provider.dart';
import 'providers/favorite_provider.dart';
import 'providers/download_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // App Provider ইনিশিয়ালাইজ করুন
  final appProvider = AppProvider();
  await appProvider.init();

  final playlistProvider = PlaylistProvider();
  final favoriteProvider = FavoriteProvider();
  final downloadProvider = DownloadProvider();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appProvider),
        ChangeNotifierProvider.value(value: playlistProvider),
        ChangeNotifierProvider.value(value: favoriteProvider),
        ChangeNotifierProvider.value(value: downloadProvider),
      ],
      child: const BDBoomApp(),
    ),
  );
}
