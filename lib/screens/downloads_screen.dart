import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import '../models/download_item.dart';
import '../providers/download_provider.dart';
import '../widgets/error_widget.dart';
import '../widgets/media_card.dart';

class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  @override
  Widget build(BuildContext context) {
    final downloadProvider = context.watch<DownloadProvider>();
    final items = downloadProvider.downloads;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Downloads'),
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.secondaryBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF282828)),
            ),
            child: Row(
              children: [
                const Icon(Icons.sd_storage_rounded, color: AppTheme.accentRed),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Private Offline Storage',
                        style: TextStyle(
                          color: AppTheme.primaryText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Used: ${_formatBytes(downloadProvider.usedStorageBytes)} • Safe from cache clearing',
                        style: const TextStyle(
                          color: AppTheme.secondaryText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const BdbEmptyView(
                    title: 'No Offline Downloads Yet',
                    subtitle:
                        'Direct MP4 movies and natok downloaded for offline playback appear here.',
                    icon: Icons.download_for_offline_outlined,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, index) {
                      final d = items[index];
                      return _DownloadTile(
                        item: d,
                        formatBytes: _formatBytes,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _DownloadTile extends StatelessWidget {
  const _DownloadTile({
    required this.item,
    required this.formatBytes,
  });

  final DownloadItem item;
  final String Function(int) formatBytes;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<DownloadProvider>();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 66,
              height: 88,
              child: BdbNetworkImage(imageUrl: item.mediaItem.thumbnailUrl),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.mediaItem.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.primaryText,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.errorMessage ??
                      '${item.status.name.toUpperCase()} • ${formatBytes(item.receivedBytes)}'
                          '${item.totalBytes > 0 ? ' / ${formatBytes(item.totalBytes)}' : ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: item.status == DownloadStatus.failed
                        ? const Color(0xFFFF6B6B)
                        : AppTheme.secondaryText,
                    fontSize: 12,
                  ),
                ),
                if (item.status == DownloadStatus.downloading ||
                    item.status == DownloadStatus.paused) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: item.totalBytes > 0 ? item.progress : null,
                    color: AppTheme.accentRed,
                    backgroundColor: AppTheme.secondaryBackground,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          if (item.status == DownloadStatus.completed)
            IconButton(
              tooltip: 'Play Offline',
              icon: const Icon(
                Icons.play_circle_fill_rounded,
                color: AppTheme.accentRed,
                size: 32,
              ),
              onPressed: () {
                Navigator.of(context).pushNamed(
                  AppRoutes.player,
                  arguments: PlayerRouteArgs(
                    item: item.mediaItem,
                    localFilePath: item.localFilePath,
                  ),
                );
              },
            )
          else if (item.status == DownloadStatus.downloading)
            IconButton(
              tooltip: 'Pause',
              icon: const Icon(Icons.pause_circle_rounded),
              onPressed: () => provider.pauseDownload(item.id),
            )
          else
            IconButton(
              tooltip: 'Resume / Retry',
              icon: const Icon(Icons.play_arrow_rounded),
              onPressed: () => provider.resumeDownload(item.id),
            ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => provider.deleteDownload(item.id),
          ),
        ],
      ),
    );
  }
}
