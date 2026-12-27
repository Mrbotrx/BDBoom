import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import '../models/media_item.dart';
import '../providers/favorite_provider.dart';
import '../widgets/error_widget.dart';
import '../widgets/media_card.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favProvider = context.watch<FavoriteProvider>();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Favorites'),
          bottom: const TabBar(
            indicatorColor: AppTheme.accentRed,
            labelColor: AppTheme.primaryText,
            unselectedLabelColor: AppTheme.secondaryText,
            tabs: [
              Tab(text: 'Channels'),
              Tab(text: 'Movies'),
              Tab(text: 'Natok'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _FavoriteGrid(
              items: favProvider.favoriteChannels,
              emptyTitle: 'No Favorite Channels',
            ),
            _FavoriteGrid(
              items: favProvider.favoriteMovies,
              emptyTitle: 'No Favorite Movies',
            ),
            _FavoriteGrid(
              items: favProvider.favoriteNatoks,
              emptyTitle: 'No Favorite Natok',
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteGrid extends StatelessWidget {
  const _FavoriteGrid({required this.items, required this.emptyTitle});

  final List<MediaItem> items;
  final String emptyTitle;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return BdbEmptyView(
        title: emptyTitle,
        subtitle: 'Tap the heart icon on any item to save it here.',
        icon: Icons.favorite_border_rounded,
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 14,
        crossAxisSpacing: 12,
        childAspectRatio: 0.65,
      ),
      itemCount: items.length,
      itemBuilder: (_, index) {
        final item = items[index];
        return MediaCard(
          item: item,
          onTap: () {
            Navigator.of(context).pushNamed(
              AppRoutes.player,
              arguments: PlayerRouteArgs(item: item, playlistContext: items),
            );
          },
        );
      },
    );
  }
}
