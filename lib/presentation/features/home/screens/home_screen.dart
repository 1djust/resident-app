import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_spacing.dart';
// import '../../../../widgets/cards/app_card.dart'; // Assuming AppCard is available
import '../widgets/greeting_card.dart';
import '../widgets/quick_action_item.dart';
import '../widgets/activity_feed_item.dart';
// import '../widgets/bookings_carousel.dart'; // Commented out temporarily
import '../../../../core/services/supabase_service.dart';
import '../../../layout/main_layout.dart';
import '../../admin/screens/admin_dashboard_screen.dart';
import 'resident_payment_history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _profile;
  bool _isLoadingProfile = true;
  int _visitorCount = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final futures = await Future.wait([
        SupabaseService().getProfile(),
        SupabaseService().getVisitors(),
      ]);

      if (mounted) {
        setState(() {
          _profile = futures[0] as Map<String, dynamic>?;
          // Filter for active visitors if needed, for now just count all
          // or maybe just 'expected' ones. Let's assume all for now based on 'My Visitors'.
          // Actually, let's filter for 'pre_approved' or 'active' (checked_in)
          final visitors = futures[1] as List<Map<String, dynamic>>;
          _visitorCount = visitors
              .where(
                (v) =>
                    v['status'] == 'pre_approved' ||
                    v['status'] == 'checked_in',
              )
              .length;

          _isLoadingProfile = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingProfile = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = _profile?['role'];
    final isAdmin =
        role == 'admin' ||
        role == 'estate_manager' ||
        role == 'property_manager';

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GreetingCard(
                userName:
                    _profile?['full_name']?.split(' ').first ?? 'Resident',
                date: _formatDate(DateTime.now()),
                weather: 'Sunny',
                temperature: '24°C',
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Quick Actions', style: AppTypography.titleLarge),
              const SizedBox(height: AppSpacing.md),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: AppSpacing.md,
                mainAxisSpacing: AppSpacing.md,
                childAspectRatio: 1.5,
                children: [
                  QuickActionItem(
                    title: 'My Visitors',
                    icon: Icons.people_rounded,
                    color: AppColors.primary600,
                    backgroundColor: AppColors.primary50,
                    badgeText: _visitorCount > 0 ? '$_visitorCount' : null,
                    onTap: () {
                      context
                          .findAncestorStateOfType<MainLayoutState>()
                          ?.changeTab(1);
                    },
                  ),
                  // Show Admin Dashboard for admin users
                  if (isAdmin)
                    QuickActionItem(
                      title: 'Admin Dashboard',
                      icon: Icons.dashboard_rounded,
                      color: AppColors.adminPrimary,
                      backgroundColor: AppColors.adminPrimary.withValues(
                        alpha: 0.1,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AdminDashboardScreen(),
                          ),
                        );
                      },
                    )
                  else ...[
                    QuickActionItem(
                      title: 'Request Service',
                      icon: Icons.build_rounded,
                      color: AppColors.warning,
                      backgroundColor: const Color(0xFFFFFBEB), // Amber 50
                      onTap: () {
                        context
                            .findAncestorStateOfType<MainLayoutState>()
                            ?.changeTab(2); // Jump to Services tab
                      },
                    ),
                    QuickActionItem(
                      title: 'Payments',
                      icon: Icons.receipt_long_rounded,
                      color: AppColors.success,
                      backgroundColor: const Color(0xFFECFDF5), // Green 50
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const ResidentPaymentHistoryScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                  QuickActionItem(
                    title: 'Emergency SOS',
                    icon: Icons.warning_rounded,
                    color: AppColors.error,
                    backgroundColor: const Color(0xFFFEF2F2), // Red 50
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              // const BookingsCarousel(), // Commented out temporarily
              // const SizedBox(height: AppSpacing.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Recent Activity', style: AppTypography.titleLarge),
                  TextButton(
                    onPressed: () {},
                    child: Text('View all', style: AppTypography.labelLarge),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: SupabaseService().getActivityLogs(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.md),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }
                  final logs = snapshot.data ?? [];
                  if (logs.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                      child: Center(
                        child: Text(
                          'No recent activity',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: logs.map((log) {
                      return ActivityFeedItem(
                        title: log['title'] ?? 'Activity',
                        description: log['description'] ?? '',
                        time: _formatTime(log['created_at']),
                        icon: _getIconForType(log['event_type']),
                        iconColor: _getColorForType(log['event_type']),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
  }

  String _formatTime(String? timestamp) {
    if (timestamp == null) return 'Just now';
    final date = DateTime.tryParse(timestamp);
    if (date == null) return 'Just now';
    final now = DateTime.now();
    final difference = now.difference(date);
    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  IconData _getIconForType(String? type) {
    switch (type) {
      case 'visitor':
        return Icons.person_add_rounded;
      case 'maintenance':
        return Icons.build_rounded;
      case 'alert':
        return Icons.warning_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  Color _getColorForType(String? type) {
    switch (type) {
      case 'visitor':
        return AppColors.primary600;
      case 'maintenance':
        return AppColors.textSecondary;
      case 'alert':
        return AppColors.error;
      default:
        return AppColors.primary600;
    }
  }
}
