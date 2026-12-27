import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/theme.dart';
import '../providers/app_provider.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String _facebookUrl = 'https://www.facebook.com/kallyan.biswas.28';
  static const String _telegramChannelUrl = 'https://t.me/iptvlinksm3u8';
  static const String _telegramGroupUrl = 'https://t.me/+3jQXyzee8EBiMjE1';

  Future<void> _launchExternal(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open external link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final version = context.select<AppProvider, String>(
      (p) => p.currentVersion.toString(),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('About BDBoom')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  width: 96,
                  height: 96,
                ),
                const SizedBox(height: 12),
                const Text(
                  'BDBoom',
                  style: TextStyle(
                    color: AppTheme.primaryText,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Version $version',
                  style: const TextStyle(
                    color: AppTheme.secondaryText,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.secondaryBackground,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Developer: Kallyan Biswas',
                  style: TextStyle(
                    color: AppTheme.accentRed,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'BDBoom is a modern OTT entertainment application developed by '
                  'Kallyan Biswas. Our goal is to provide a convenient entertainment '
                  'experience through Live TV, Movies and Natok in one application.',
                  style: TextStyle(
                    color: AppTheme.primaryText,
                    height: 1.5,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SocialButton(
            icon: Icons.facebook_rounded,
            label: 'Developer Facebook',
            onTap: () => _launchExternal(context, _facebookUrl),
          ),
          const SizedBox(height: 10),
          _SocialButton(
            icon: Icons.campaign_rounded,
            label: 'Telegram Channel',
            onTap: () => _launchExternal(context, _telegramChannelUrl),
          ),
          const SizedBox(height: 10),
          _SocialButton(
            icon: Icons.groups_rounded,
            label: 'Telegram Group',
            onTap: () => _launchExternal(context, _telegramGroupUrl),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.cardBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Privacy Policy & Disclaimer',
                  style: TextStyle(
                    color: AppTheme.primaryText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'BDBoom stores favorites, watch progress, and offline downloads locally on your device. Stream playback uses secure AndroidX Media3 ExoPlayer without bypassing DRM restrictions.',
                  style: TextStyle(
                    color: AppTheme.secondaryText,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Center(
            child: Text(
              'Developed by Kallyan Biswas.\n© 2026 BDBoom. All Rights Reserved.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.secondaryText,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.cardBackground,
          foregroundColor: AppTheme.primaryText,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        onPressed: onTap,
        icon: Icon(icon, color: AppTheme.accentRed),
        label: Text(label),
      ),
    );
  }
}
