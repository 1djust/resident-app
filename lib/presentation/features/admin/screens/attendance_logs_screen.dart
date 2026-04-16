import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../widgets/cards/app_card.dart';

class AttendanceLogsScreen extends StatefulWidget {
  const AttendanceLogsScreen({super.key});

  @override
  State<AttendanceLogsScreen> createState() => _AttendanceLogsScreenState();
}

class _AttendanceLogsScreenState extends State<AttendanceLogsScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _logs = [];

  @override
  void initState() {
    super.initState();
    _fetchLogs();
  }

  Future<void> _fetchLogs() async {
    setState(() => _isLoading = true);
    try {
      final logs = await SupabaseService().getAttendanceLogs();
      if (mounted) {
        setState(() {
          _logs = logs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching logs: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Logs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchLogs,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _logs.isEmpty
              ? const Center(child: Text('No attendance logs found'))
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: _logs.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, index) {
                    final log = _logs[index];
                    return _buildLogCard(log);
                  },
                ),
    );
  }

  Widget _buildLogCard(Map<String, dynamic> log) {
    final profile = log['profiles'];
    final guardName = profile != null ? profile['full_name'] : 'Unknown Guard';
    final clockIn = DateTime.tryParse(log['clock_in'] ?? '');
    final clockOut = log['clock_out'] != null
        ? DateTime.tryParse(log['clock_out'])
        : null;
    final status = log['status'];
    final isActive = status == 'active';

    final dateFormat = DateFormat('MMM dd, yyyy');
    final timeFormat = DateFormat('HH:mm');

    String duration = '-';
    if (clockIn != null && clockOut != null) {
      final diff = clockOut.difference(clockIn);
      duration = '${diff.inHours}h ${diff.inMinutes % 60}m';
    } else if (clockIn != null && isActive) {
      final diff = DateTime.now().difference(clockIn);
      duration = '${diff.inHours}h ${diff.inMinutes % 60}m (Active)';
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                guardName,
                style: AppTypography.titleMedium,
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.success.withValues(alpha: 0.1)
                      : AppColors.secondary600.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: AppTypography.labelSmall.copyWith(
                    color: isActive ? AppColors.success : AppColors.secondary600,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          _buildInfoRow(
            Icons.login_rounded,
            'Clock In',
            clockIn != null
                ? '${dateFormat.format(clockIn)} at ${timeFormat.format(clockIn)}'
                : 'N/A',
          ),
          const SizedBox(height: AppSpacing.xs),
          _buildInfoRow(
            Icons.logout_rounded,
            'Clock Out',
            clockOut != null
                ? '${dateFormat.format(clockOut)} at ${timeFormat.format(clockOut)}'
                : (isActive ? 'Still Active' : 'N/A'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(Icons.schedule, size: 16, color: AppColors.secondary600),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'Duration: ',
                style: AppTypography.bodySmall.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(
                duration,
                style: AppTypography.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.secondary600),
        const SizedBox(width: AppSpacing.xs),
        Text(
          '$label: ',
          style: AppTypography.bodySmall.copyWith(fontWeight: FontWeight.bold),
        ),
        Text(
          value,
          style: AppTypography.bodySmall,
        ),
      ],
    );
  }
}
