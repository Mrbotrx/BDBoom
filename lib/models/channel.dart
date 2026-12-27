import 'media_item.dart';

class Channel {
  const Channel({
    required this.id,
    required this.name,
    required this.logoUrl,
    required this.category,
    required this.streamUrl,
    this.tvgId = '',
    this.tvgName = '',
    this.metadata = const {},
  });

  final String id;
  final String name;
  final String logoUrl;
  final String category;
  final String streamUrl;
  final String tvgId;
  final String tvgName;
  final Map<String, String> metadata;

  MediaItem toMediaItem() {
    return MediaItem(
      id: id,
      title: name,
      streamUrl: streamUrl,
      type: MediaType.liveTv,
      thumbnailUrl: logoUrl,
      category: category,
      tvgId: tvgId,
      tvgName: tvgName,
      headers: metadata,
    );
  }

  factory Channel.fromMediaItem(MediaItem item) {
    return Channel(
      id: item.id,
      name: item.title,
      logoUrl: item.thumbnailUrl,
      category: item.category,
      streamUrl: item.streamUrl,
      tvgId: item.tvgId,
      tvgName: item.tvgName,
      metadata: item.headers,
    );
  }
}
