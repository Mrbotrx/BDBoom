import 'media_item.dart';

enum PlaylistType {
  liveTv,
  movies,
}

class Playlist {
  const Playlist({
    required this.type,
    required this.items,
    required this.categories,
    required this.fetchedAt,
  });

  final PlaylistType type;
  final List<MediaItem> items;
  final List<String> categories;
  final DateTime fetchedAt;

  bool get isEmpty => items.isEmpty;
}
