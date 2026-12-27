import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/theme.dart';
import '../models/app_version.dart';
import '../providers/app_provider.dart';

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({super.key, required this.updateResult});

  final UpdateCheckResult updateResult;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _isDownloading = false;
  double _progress = 0.0;
  String? _errorMessage;
  String? _statusMessage;
  CancelToken? _cancelToken;

  Future<void> _startUpdate() async {
    final updateService = context.read<AppProvider>().updateService;
    setState(() {
      _isDownloading = true;
      _errorMessage = null;
      _progress = 0.0;
      _statusMessage = 'Downloading verified APK...';
      _cancelToken = CancelToken();
    });

    try {
      final canInstall = await updateService.canRequestPackageInstalls();
      if (!canInstall) {
        await updateService.openUnknownSourcesSettings();
        if (!mounted) return;
        setState(() {
          _isDownloading = false;
          _statusMessage =
              'Please allow "Install unknown apps" for BDBoom, then tap Update Now again.';
        });
        return;
      }

      final apkFile = await updateService.downloadAndVerifyApk(
        widget.updateResult,
        cancelToken: _cancelToken,
        onProgress: (p) {
          if (mounted) {
            setState(() => _progress = p);
          }
        },
      );

      if (!mounted) return;
      setState(() => _statusMessage = 'SHA-256 verified. Launching installer...');

      final installStatus = await updateService.launchInstaller(apkFile);
      if (!mounted) return;

      if (installStatus == 'cancelled') {
        setState(() {
          _isDownloading = false;
          _statusMessage = 'Installation cancelled by user.';
        });
      } else {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isDownloading = false;
        _errorMessage = e.toString();
        _statusMessage = null;
      });
    }
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.updateResult;
    return PopScope(
      canPop: !u.isMandatory && !_isDownloading,
      child: AlertDialog(
        backgroundColor: AppTheme.secondaryBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.system_update_rounded, color: AppTheme.accentRed),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                u.isMandatory ? 'Mandatory Update Required' : 'Update Available',
                style: const TextStyle(color: AppTheme.primaryText, fontSize: 18),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Current: v${u.currentVersion}  •  Latest: v${u.latestVersion}',
                style: const TextStyle(
                  color: AppTheme.secondaryText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'What\'s New:',
                style: TextStyle(
                  color: AppTheme.primaryText,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.cardBackground,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  u.releaseNotes,
                  style: const TextStyle(color: AppTheme.secondaryText, fontSize: 12),
                ),
              ),
              if (_isDownloading) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: _progress > 0 ? _progress : null,
                  color: AppTheme.accentRed,
                  backgroundColor: AppTheme.cardBackground,
                ),
                const SizedBox(height: 8),
                Text(
                  '${(_progress * 100).toStringAsFixed(0)}%  ${_statusMessage ?? ''}',
                  style: const TextStyle(color: AppTheme.primaryText, fontSize: 12),
                ),
              ],
              if (_statusMessage != null && !_isDownloading) ...[
                const SizedBox(height: 12),
                Text(
                  _statusMessage!,
                  style: const TextStyle(color: Colors.amberAccent, fontSize: 12),
                ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: const TextStyle(color: Color(0xFFFF6B6B), fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        actions: [
          if (!u.isMandatory && !_isDownloading)
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Later',
                style: TextStyle(color: AppTheme.secondaryText),
              ),
            ),
          if (_isDownloading)
            TextButton(
              onPressed: () {
                _cancelToken?.cancel();
                setState(() => _isDownloading = false);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppTheme.secondaryText),
              ),
            )
          else
            ElevatedButton(
              onPressed: _startUpdate,
              child: const Text('Update Now'),
            ),
        ],
      ),
    );
  }
}
