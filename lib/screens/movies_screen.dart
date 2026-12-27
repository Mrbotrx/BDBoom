import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import '../models/media_item.dart';
import '../providers/download_provider.dart';
import '../providers/favorite_provider.dart';
import '../providers/playlist_provider.dart';
import '../widgets/error_widget.dart';
import '../widgets/loading_widget.dart';
import '../widgets/media_card.dart';

class MoviesScreen extends StatefulWidget {
  const MoviesScreen({super.key});

  @override
  State<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen> {
  String _selectedCategory = 'All';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final playlist = context.watch<PlaylistProvider>();
    final movies = playlist.movies;

    final filtered = movies.where((m) {
      final matchesCat =
          _selectedCategory == 'All' || m.category == _selectedCategory;
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          m.title.toLowerCase().contains(q) ||
          m.category.toLowerCase().contains(q);
      return matchesCat && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Movies'),
        actions: [
          IconButton(
            tooltip: 'Refresh Movies',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => playlist.refreshVodCatalog(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search movies...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          if (playlist.movieCategories.length > 1)
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: playlist.movieCategories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final cat = playlist.movieCategories[index];
                  return ChoiceChip(
                    label: Text(cat),
                    selected: cat == _selectedCategory,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  );
                },
              ),
            ),
          const SizedBox(height: 10),
          Expanded(
            child: RefreshIndicator(
              color: AppTheme.accentRed,
              onRefresh: () => playlist.refreshVodCatalog(),
              child: _buildBody(context, playlist, filtered),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    PlaylistProvider playlist,
    List<MediaItem> filtered,
  ) {
    if (playlist.isLoading && playlist.movies.isEmpty) {
      return const BdbLoadingView(message: 'Loading Movies...');
    }
    if (playlist.movies.isEmpty && playlist.vodError != null) {
      return BdbErrorView(
        message: playlist.vodError!,
        onRetry: () => playlist.refreshVodCatalog(),
      );
    }
    if (filtered.isEmpty) {
      return const BdbEmptyView(
        title: 'No Movies Found',
        subtitle: 'Try selecting another category.',
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 14,
        crossAxisSpacing: 12,
        childAspectRatio: 0.62,
      ),
      itemCount: filtered.length,
      itemBuilder: (_, index) {
        final movie = filtered[index];
        return MediaCard(
          item: movie,
          onTap: () => _showMovieDetailsSheet(context, movie, playlist.movies),
        );
      },
    );
  }

  void _showMovieDetailsSheet(
    BuildContext context,
    MediaItem movie,
    List<MediaItem> allMovies,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.secondaryBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        final isFav = sheetCtx.watch<FavoriteProvider>().isFavorite(movie);
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 90,
                      height: 125,
                      child: BdbNetworkImage(imageUrl: movie.thumbnailUrl),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          movie.title,
                          style: const TextStyle(
                            color: AppTheme.primaryText,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Chip(label: Text(movie.category)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(sheetCtx).pop();
                        Navigator.of(context).pushNamed(
                          AppRoutes.player,
                          arguments: PlayerRouteArgs(
                            item: movie,
                            playlistContext: allMovies,
                          ),
                        );
                      },
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Watch Now'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filledTonal(
                    onPressed: () =>
                        sheetCtx.read<FavoriteProvider>().toggleFavorite(movie),
                    icon: Icon(
                      isFav
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: isFav ? AppTheme.accentRed : AppTheme.primaryText,
                    ),
                  ),
                  if (movie.isDirectDownloadable) ...[
                    const SizedBox(width: 6),
                    IconButton.filledTonal(
                      tooltip: 'Download MP4',
                      onPressed: () async {
                        final err = await sheetCtx
                            .read<DownloadProvider>()
                            .enqueueDownload(movie);
                        if (!context.mounted) return;
                        Navigator.of(sheetCtx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              err ?? 'Added "${movie.title}" to Downloads.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.download_rounded),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
