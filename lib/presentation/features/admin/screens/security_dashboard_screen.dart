import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/loading/skeleton_loader.dart';
import '../../../../core/services/supabase_service.dart';
import 'incidents_screen.dart';
import 'guard_roster_screen.dart';
// import 'checkpoints_management_screen.dart';
import 'attendance_logs_screen.dart';
import 'live_map_screen.dart';

class SecurityDashboardScreen extends StatefulWidget {
  const SecurityDashboardScreen({super.key});

  @override
  State<SecurityDashboardScreen> createState() =>
      _SecurityDashboardScreenState();
}

class _SecurityDashboardScreenState extends State<SecurityDashboardScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _stats = {};
  // List<Map<String, dynamic>> _checkpoints = [];

  @override
  void initState() {
    super.initState();
    _loadSecurityData();
  }

  Future<void> _loadSecurityData() async {
    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        SupabaseService().getSecurityStats(),
        SupabaseService().getCheckpoints(),
      ]);

      if (mounted) {
        setState(() {
          _stats = results[0] as Map<String, dynamic>;
          // _checkpoints = results[1] as List<Map<String, dynamic>>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading security data: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Security Oversight'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.map),
            tooltip: 'Live Map',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const LiveMapScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const SkeletonKpiRow(count: 4)
          : RefreshIndicator(
              onRefresh: _loadSecurityData,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Stats Cards
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            'Guards On Duty',
                            '${_stats['guards_on_duty']}/${_stats['total_guards']}',
                            Icons.shield,
                            AppColors.adminPrimary,
                          ),
                        ),
                        /*
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _buildStatCard(
                            'Active Patrols',
                            '${_stats['active_patrols']}',
                            Icons.directions_walk,
                            AppColors.success,
                          ),
                        ),
                        */
                      ],
                    ),

                    const SizedBox(height: AppSpacing.sm),

                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            'Incidents Today',
                            '${_stats['incidents_today']}',
                            Icons.warning,
                            AppColors.warning,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _buildStatCard(
                            'Open Incidents',
                            '${_stats['incidents_open']}',
                            Icons.pending_actions,
                            AppColors.error,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // Quick Actions
                    Text('Quick Actions', style: AppTypography.titleMedium),
                    const SizedBox(height: AppSpacing.sm),

                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const IncidentsScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.report_problem),
                          label: const Text('View Incidents'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const GuardRosterScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.calendar_month),
                          label: const Text('View Roster'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            // TODO: Show SOS alert
                          },
                          icon: const Icon(Icons.sos),
                          label: const Text('Emergency SOS'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const AttendanceLogsScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.history),
                          label: const Text('Attendance Logs'),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    /*
                    // Checkpoints Status
                    Row(
                      children: [
                        Text(
                          'Checkpoints Status',
                          style: AppTypography.titleMedium,
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const CheckpointsManagementScreen(),
                              ),
                            ).then((_) => _loadSecurityData());
                          },
                          child: const Text('Manage'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    ..._checkpoints.map(
                      (checkpoint) => _buildCheckpointCard(checkpoint),
                    ),
                    */
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: AppSpacing.xs),
            Text(
              value,
              style: AppTypography.headlineMedium.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              style: AppTypography.labelMedium.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  /*
  Widget _buildCheckpointCard(Map<String, dynamic> checkpoint) {
    ...
  }
  */

  /*
  String _formatTime(String? dateStr) {
    ...
  }
  */
}
