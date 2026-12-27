import '../models/media_item.dart';

class NatokService {
  static final RegExp _natokGroupPattern = RegExp(
    r'(natok|নাটক|telefilm|টেলিফিল্ম|bangla\s*drama|eid\s*natok|drama\s*serial)',
    caseSensitive: false,
  );

  static final RegExp _natokTitlePattern = RegExp(
    r'(\bnatok\b|নাটক|\btelefilm\b|টেলিফিল্ম)',
    caseSensitive: false,
  );

  bool isNatokItem(MediaItem item) {
    if (item.isLive) return false;
    final category = item.category.trim();
    if (_natokGroupPattern.hasMatch(category)) {
      return true;
    }
    if (_natokTitlePattern.hasMatch(item.title)) {
      return true;
    }
    return false;
  }

  ({List<MediaItem> movies, List<MediaItem> natoks}) partitionVodContent(
    List<MediaItem> vodItems,
  ) {
    final movies = <MediaItem>[];
    final natoks = <MediaItem>[];

    for (final item in vodItems) {
      if (isNatokItem(item)) {
        natoks.add(item.copyWith(type: MediaType.natok));
      } else {
        movies.add(item.copyWith(type: MediaType.movie));
      }
    }

    return (movies: movies, natoks: natoks);
  }

  List<String> extractNatokCategories(List<MediaItem> natoks) {
    final seen = <String>{};
    final categories = <String>['All'];
    for (final item in natoks) {
      final cat = item.category.trim();
      if (cat.isNotEmpty && seen.add(cat)) {
        categories.add(cat);
      }
    }
    return categories;
  }
}
