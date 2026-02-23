import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

// Placeholder screens
import '../screens/guard_dashboard_screen.dart';
import '../screens/guard_scan_screen.dart';
import '../screens/guard_patrol_screen.dart';
import '../screens/guard_incidents_screen.dart';

class GuardMainLayout extends StatefulWidget {
  const GuardMainLayout({super.key});

  @override
  State<GuardMainLayout> createState() => _GuardMainLayoutState();
}

class _GuardMainLayoutState extends State<GuardMainLayout> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const GuardDashboardScreen(),
    const GuardScanScreen(),
    const GuardPatrolScreen(),
    const GuardIncidentsScreen(),
  ];

  void _activatePanicMode() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('PANIC MODE ACTIVATED! Sending alerts...'),
        backgroundColor: AppColors.error,
        duration: Duration(seconds: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(index: _currentIndex, children: _screens),
          // Global Panic Button (Top Right)
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            right: 16,
            child: GestureDetector(
              onLongPress: _activatePanicMode,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.error.withValues(alpha: 0.4),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.campaign_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
          ),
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
        ],
      ),
    );
  }
}
