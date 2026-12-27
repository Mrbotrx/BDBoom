import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import '../models/media_item.dart';
import '../providers/playlist_provider.dart';
import '../widgets/error_widget.dart';
import '../widgets/loading_widget.dart';
import '../widgets/media_card.dart';

class NatokScreen extends StatefulWidget {
  const NatokScreen({super.key});

  @override
  State<NatokScreen> createState() => _NatokScreenState();
}

class _NatokScreenState extends State<NatokScreen> {
  String _selectedCategory = 'All';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final playlist = context.watch<PlaylistProvider>();
    final natoks = playlist.natoks;

    final filtered = natoks.where((n) {
      final matchesCat =
          _selectedCategory == 'All' || n.category == _selectedCategory;
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          n.title.toLowerCase().contains(q) ||
          n.category.toLowerCase().contains(q);
      return matchesCat && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bangla Natok'),
        actions: [
          IconButton(
            tooltip: 'Refresh Natok',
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
                hintText: 'Search Bangla Natok & Telefilm...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          if (playlist.natokCategories.length > 1)
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: playlist.natokCategories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final cat = playlist.natokCategories[index];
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
    if (playlist.isLoading && playlist.natoks.isEmpty) {
      return const BdbLoadingView(message: 'Loading Bangla Natok...');
    }
    if (playlist.natoks.isEmpty && playlist.vodError != null) {
      return BdbErrorView(
        message: playlist.vodError!,
        onRetry: () => playlist.refreshVodCatalog(),
      );
    }
    if (filtered.isEmpty) {
      return const BdbEmptyView(
        title: 'No Natok Found',
        subtitle:
            'Only entries explicitly categorized as Natok or Telefilm appear here.',
        icon: Icons.theater_comedy_outlined,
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
        final natok = filtered[index];
        return MediaCard(
          item: natok,
          onTap: () {
            Navigator.of(context).pushNamed(
              AppRoutes.player,
              arguments: PlayerRouteArgs(
                item: natok,
                playlistContext: playlist.natoks,
              ),
            );
          },
        );
      },
    );
  }
}
