import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme.dart';
import '../screens/home_screen.dart';
import '../providers/app_provider.dart';
import '../widgets/update_dialog.dart';

class BDBoomApp extends StatefulWidget {
  const BDBoomApp({super.key});

  @override
  State<BDBoomApp> createState() => _BDBoomAppState();
}

class _BDBoomAppState extends State<BDBoomApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkUpdate();
    });
  }

  Future<void> _checkUpdate() async {
    final appProvider = context.read<AppProvider>();
    await appProvider.checkForUpdate();
    if (mounted && appProvider.updateAvailable) {
      showDialog(
        context: context,
        builder: (_) => UpdateDialog(
          currentVersion: appProvider.currentVersion,
          latestVersion: appProvider.latestVersion,
          releaseNotes: appProvider.releaseNotes,
          isMandatory: appProvider.isMandatoryUpdate,
          onUpdate: () => appProvider.downloadAndInstallUpdate(context),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BDBoom',
      theme: BDBoomTheme.darkTheme,
      debugShowCheckedModeBanner: false,
      home: const HomeScreen(),
    );
  }
}
