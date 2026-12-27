import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import '../models/media_item.dart';
import '../providers/app_provider.dart';
import '../providers/favorite_provider.dart';
import '../providers/playlist_provider.dart';
import '../widgets/channel_card.dart';
import '../widgets/error_widget.dart';
import '../widgets/featured_banner.dart';
import '../widgets/loading_widget.dart';
import '../widgets/media_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openPlayer(
    BuildContext context,
    MediaItem item,
    List<MediaItem> playlistContext,
  ) {
    Navigator.of(context).pushNamed(
      AppRoutes.player,
      arguments: PlayerRouteArgs(item: item, playlistContext: playlistContext),
    );
  }

  @override
  Widget build(BuildContext context) {
    final playlistProvider = context.watch<PlaylistProvider>();
    final favoriteProvider = context.watch<FavoriteProvider>();

    final hasNoContent = playlistProvider.liveChannels.isEmpty &&
        playlistProvider.movies.isEmpty &&
        playlistProvider.natoks.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/images/logo.png',
              width: 30,
              height: 30,
              errorBuilder: (_, _, _) => const Icon(
                Icons.play_circle_filled_rounded,
                color: AppTheme.accentRed,
              ),
            ),
            const SizedBox(width: 10),
            const Text('BDBoom'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.search),
          ),
          IconButton(
            tooltip: 'Favorites',
            icon: const Icon(Icons.favorite_outline_rounded),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.favorites),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.settings),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.accentRed,
        onRefresh: () =>
            context.read<PlaylistProvider>().loadAllPlaylists(forceRefresh: true),
        child: _buildBody(context, playlistProvider, favoriteProvider, hasNoContent),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    PlaylistProvider playlist,
    FavoriteProvider favorites,
    bool hasNoContent,
  ) {
    if (playlist.isLoading && hasNoContent) {
      return ListView(
        children: const [
          SizedBox(height: 12),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: BdbShimmerBox(width: double.infinity, height: 210, borderRadius: 16),
          ),
          SizedBox(height: 24),
          BdbHorizontalSkeleton(isSquare: true),
          SizedBox(height: 24),
          BdbHorizontalSkeleton(),
        ],
      );
    }

    if (hasNoContent &&
        (playlist.liveError != null || playlist.vodError != null)) {
      return BdbErrorView(
        message: playlist.liveError ??
            playlist.vodError ??
            'Unable to load playlists right now.',
        onRetry: () => playlist.loadAllPlaylists(forceRefresh: true),
      );
    }

    if (hasNoContent) {
      return const BdbEmptyView(
        title: 'No Entertainment Content Available',
        subtitle: 'Pull down to refresh your playlists.',
      );
    }

    final popularMovies = playlist.movies.take(12).toList();
    final latestMovies = playlist.movies.reversed.take(12).toList();
    final banglaNatok = playlist.natoks.take(12).toList();
    final recentlyAdded = [
      ...playlist.natoks.take(5),
      ...playlist.movies.take(5),
    ];

    return ListView(
      padding: const EdgeInsets.only(top: 12, bottom: 28),
      children: [
        if (playlist.featuredItems.isNotEmpty) ...[
          FeaturedBanner(
            items: playlist.featuredItems,
            onPlay: (item) => _openPlayer(
              context,
              item,
              item.isLive ? playlist.liveChannels : playlist.movies,
            ),
          ),
          const SizedBox(height: 22),
        ],
        if (playlist.continueWatching.isNotEmpty) ...[
          const _SectionHeader(title: 'Continue Watching'),
          SizedBox(
            height: 205,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: playlist.continueWatching.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, index) {
                final cw = playlist.continueWatching[index];
                return MediaCard(
                  item: cw.mediaItem,
                  progress: cw.progress,
                  onTap: () => _openPlayer(context, cw.mediaItem, playlist.movies),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
        ],
        if (playlist.liveChannels.isNotEmpty) ...[
          _SectionHeader(
            title: 'Live TV',
            onSeeAll: () => context.read<AppProvider>().setNavIndex(1),
          ),
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: playlist.liveChannels.take(14).length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, index) {
                final ch = playlist.liveChannels[index];
                return ChannelCard(
                  channel: ch,
                  compact: true,
                  onTap: () => _openPlayer(context, ch, playlist.liveChannels),
                );
              },
            ),
          ),
          const SizedBox(height: 22),
        ],
        if (popularMovies.isNotEmpty) ...[
          _SectionHeader(
            title: 'Popular Movies',
            onSeeAll: () => context.read<AppProvider>().setNavIndex(2),
          ),
          _horizontalMediaRow(
            context,
            items: popularMovies,
            playlistContext: playlist.movies,
          ),
          const SizedBox(height: 22),
        ],
        if (latestMovies.isNotEmpty) ...[
          _SectionHeader(
            title: 'Latest Movies',
            onSeeAll: () => context.read<AppProvider>().setNavIndex(2),
          ),
          _horizontalMediaRow(
            context,
            items: latestMovies,
            playlistContext: playlist.movies,
          ),
          const SizedBox(height: 22),
        ],
        if (banglaNatok.isNotEmpty) ...[
          _SectionHeader(
            title: 'Bangla Natok',
            onSeeAll: () => context.read<AppProvider>().setNavIndex(3),
          ),
          _horizontalMediaRow(
            context,
            items: banglaNatok,
            playlistContext: playlist.natoks,
          ),
          const SizedBox(height: 22),
        ],
        if (recentlyAdded.isNotEmpty) ...[
          const _SectionHeader(title: 'Recently Added'),
          _horizontalMediaRow(
            context,
            items: recentlyAdded,
            playlistContext: recentlyAdded,
          ),
          const SizedBox(height: 22),
        ],
        if (favorites.favorites.isNotEmpty) ...[
          _SectionHeader(
            title: 'Your Favorites',
            onSeeAll: () => Navigator.of(context).pushNamed(AppRoutes.favorites),
          ),
          _horizontalMediaRow(
            context,
            items: favorites.favorites.take(12).toList(),
            playlistContext: favorites.favorites,
          ),
        ],
      ],
    );
  }

  Widget _horizontalMediaRow(
    BuildContext context, {
    required List<MediaItem> items,
    required List<MediaItem> playlistContext,
  }) {
    return SizedBox(
      height: 205,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, index) {
          final item = items[index];
          return MediaCard(
            item: item,
            onTap: () => _openPlayer(context, item, playlistContext),
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.onSeeAll});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 12, 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: AppTheme.accentRed,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              child: const Text(
                'See All',
                style: TextStyle(color: AppTheme.accentRed, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}
