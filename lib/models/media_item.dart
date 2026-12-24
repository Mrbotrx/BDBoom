class MediaItem {
  final String id;
  final String title;
  final String? thumbnail;
  final String url;
  final String? groupTitle;
  final String? tvgLogo;
  final String? tvgName;
  final bool isLive;
  final String sourceType; // 'live', 'movie', 'natok'

  MediaItem({
    required this.id,
    required this.title,
    this.thumbnail,
    required this.url,
    this.groupTitle,
    this.tvgLogo,
    this.tvgName,
    this.isLive = false,
    required this.sourceType,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'thumbnail': thumbnail,
        'url': url,
        'groupTitle': groupTitle,
        'tvgLogo': tvgLogo,
        'tvgName': tvgName,
        'isLive': isLive,
        'sourceType': sourceType,
      };

  factory MediaItem.fromJson(Map<String, dynamic> json) => MediaItem(
        id: json['id'] as String,
        title: json['title'] as String,
        thumbnail: json['thumbnail'] as String?,
        url: json['url'] as String,
        groupTitle: json['groupTitle'] as String?,
        tvgLogo: json['tvgLogo'] as String?,
        tvgName: json['tvgName'] as String?,
        isLive: json['isLive'] as bool? ?? false,
        sourceType: json['sourceType'] as String? ?? 'movie',
      );
}
