import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import '../models/media_item.dart';
import '../providers/playlist_provider.dart';
import '../widgets/channel_card.dart';
import '../widgets/error_widget.dart';
import '../widgets/loading_widget.dart';

class LiveTvScreen extends StatefulWidget {
  const LiveTvScreen({super.key});

  @override
  State<LiveTvScreen> createState() => _LiveTvScreenState();
}

class _LiveTvScreenState extends State<LiveTvScreen> {
  String _selectedCategory = 'All';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final playlist = context.watch<PlaylistProvider>();
    final channels = playlist.liveChannels;

    final filtered = channels.where((ch) {
      final matchesCategory =
          _selectedCategory == 'All' || ch.category == _selectedCategory;
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          ch.title.toLowerCase().contains(q) ||
          ch.category.toLowerCase().contains(q);
      return matchesCategory && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live TV'),
        actions: [
          IconButton(
            tooltip: 'Refresh Channels',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => playlist.refreshLiveTv(),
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
                hintText: 'Search TV channels (Bangla / English)...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          if (playlist.liveCategories.length > 1)
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: playlist.liveCategories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final cat = playlist.liveCategories[index];
                  final selected = cat == _selectedCategory;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  );
                },
              ),
            ),
          const SizedBox(height: 10),
          Expanded(
            child: RefreshIndicator(
              color: AppTheme.accentRed,
              onRefresh: () => playlist.refreshLiveTv(),
              child: _buildContent(context, playlist, filtered),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    PlaylistProvider playlist,
    List<MediaItem> filtered,
  ) {
    if (playlist.isLoading && playlist.liveChannels.isEmpty) {
      return const BdbLoadingView(message: 'Loading Live TV channels...');
    }

    if (playlist.liveChannels.isEmpty && playlist.liveError != null) {
      return BdbErrorView(
        message: playlist.liveError!,
        onRetry: () => playlist.refreshLiveTv(),
      );
    }

    if (filtered.isEmpty) {
      return const BdbEmptyView(
        title: 'No Channels Found',
        subtitle: 'Try another category or search term.',
        icon: Icons.live_tv_outlined,
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemCount: filtered.length,
      itemBuilder: (_, index) {
        final channel = filtered[index];
        return ChannelCard(
          channel: channel,
          onTap: () {
            Navigator.of(context).pushNamed(
              AppRoutes.player,
              arguments: PlayerRouteArgs(
                item: channel,
                playlistContext: playlist.liveChannels,
              ),
            );
          },
        );
      },
    );
  }
}
