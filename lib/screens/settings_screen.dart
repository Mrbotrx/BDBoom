import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import '../providers/app_provider.dart';
import '../providers/playlist_provider.dart';
import '../widgets/update_dialog.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = context.watch<AppProvider>();
    final lastCheck = appProvider.lastUpdateCheck;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionCard(
            title: 'Playback & Updates',
            children: [
              SwitchListTile(
                activeThumbColor: AppTheme.accentRed,
                title: const Text('Auto Landscape in Player'),
                subtitle: const Text(
                  'Automatically switch to landscape during video playback',
                ),
                value: appProvider.preferLandscape,
                onChanged: (v) => appProvider.setPreferLandscape(v),
              ),
              SwitchListTile(
                activeThumbColor: AppTheme.accentRed,
                title: const Text('Check Updates on Startup'),
                subtitle: Text(
                  lastCheck == null
                      ? 'Checks official BDBoom releases automatically'
                      : 'Last checked: ${lastCheck.toLocal().toString().split('.').first}',
                ),
                value: appProvider.autoCheckUpdates,
                onChanged: (v) => appProvider.setAutoCheckUpdates(v),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Content & Maintenance',
            children: [
              ListTile(
                leading: const Icon(Icons.refresh_rounded, color: AppTheme.accentRed),
                title: const Text('Refresh Playlists'),
                subtitle: const Text('Reload Live TV, Movies & Natok catalogs'),
                onTap: () async {
                  await context
                      .read<PlaylistProvider>()
                      .loadAllPlaylists(forceRefresh: true);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Playlists refreshed.')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.cleaning_services_rounded),
                title: const Text('Clear Cache'),
                subtitle: const Text(
                  'Clears temporary playlist cache while preserving downloads',
                ),
                onTap: () async {
                  await context.read<PlaylistProvider>().clearCachedPlaylists();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Cache cleared. Offline downloads preserved.'),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.system_update_rounded, color: AppTheme.accentRed),
                title: const Text('Check for Updates'),
                subtitle: Text('Installed Version: v${appProvider.currentVersion}'),
                trailing: appProvider.isCheckingUpdate
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  final result = await appProvider.checkForUpdates();
                  if (!context.mounted) return;
                  if (result == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          appProvider.updateError ?? 'Unable to check updates.',
                        ),
                      ),
                    );
                    return;
                  }
                  if (result.hasUpdate) {
                    showDialog<void>(
                      context: context,
                      barrierDismissible: !result.isMandatory,
                      builder: (_) => UpdateDialog(updateResult: result),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'You are on the latest version (v${result.currentVersion}).',
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'Privacy & Information',
            children: [
              const ListTile(
                leading: Icon(Icons.privacy_tip_outlined),
                title: Text('Privacy Information'),
                subtitle: Text(
                  'All playback & update traffic uses verified HTTPS transport. No personal credentials are stored in plaintext.',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: const Text('About BDBoom & Developer'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.about),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.secondaryBackground,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text(
              title,
              style: const TextStyle(
                color: AppTheme.accentRed,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}
