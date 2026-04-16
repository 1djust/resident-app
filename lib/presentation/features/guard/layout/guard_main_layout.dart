import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

// Placeholder screens
import '../screens/guard_dashboard_screen.dart';
import '../screens/guard_scan_screen.dart';
import '../screens/guard_patrol_screen.dart';
import '../screens/guard_incidents_screen.dart';
import '../screens/guard_profile_screen.dart';

class GuardMainLayout extends StatefulWidget {
  const GuardMainLayout({super.key});

  static final GlobalKey<_GuardMainLayoutState> layoutKey = GlobalKey<_GuardMainLayoutState>();

  @override
  State<GuardMainLayout> createState() => _GuardMainLayoutState();
}

class _GuardMainLayoutState extends State<GuardMainLayout> {
  int _currentIndex = 0;

  void switchToTab(int index) {
    setState(() => _currentIndex = index);
  }

  final List<Widget> _screens = [
    const GuardDashboardScreen(),
    const GuardScanScreen(),
    const GuardPatrolScreen(),
    const GuardIncidentsScreen(),
    const GuardProfileScreen(),
  ];



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(index: _currentIndex, children: _screens),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        backgroundColor: Colors.white,
        indicatorColor: AppColors.secondary100,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(
              Icons.dashboard_rounded,
              color: AppColors.secondary600,
            ),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner_rounded),
            selectedIcon: Icon(
              Icons.qr_code_scanner_rounded,
              color: AppColors.secondary600,
            ),
            label: 'Scan',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(
              Icons.map_rounded,
              color: AppColors.secondary600,
            ),
            label: 'Patrol',
          ),
          NavigationDestination(
            icon: Icon(Icons.warning_amber_rounded),
            selectedIcon: Icon(
              Icons.warning_rounded,
              color: AppColors.secondary600,
            ),
            label: 'Incidents',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(
              Icons.person_rounded,
              color: AppColors.secondary600,
            ),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
