import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../models/media_item.dart';
import 'network_service.dart';

class PlaylistService {
  PlaylistService({required NetworkService networkService})
      : _networkService = networkService;

  final NetworkService _networkService;

  static final RegExp _attrRegex = RegExp(
    r'([a-zA-Z0-9_-]+)\s*=\s*(?:"([^"]*)"|' + r"'([^']*)'|([^\s,]+))",
  );

  Future<String> fetchRawPlaylist(Uri sourceUri) async {
    return _networkService.fetchText(sourceUri);
  }

  Future<List<MediaItem>> parsePlaylist(
    String rawContent, {
    required MediaType defaultType,
    Uri? baseUri,
  }) async {
    if (rawContent.trim().isEmpty) {
      return [];
    }

    final normalized = rawContent.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final lines = const LineSplitter().convert(normalized);

    final results = <MediaItem>[];
    final seenStreamUrls = <String>{};

    String? pendingExtInf;
    final pendingHeaders = <String, String>{};
    bool pendingDrm = false;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;

      if (line.startsWith('#EXTM3U')) {
        continue;
      }

      if (line.startsWith('#EXTINF:')) {
        pendingExtInf = line;
        continue;
      }

      if (line.startsWith('#EXTVLCOPT:')) {
        final opt = line.substring('#EXTVLCOPT:'.length).trim();
        final eqIndex = opt.indexOf('=');
        if (eqIndex > 0) {
          final key = opt.substring(0, eqIndex).trim().toLowerCase();
          final val = opt.substring(eqIndex + 1).trim();
          if (key == 'http-user-agent' && val.isNotEmpty) {
            pendingHeaders['User-Agent'] = val;
          } else if (key == 'http-referrer' && val.isNotEmpty) {
            pendingHeaders['Referer'] = val;
          }
        }
        continue;
      }

      if (line.startsWith('#KODIPROP:')) {
        final prop = line.substring('#KODIPROP:'.length).trim().toLowerCase();
        if (prop.contains('license_type') || prop.contains('license_key')) {
          pendingDrm = true;
        }
        continue;
      }

      if (line.startsWith('#')) {
        continue;
      }

      try {
        final resolvedStreamUrl = _resolveUrl(line, baseUri);
        if (resolvedStreamUrl == null) {
          pendingExtInf = null;
          pendingHeaders.clear();
          pendingDrm = false;
          continue;
        }

        final dedupeKey = resolvedStreamUrl.toLowerCase();
        if (seenStreamUrls.contains(dedupeKey)) {
          pendingExtInf = null;
          pendingHeaders.clear();
          pendingDrm = false;
          continue;
        }

        final parsed = _parseExtInf(
          pendingExtInf,
          resolvedStreamUrl: resolvedStreamUrl,
          defaultType: defaultType,
          baseUri: baseUri,
          headers: Map<String, String>.from(pendingHeaders),
          hasDrm: pendingDrm,
        );

        seenStreamUrls.add(dedupeKey);
        results.add(parsed);
      } catch (_) {
        // Skip malformed entry safely without crashing parser.
      } finally {
        pendingExtInf = null;
        pendingHeaders.clear();
        pendingDrm = false;
      }
    }

    return results;
  }

  MediaItem _parseExtInf(
    String? extInfLine, {
    required String resolvedStreamUrl,
    required MediaType defaultType,
    Uri? baseUri,
    required Map<String, String> headers,
    required bool hasDrm,
  }) {
    String tvgId = '';
    String tvgName = '';
    String tvgLogo = '';
    String groupTitle = 'General';
    String language = '';
    String displayTitle = '';

    if (extInfLine != null && extInfLine.isNotEmpty) {
      final commaIndex = _findMetadataCommaIndex(extInfLine);
      final metaSection =
          commaIndex >= 0 ? extInfLine.substring(0, commaIndex) : extInfLine;
      displayTitle =
          commaIndex >= 0 ? extInfLine.substring(commaIndex + 1).trim() : '';

      for (final match in _attrRegex.allMatches(metaSection)) {
        final key = (match.group(1) ?? '').toLowerCase();
        final value =
            (match.group(2) ?? match.group(3) ?? match.group(4) ?? '').trim();
        if (value.isEmpty) continue;

        switch (key) {
          case 'tvg-id':
            tvgId = value;
            break;
          case 'tvg-name':
            tvgName = value;
            break;
          case 'tvg-logo':
            tvgLogo = _resolveUrl(value, baseUri) ?? '';
            break;
          case 'group-title':
            groupTitle = value;
            break;
          case 'tvg-language':
            language = value;
            break;
        }
      }
    }

    final finalTitle = displayTitle.isNotEmpty
        ? displayTitle
        : (tvgName.isNotEmpty
            ? tvgName
            : _fallbackTitleFromUrl(resolvedStreamUrl));

    final stableId = sha256
        .convert(utf8.encode('${defaultType.name}:$resolvedStreamUrl'))
        .toString()
        .substring(0, 16);

    return MediaItem(
      id: stableId,
      title: finalTitle,
      streamUrl: resolvedStreamUrl,
      type: defaultType,
      thumbnailUrl: tvgLogo,
      category: groupTitle.isEmpty ? 'General' : groupTitle,
      tvgId: tvgId,
      tvgName: tvgName,
      language: language,
      headers: headers,
      hasDrm: hasDrm,
    );
  }

  int _findMetadataCommaIndex(String line) {
    bool inDoubleQuote = false;
    bool inSingleQuote = false;
    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"' && !inSingleQuote) {
        inDoubleQuote = !inDoubleQuote;
      } else if (ch == "'" && !inDoubleQuote) {
        inSingleQuote = !inSingleQuote;
      } else if (ch == ',' && !inDoubleQuote && !inSingleQuote) {
        return i;
      }
    }
    return -1;
  }

  String? _resolveUrl(String rawUrl, Uri? baseUri) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    final parsed = Uri.tryParse(trimmed);
    if (parsed == null) return null;

    if (parsed.hasScheme) {
      final scheme = parsed.scheme.toLowerCase();
      if ((scheme == 'http' || scheme == 'https') && parsed.host.isNotEmpty) {
        return parsed.toString();
      }
      return null;
    }

    if (baseUri != null) {
      final resolved = baseUri.resolveUri(parsed);
      final scheme = resolved.scheme.toLowerCase();
      if ((scheme == 'http' || scheme == 'https') && resolved.host.isNotEmpty) {
        return resolved.toString();
      }
    }
    return null;
  }

  String _fallbackTitleFromUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      final last = uri.pathSegments.last;
      if (last.isNotEmpty) {
        return last.split('.').first;
      }
    }
    return 'BDBoom Stream';
  }

  List<String> extractCategories(List<MediaItem> items) {
    final seen = <String>{};
    final categories = <String>['All'];
    for (final item in items) {
      final cat = item.category.trim();
      if (cat.isNotEmpty && seen.add(cat)) {
        categories.add(cat);
      }
    }
    return categories;
  }
}
