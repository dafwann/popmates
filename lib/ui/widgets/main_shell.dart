import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';

/// Shell that renders the persistent bottom navigation bar across the 5 main tabs.
/// [navigationShell] is provided by [StatefulShellRoute] in go_router.
class MainShell extends StatelessWidget {
  const MainShell({
    super.key,
    required this.navigationShell,
    required this.pendingCount,
  });

  final StatefulNavigationShell navigationShell;
  final int pendingCount; // badge count for Tickets tab (FR-36)

  static const _tabs = [
    _Tab(icon: Icons.local_movies_rounded, label: 'Popping'),
    _Tab(icon: Icons.movie_creation_rounded, label: 'Bucket'),
    _Tab(icon: Icons.calendar_month_rounded, label: 'Schedule'),
    _Tab(icon: Icons.confirmation_number_rounded, label: 'Tickets'),
    _Tab(icon: Icons.person_rounded, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: navigationShell.currentIndex,
        onTap: (i) => navigationShell.goBranch(
          i,
          initialLocation: i == navigationShell.currentIndex,
        ),
        items: List.generate(_tabs.length, (i) {
          final tab = _tabs[i];
          // Badge only on Tickets tab (index 3)
          final icon = (i == 3 && pendingCount > 0)
              ? Badge(
                  label: Text('$pendingCount'),
                  child: Icon(tab.icon),
                )
              : Icon(tab.icon);
          return BottomNavigationBarItem(icon: icon, label: tab.label);
        }),
        selectedItemColor: AppColors.red,
        unselectedItemColor: AppColors.muted,
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
    );
  }
}

class _Tab {
  const _Tab({required this.icon, required this.label});
  final IconData icon;
  final String label;
}
