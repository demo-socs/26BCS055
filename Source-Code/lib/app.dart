import 'package:flutter/material.dart';

import 'providers/keykeeper_controller.dart';
import 'screens/borrowed_screen.dart';
import 'screens/home_screen.dart';
import 'screens/locations_screen.dart';
import 'screens/search_screen.dart';
import 'theme/app_theme.dart';

class KeyKeeperApp extends StatelessWidget {
  const KeyKeeperApp({super.key, required this.controller});

  final KeyKeeperController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'KeyKeeper',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: controller.themeMode,
          home: _KeyKeeperShell(controller: controller),
        );
      },
    );
  }
}

class _KeyKeeperShell extends StatelessWidget {
  const _KeyKeeperShell({required this.controller});

  final KeyKeeperController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 14),
              Text('Loading KeyKeeper...'),
            ],
          ),
        ),
      );
    }

    if (controller.lastError != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline_rounded, size: 48, color: Theme.of(context).colorScheme.error),
                const SizedBox(height: 12),
                Text(controller.lastError!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: controller.initialize,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final overdueCount = controller.overdueLoans.length;
    final pages = [
      HomeScreen(controller: controller),
      LocationsScreen(controller: controller),
      SearchScreen(controller: controller),
      BorrowedScreen(controller: controller),
    ];

    return Scaffold(
      body: IndexedStack(
        index: controller.selectedTabIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: controller.selectedTabIndex,
        onDestinationSelected: controller.setTab,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.meeting_room_outlined),
            selectedIcon: Icon(Icons.meeting_room_rounded),
            label: 'Locations',
          ),
          const NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search_rounded),
            label: 'Search',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: overdueCount > 0,
              label: Text('$overdueCount'),
              child: const Icon(Icons.handshake_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: overdueCount > 0,
              label: Text('$overdueCount'),
              child: const Icon(Icons.handshake_rounded),
            ),
            label: 'Borrowed',
          ),
        ],
      ),
    );
  }
}
