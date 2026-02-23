import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

import '../features/home/screens/home_screen.dart';
import '../features/visitors/screens/visitors_screen.dart';
// import '../features/amenities/screens/amenities_screen.dart'; // Commented out temporarily
import '../features/services/screens/services_screen.dart';
import '../features/profile/screens/profile_screen.dart';
import '../features/emergency/screens/panic_screen.dart';
// import '../../features/emergency/screens/panic_screen.dart'; // To be implemented

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => MainLayoutState();
}

class MainLayoutState extends State<MainLayout> {
  int _currentIndex = 0;

  void changeTab(int index) {
    setState(() => _currentIndex = index);
  }

  final List<Widget> _screens = [
    const HomeScreen(),
    const VisitorsScreen(),
    // const AmenitiesScreen(), // Commented out temporarily
    const ServicesScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      floatingActionButton: _currentIndex == 2
          ? null
          : FloatingActionButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const PanicScreen()),
                );
              },
              backgroundColor: AppColors.error,
              elevation: 4,
              child: const Icon(Icons.warning_amber_rounded, size: 28),
            ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() => _currentIndex = index);
          },
          backgroundColor: Colors.white,
          indicatorColor: AppColors.primary100,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(
                Icons.home_rounded,
                color: AppColors.primary600,
              ),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              selectedIcon: Icon(
                Icons.people_rounded,
                color: AppColors.primary600,
              ),
              label: 'Visitors',
            ),
            /*
            NavigationDestination(
              icon: Icon(Icons.calendar_today_outlined),
              selectedIcon: Icon(
                Icons.calendar_month_rounded,
                color: AppColors.primary600,
              ),
              label: 'Amenities',
            ),
            */
            NavigationDestination(
              icon: Icon(Icons.build_outlined),
              selectedIcon: Icon(
                Icons.build_rounded,
                color: AppColors.primary600,
              ),
              label: 'Services',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(
                Icons.person_rounded,
                color: AppColors.primary600,
              ),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
