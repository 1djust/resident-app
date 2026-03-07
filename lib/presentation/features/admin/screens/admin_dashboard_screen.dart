import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';
import '../widgets/kpi_card.dart';
import '../../../layout/main_layout.dart';
import '../../../../widgets/loading/skeleton_loader.dart';
import 'residents_management_screen.dart';
import 'billing_dashboard_screen.dart';
import 'security_dashboard_screen.dart';
import 'facilities_dashboard_screen.dart';
import 'communications_dashboard_screen.dart';
import 'notifications_screen.dart';
import '../../../../widgets/search/global_search_overlay.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'pending_approvals_screen.dart';
import 'address_management_screen.dart';
import 'guards_management_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);

    try {
      final supabase = SupabaseService().client;

      // 0. Pending Approvals
      final PostgrestResponse pendingResponse = await supabase
          .from('profiles')
          .select()
          .eq('is_active', false)
          .count(CountOption.exact);
      final int pendingCount = pendingResponse.count;

      // 1. Guards on Duty
      final PostgrestResponse guardsOnDutyResponse = await supabase
          .from('profiles')
          .select()
          .inFilter('role', ['security_guard', 'security_supervisor'])
          .eq('is_active', true)
          .count(CountOption.exact);
      final int guardsOnDuty = guardsOnDutyResponse.count;

      // 2. Occupancy Rate
      // Total units
      final PostgrestResponse totalUnitsResponse = await supabase
          .from('houses')
          .select()
          .count(CountOption.exact);
      final int totalUnits = totalUnitsResponse.count;

      // Active residents (assuming 1 active resident profile = 1 occupied unit is a simplification,
      // but 'is_active' residents is a good proxy for occupancy count if units are 1:1)
      // Better: Count unique unit_ids from active resident profiles
      final PostgrestResponse activeResidentsResponse = await supabase
          .from('profiles')
          .select()
          .eq('role', 'resident')
          .eq('is_active', true)
          .count(CountOption.exact);
      final int activeResidents = activeResidentsResponse.count;

      final int occupancyRate = totalUnits > 0
          ? ((activeResidents / totalUnits) * 100).toInt()
          : 0;

      // 3. Maintenance Stats
      // Open maintenance requests (not completed)
      int openMaintenance = 0;
      int criticalMaintenance = 0;
      int highMaintenance = 0;
      int mediumMaintenance = 0;

      try {
        final List<dynamic> maintenanceData = await supabase
            .from('maintenance_requests')
            .select('priority, status')
            .neq('status', 'completed');

        openMaintenance = maintenanceData.length;
        criticalMaintenance = maintenanceData
            .where((m) => m['priority'] == 'critical')
            .length;
        highMaintenance = maintenanceData
            .where((m) => m['priority'] == 'high')
            .length;
        mediumMaintenance = maintenanceData
            .where((m) => m['priority'] == 'medium')
            .length;
      } catch (e) {
        debugPrint('Error fetching maintenance stats: $e');
        // Keep defaults if table doesn't exist
      }

      // 4. Monthly Collection
      double monthlyCollection = 0;
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1).toIso8601String();

      try {
        final List<dynamic> paymentsData = await supabase
            .from('payments')
            .select('amount')
            .gte('payment_date', startOfMonth)
            .eq('status', 'successful');

        monthlyCollection = paymentsData.fold<double>(
          0,
          (sum, item) => sum + (item['amount'] as num).toDouble(),
        );
      } catch (e) {
        debugPrint('Error fetching payments: $e');
      }

      // 5. Incidents Today
      int incidentsToday = 0;
      final startOfToday = DateTime(
        now.year,
        now.month,
        now.day,
      ).toIso8601String();

      try {
        final PostgrestResponse incidentsResponse = await supabase
            .from('incidents')
            .select()
            .gte('created_at', startOfToday)
            .count(CountOption.exact);
        incidentsToday = incidentsResponse.count;
      } catch (e) {
        debugPrint('Error fetching incidents: $e');
      }

      // 6. Unread Notifications
      int unreadNotifications = 0;
      try {
        final PostgrestResponse notificationsResponse = await supabase
            .from('notifications')
            .select()
            .eq('is_read', false)
            .count(CountOption.exact);
        unreadNotifications = notificationsResponse.count;
      } catch (e) {
        debugPrint('Error fetching notifications: $e');
      }

      setState(() {
        _stats = {
          'pending': pendingCount,
          'occupancy': occupancyRate,
          'collection': monthlyCollection,
          'target': 5000000,
          'maintenance': openMaintenance,
          'critical': criticalMaintenance,
          'high': highMaintenance,
          'medium': mediumMaintenance,
          'guards_on_duty': guardsOnDuty,
          'incidents_today': incidentsToday,
          'unread_notifications': unreadNotifications,
        };
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading dashboard: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = ResponsiveHelper.isTablet(context);
    final crossAxisCount = ResponsiveHelper.gridCrossAxisCount(context);

    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search modules',
            onPressed: () {
              showSearch(context: context, delegate: GlobalSearchOverlay());
            },
          ),
          StreamBuilder<int>(
            stream: SupabaseService().streamUnreadNotificationsCount(),
            builder: (context, snapshot) {
              final unreadCount = snapshot.data ?? 0;
              return IconButton(
                icon: Badge(
                  label: Text('$unreadCount'),
                  isLabelVisible: unreadCount > 0,
                  child: const Icon(Icons.notifications_outlined),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const NotificationsScreen(),
                    ),
                  ).then((_) => _loadDashboardData()); // Refresh on return
                },
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.home),
            tooltip: 'Switch to Resident View',
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const MainLayout()),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const SkeletonKpiRow(count: 4)
          : RefreshIndicator(
              onRefresh: _loadDashboardData,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Welcome section
                    Text('Overview', style: AppTypography.headlineMedium),
                    const SizedBox(height: AppSpacing.sm),

                    // KPI Cards Grid
                    GridView.count(
                      crossAxisCount: crossAxisCount,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: AppSpacing.sm,
                      mainAxisSpacing: AppSpacing.sm,
                      childAspectRatio: isTablet ? 1.8 : 1.5,
                      children: [
                        StreamBuilder<List<Map<String, dynamic>>>(
                          stream: SupabaseService().streamPendingProfiles(),
                          builder: (context, snapshot) {
                            final count = snapshot.hasData
                                ? snapshot.data!.length
                                : (_stats['pending'] ?? 0);
                            return KPICard(
                              title: 'Pending Approvals',
                              value: '$count',
                              icon: Icons.person_add_alt_1_outlined,
                              iconColor: AppColors.warning,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const PendingApprovalsScreen(),
                                  ),
                                ).then((_) => _loadDashboardData());
                              },
                            );
                          },
                        ),
                        KPICard(
                          title: 'Occupancy Rate',
                          value: '${_stats['occupancy'] ?? 0}%',
                          icon: Icons.home_outlined,
                          iconColor: AppColors.adminPrimary,
                          trendText: '+2% from last month',
                          trendPositive: true,
                        ),
                        KPICard(
                          title: 'Monthly Collection',
                          value:
                              '₦${((_stats['collection'] ?? 0) / 1000000).toStringAsFixed(1)}M',
                          subtitle:
                              '${(((_stats['collection'] ?? 0) / (_stats['target'] ?? 1)) * 100).toInt()}% of ₦${((_stats['target'] ?? 0) / 1000000).toStringAsFixed(1)}M target',
                          icon: Icons.account_balance_wallet_outlined,
                          iconColor: AppColors.success,
                        ),
                        KPICard(
                          title: 'Open Maintenance',
                          value: '${_stats['maintenance']}',
                          subtitle:
                              'Critical: ${_stats['critical']}, High: ${_stats['high']}, Medium: ${_stats['medium']}',
                          icon: Icons.build_outlined,
                          iconColor: AppColors.warning,
                        ),
                        KPICard(
                          title: 'Security Status',
                          value: '${_stats['guards_on_duty']}/8',
                          subtitle:
                              'Incidents today: ${_stats['incidents_today']}',
                          icon: Icons.shield_outlined,
                          iconColor: AppColors.success,
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // Quick Actions Section
                    Text('Quick Actions', style: AppTypography.titleLarge),
                    const SizedBox(height: AppSpacing.sm),

                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        _buildQuickActionButton(
                          context,
                          icon: Icons.security,
                          label: 'Security Oversight',
                          color: AppColors.adminPrimary,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const SecurityDashboardScreen(),
                              ),
                            );
                          },
                        ),
                        _buildQuickActionButton(
                          context,
                          icon: Icons.local_police,
                          label: 'Manage Guards',
                          color: AppColors.roleSecurity,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const GuardsManagementScreen(),
                              ),
                            );
                          },
                        ),
                        _buildQuickActionButton(
                          context,
                          icon: Icons.people,
                          label: 'Manage Residents',
                          color: AppColors.success,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const ResidentsManagementScreen(),
                              ),
                            );
                          },
                        ),
                        _buildQuickActionButton(
                          context,
                          icon: Icons.receipt_long,
                          label: 'Billing & Finance',
                          color: AppColors.success,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const BillingDashboardScreen(),
                              ),
                            );
                          },
                        ),
                        _buildQuickActionButton(
                          context,
                          icon: Icons.campaign,
                          label: 'Communications',
                          color: AppColors.info,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const CommunicationsDashboardScreen(),
                              ),
                            );
                          },
                        ),
                        _buildQuickActionButton(
                          context,
                          icon: Icons.build_circle,
                          label: 'Facilities',
                          color: AppColors.warning,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const FacilitiesDashboardScreen(),
                              ),
                            );
                          },
                        ),
                        _buildQuickActionButton(
                          context,
                          icon: Icons.location_city,
                          label: 'Addresses',
                          color: context.colorScheme.onSurface,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const AddressManagementScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // Recent Activity
                    Text('Recent Activity', style: AppTypography.titleLarge),
                    const SizedBox(height: AppSpacing.sm),

                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Column(
                          children: [
                            _buildActivityItem(
                              icon: Icons.person_add,
                              title: 'New resident moved in',
                              subtitle: 'Unit 402 • 2 hours ago',
                              color: AppColors.success,
                            ),
                            _buildActivityItem(
                              icon: Icons.payment,
                              title: 'Payment received',
                              subtitle: '₦50,000 from Unit 305 • 3 hours ago',
                              color: AppColors.adminPrimary,
                            ),
                            _buildActivityItem(
                              icon: Icons.build,
                              title: 'Maintenance request',
                              subtitle:
                                  'Plumbing issue in Unit 201 • 5 hours ago',
                              color: AppColors.warning,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildQuickActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: AppSpacing.xxxs),
            Text(
              label,
              style: AppTypography.labelMedium.copyWith(color: color),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xxs),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.bodyMedium),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
