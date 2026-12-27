import 'package:material_ui/material_ui.dart';

import '../models/media_item.dart';
import '../screens/about_screen.dart';
import '../screens/favorites_screen.dart';
import '../screens/player_screen.dart';
import '../screens/search_screen.dart';
import '../screens/settings_screen.dart';

class AppRoutes {
  static const String root = '/';
  static const String search = '/search';
  static const String favorites = '/favorites';
  static const String settings = '/settings';
  static const String about = '/about';
  static const String player = '/player';

  static Route<dynamic> onGenerateRoute(
    RouteSettings settingsRoute,
    Widget rootScreen,
  ) {
    switch (settingsRoute.name) {
      case root:
        return MaterialPageRoute(builder: (_) => rootScreen);
      case search:
        return MaterialPageRoute(builder: (_) => const SearchScreen());
      case favorites:
        return MaterialPageRoute(builder: (_) => const FavoritesScreen());
      case settings:
        return MaterialPageRoute(builder: (_) => const SettingsScreen());
      case about:
        return MaterialPageRoute(builder: (_) => const AboutScreen());
      case player:
        final args = settingsRoute.arguments;
        if (args is PlayerRouteArgs) {
          return MaterialPageRoute(
            builder: (_) => PlayerScreen(
              item: args.item,
              playlistContext: args.playlistContext,
              localFilePath: args.localFilePath,
            ),
          );
        }
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(child: Text('Unable to open player')),
          ),
        );
      default:
        return MaterialPageRoute(builder: (_) => rootScreen);
    }
  }
}

class PlayerRouteArgs {
  const PlayerRouteArgs({
    required this.item,
    this.playlistContext = const [],
    this.localFilePath,
  });

  final MediaItem item;
  final List<MediaItem> playlistContext;
  final String? localFilePath;
}
