enum MediaType {
  liveTv,
  movie,
  natok,
}

class MediaItem {
  const MediaItem({
    required this.id,
    required this.title,
    required this.streamUrl,
    required this.type,
    this.thumbnailUrl = '',
    this.category = 'General',
    this.tvgId = '',
    this.tvgName = '',
    this.language = '',
    this.headers = const {},
    this.hasDrm = false,
  });

  final String id;
  final String title;
  final String streamUrl;
  final MediaType type;
  final String thumbnailUrl;
  final String category;
  final String tvgId;
  final String tvgName;
  final String language;
  final Map<String, String> headers;
  final bool hasDrm;

  bool get isLive => type == MediaType.liveTv;

  bool get isDirectDownloadable {
    if (isLive || hasDrm) return false;
    final lower = streamUrl.toLowerCase();
    if (lower.contains('.m3u8') || lower.contains('.mpd')) return false;
    return lower.contains('.mp4') ||
        lower.contains('.mkv') ||
        lower.contains('.mov');
  }

  MediaItem copyWith({
    String? id,
    String? title,
    String? streamUrl,
    MediaType? type,
    String? thumbnailUrl,
    String? category,
    String? tvgId,
    String? tvgName,
    String? language,
    Map<String, String>? headers,
    bool? hasDrm,
  }) {
    return MediaItem(
      id: id ?? this.id,
      title: title ?? this.title,
      streamUrl: streamUrl ?? this.streamUrl,
      type: type ?? this.type,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      category: category ?? this.category,
      tvgId: tvgId ?? this.tvgId,
      tvgName: tvgName ?? this.tvgName,
      language: language ?? this.language,
      headers: headers ?? this.headers,
      hasDrm: hasDrm ?? this.hasDrm,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'streamUrl': streamUrl,
      'type': type.name,
      'thumbnailUrl': thumbnailUrl,
      'category': category,
      'tvgId': tvgId,
      'tvgName': tvgName,
      'language': language,
      'headers': headers,
      'hasDrm': hasDrm,
    };
  }

  factory MediaItem.fromJson(Map<String, dynamic> json) {
    final typeName = (json['type'] as String?) ?? 'movie';
    final mediaType = MediaType.values.firstWhere(
      (e) => e.name == typeName,
      orElse: () => MediaType.movie,
    );

    final rawHeaders = json['headers'];
    final parsedHeaders = <String, String>{};
    if (rawHeaders is Map) {
      rawHeaders.forEach((key, value) {
        if (key != null && value != null) {
          parsedHeaders[key.toString()] = value.toString();
        }
      });
    }

    return MediaItem(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Untitled',
      streamUrl: (json['streamUrl'] as String?) ?? '',
      type: mediaType,
      thumbnailUrl: (json['thumbnailUrl'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'General',
      tvgId: (json['tvgId'] as String?) ?? '',
      tvgName: (json['tvgName'] as String?) ?? '',
      language: (json['language'] as String?) ?? '',
      headers: parsedHeaders,
      hasDrm: (json['hasDrm'] as bool?) ?? false,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MediaItem && other.id == id && other.streamUrl == streamUrl;
  }

  @override
  int get hashCode => Object.hash(id, streamUrl);
}

class ContinueWatchingItem {
  const ContinueWatchingItem({
    required this.contentId,
    required this.mediaItem,
    required this.positionMs,
    required this.durationMs,
    required this.lastWatchedAt,
  });

  final String contentId;
  final MediaItem mediaItem;
  final int positionMs;
  final int durationMs;
  final DateTime lastWatchedAt;

  double get progress {
    if (durationMs <= 0) return 0.0;
    return (positionMs / durationMs).clamp(0.0, 1.0);
  }

  Map<String, dynamic> toJson() {
    return {
      'contentId': contentId,
      'mediaItem': mediaItem.toJson(),
      'positionMs': positionMs,
      'durationMs': durationMs,
      'lastWatchedAt': lastWatchedAt.toIso8601String(),
    };
  }

  factory ContinueWatchingItem.fromJson(Map<String, dynamic> json) {
    return ContinueWatchingItem(
      contentId: (json['contentId'] as String?) ?? '',
      mediaItem: MediaItem.fromJson(
        Map<String, dynamic>.from(json['mediaItem'] as Map),
      ),
      positionMs: (json['positionMs'] as num?)?.toInt() ?? 0,
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
      lastWatchedAt: DateTime.tryParse((json['lastWatchedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}
