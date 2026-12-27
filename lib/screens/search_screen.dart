import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import '../models/media_item.dart';
import '../providers/playlist_provider.dart';
import '../widgets/error_widget.dart';
import '../widgets/media_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  MediaType? _typeFilter;
  String _query = '';

  static const List<String> _suggestions = [
    'Bangla',
    'News',
    'Sports',
    'Natok',
    'Movie',
    'নাটক',
    'বাংলা',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playlist = context.watch<PlaylistProvider>();
    final allItems = playlist.allSearchableItems;
    final trimmed = _query.trim().toLowerCase();

    final results = allItems.where((item) {
      if (_typeFilter != null && item.type != _typeFilter) return false;
      if (trimmed.isEmpty) return false;
      return item.title.toLowerCase().contains(trimmed) ||
          item.category.toLowerCase().contains(trimmed) ||
          item.tvgName.toLowerCase().contains(trimmed);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: 'Search Live TV, Movies, বাংলা নাটক...',
            filled: false,
            border: InputBorder.none,
            focusedBorder: InputBorder.none,
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _controller.clear();
                      setState(() => _query = '');
                    },
                  )
                : null,
          ),
        ),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _typeFilter == null,
                  onSelected: (_) => setState(() => _typeFilter = null),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Live TV'),
                  selected: _typeFilter == MediaType.liveTv,
                  onSelected: (_) =>
                      setState(() => _typeFilter = MediaType.liveTv),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Movies'),
                  selected: _typeFilter == MediaType.movie,
                  onSelected: (_) =>
                      setState(() => _typeFilter = MediaType.movie),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Natok'),
                  selected: _typeFilter == MediaType.natok,
                  onSelected: (_) =>
                      setState(() => _typeFilter = MediaType.natok),
                ),
              ],
            ),
          ),
          Expanded(
            child: trimmed.isEmpty
                ? _buildSuggestions()
                : results.isEmpty
                    ? const BdbEmptyView(
                        title: 'No Matching Results',
                        subtitle: 'Try searching in English or Bengali.',
                        icon: Icons.search_off_rounded,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: results.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, index) {
                          final item = results[index];
                          return ListTile(
                            tileColor: AppTheme.cardBackground,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: SizedBox(
                                width: 52,
                                height: 52,
                                child: BdbNetworkImage(
                                  imageUrl: item.thumbnailUrl,
                                ),
                              ),
                            ),
                            title: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${item.type.name.toUpperCase()} • ${item.category}',
                              style: const TextStyle(
                                color: AppTheme.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.play_arrow_rounded,
                              color: AppTheme.accentRed,
                            ),
                            onTap: () {
                              Navigator.of(context).pushNamed(
                                AppRoutes.player,
                                arguments: PlayerRouteArgs(
                                  item: item,
                                  playlistContext: results,
                                ),
                              );
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quick Search Suggestions',
            style: TextStyle(
              color: AppTheme.primaryText,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _suggestions.map((tag) {
              return ActionChip(
                label: Text(tag),
                onPressed: () {
                  _controller.text = tag;
                  setState(() => _query = tag);
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
