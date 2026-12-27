import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../screens/downloads_screen.dart';
import '../screens/home_screen.dart';
import '../screens/live_tv_screen.dart';
import '../screens/movies_screen.dart';
import '../screens/natok_screen.dart';
import '../widgets/update_dialog.dart';
import 'routes.dart';
import 'theme.dart';

class BDBoomApp extends StatelessWidget {
  const BDBoomApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BDBoom',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      builder: (context, child) {
        // ignore: deprecated_member_use
        return MaterialUiCompatibilityBridge(
          child: child ?? const SizedBox.shrink(),
        );
      },
      onGenerateRoute: (routeSettings) =>
          AppRoutes.onGenerateRoute(routeSettings, const MainShellScreen()),
      initialRoute: AppRoutes.root,
    );
  }
}

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  bool _updatePromptShown = false;

  static const List<Widget> _pages = [
    HomeScreen(),
    LiveTvScreen(),
    MoviesScreen(),
    NatokScreen(),
    DownloadsScreen(),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final appProvider = context.watch<AppProvider>();
    final pendingUpdate = appProvider.availableUpdate;
    if (!_updatePromptShown && pendingUpdate != null && pendingUpdate.hasUpdate) {
      _updatePromptShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showDialog<void>(
          context: context,
          barrierDismissible: !pendingUpdate.isMandatory,
          builder: (_) => UpdateDialog(updateResult: pendingUpdate),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = context.select<AppProvider, int>((p) => p.navIndex);

    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) {
          context.read<AppProvider>().setNavIndex(index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.live_tv_outlined),
            selectedIcon: Icon(Icons.live_tv_rounded),
            label: 'Live TV',
          ),
          NavigationDestination(
            icon: Icon(Icons.movie_outlined),
            selectedIcon: Icon(Icons.movie_rounded),
            label: 'Movies',
          ),
          NavigationDestination(
            icon: Icon(Icons.theater_comedy_outlined),
            selectedIcon: Icon(Icons.theater_comedy_rounded),
            label: 'Natok',
          ),
          NavigationDestination(
            icon: Icon(Icons.download_outlined),
            selectedIcon: Icon(Icons.download_rounded),
            label: 'Downloads',
          ),
        ],
      ),
    );
  }
}
