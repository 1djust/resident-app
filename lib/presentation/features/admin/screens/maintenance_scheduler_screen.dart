import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../widgets/loading/skeleton_loader.dart';
import '../../../../widgets/feedback/empty_state.dart';
import '../widgets/add_maintenance_modal.dart';

class MaintenanceSchedulerScreen extends StatefulWidget {
  const MaintenanceSchedulerScreen({super.key});

  @override
  State<MaintenanceSchedulerScreen> createState() =>
      _MaintenanceSchedulerScreenState();
}

class _MaintenanceSchedulerScreenState
    extends State<MaintenanceSchedulerScreen> {
  DateTime _selectedMonth = DateTime.now();
  List<Map<String, dynamic>> _maintenanceTasks = [];
  bool _isLoading = true;
  String _viewMode = 'month'; // month or week

  @override
  void initState() {
    super.initState();
    _loadMaintenanceTasks();
  }

  Future<void> _loadMaintenanceTasks() async {
    setState(() => _isLoading = true);

    try {
      final supabase = SupabaseService().client;

      // Calculate start and end of selected month
      final startOfMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month,
        1,
      );
      final endOfMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + 1,
        0,
      );

      // Fetch maintenance requests for the selected month
      final response = await supabase
          .from('maintenance_requests')
          .select()
          .gte('created_at', startOfMonth.toIso8601String())
          .lte('created_at', endOfMonth.toIso8601String())
          .order('created_at', ascending: false);

      final List<Map<String, dynamic>> tasks = List<Map<String, dynamic>>.from(
        response,
      );

      setState(() {
        _maintenanceTasks = tasks.map((task) {
          // Flatten/Map data to match UI expectations
          final dateStr = (task['scheduled_date'] ?? task['created_at']) as String?;
          final date = DateTime.tryParse(dateStr ?? '') ?? DateTime.now();

          return {
            'id': task['id'],
            'title': task['title'],
            'type': task['type'],
            'date': date.toString().split(' ')[0], // YYYY-MM-DD
            'status': task['status'],
            'assigned_to': task['assigned_to'] ?? 'Unassigned',
            'priority': task['priority'],
            'description': task['description'],
          };
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading tasks: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _previousMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    });
    _loadMaintenanceTasks();
  }

  void _nextMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    });
    _loadMaintenanceTasks();
  }

  Future<void> _showEditModal(Map<String, dynamic> task) async {
    final result = await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddMaintenanceModal(request: task),
    );

    if (result == true) {
      _loadMaintenanceTasks();
    }
  }

  Future<void> _showAssignModal(Map<String, dynamic> task) async {
    final selectedTrader = await showDialog<String>(
      context: context,
      builder: (context) => _TraderSelectionDialog(
        initialValue: task['assigned_to'] != 'Unassigned' ? task['assigned_to'] : null,
      ),
    );

    if (selectedTrader != null) {
      try {
        await SupabaseService().assignMaintenanceRequest(
          task['id'],
          selectedTrader,
        );
        await _loadMaintenanceTasks();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Trader assigned successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
          );
        }
      }
    }
  }

  Future<void> _markAsComplete(String taskId) async {
    try {
      await SupabaseService().updateMaintenanceRequestStatus(taskId, 'completed');
      _loadMaintenanceTasks();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Task marked as completed'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final preventiveCount = _maintenanceTasks
        .where((t) => t['type'] == 'preventive')
        .length;
    final requestCount = _maintenanceTasks
        .where((t) => t['type'] == 'resident_request')
        .length;
    final emergencyCount = _maintenanceTasks
        .where((t) => t['type'] == 'emergency')
        .length;

    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Maintenance Scheduler'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(
              _viewMode == 'month' ? Icons.view_week : Icons.calendar_month,
            ),
            tooltip: _viewMode == 'month' ? 'Week View' : 'Month View',
            onPressed: () {
              setState(() {
                _viewMode = _viewMode == 'month' ? 'week' : 'month';
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Schedule Maintenance',
            onPressed: () async {
              final result = await showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (context) => const AddMaintenanceModal(),
              );

              if (result == true) {
                _loadMaintenanceTasks();
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Month Navigator
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _previousMonth,
                ),
                Expanded(
                  child: Text(
                    _getMonthYearString(_selectedMonth),
                    style: AppTypography.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _nextMonth,
                ),
              ],
            ),
          ),

          // Stats Bar
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  'Preventive',
                  preventiveCount.toString(),
                  AppColors.adminPrimary,
                ),
                _buildStatItem(
                  'Requests',
                  requestCount.toString(),
                  AppColors.warning,
                ),
                _buildStatItem(
                  'Emergency',
                  emergencyCount.toString(),
                  AppColors.error,
                ),
              ],
            ),
          ),

          // Tasks List
          Expanded(
            child: _isLoading
                ? const SkeletonListScreen(cardCount: 4, statCount: 0)
                : _maintenanceTasks.isEmpty
                ? EmptyStateWidget.maintenance()
                : RefreshIndicator(
                    onRefresh: _loadMaintenanceTasks,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: _maintenanceTasks.length,
                      itemBuilder: (context, index) {
                        final task = _maintenanceTasks[index];
                        return _buildTaskCard(task);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: AppTypography.titleLarge.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildTaskCard(Map<String, dynamic> task) {
    final type = task['type'] as String;
    final typeColor = _getTypeColor(type);

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: typeColor, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Type Badge and Status
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: typeColor,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    _getTypeLabel(type),
                    style: AppTypography.labelSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(task['status']).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    task['status'].toString().toUpperCase(),
                    style: AppTypography.labelSmall.copyWith(
                      color: _getStatusColor(task['status']),
                      fontWeight: FontWeight.w600,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.sm),

            // Title
            Text(
              task['title'],
              style: AppTypography.titleSmall.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: AppSpacing.xs),

            // Date
            Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 14,
                  color: context.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xxxs),
                Text(
                  task['date'],
                  style: AppTypography.labelSmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.xxs),

            // Assigned To
            Row(
              children: [
                Icon(Icons.person, size: 14, color: context.colorScheme.onSurfaceVariant),
                const SizedBox(width: AppSpacing.xxxs),
                Text(
                  task['assigned_to'],
                  style: AppTypography.labelSmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.sm),

            // Actions
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                TextButton.icon(
                  onPressed: () => _showEditModal(task),
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: () => _showAssignModal(task),
                  icon: const Icon(Icons.assignment_ind, size: 16),
                  label: const Text('Assign'),
                ),
                if (task['status'] != 'completed')
                  TextButton.icon(
                    onPressed: () => _markAsComplete(task['id']),
                    icon: const Icon(Icons.check_circle, size: 16),
                    label: const Text('Complete'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.success,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'preventive':
        return AppColors.adminPrimary;
      case 'resident_request':
        return AppColors.warning;
      case 'emergency':
        return AppColors.error;
      default:
        return context.colorScheme.onSurfaceVariant;
    }
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'preventive':
        return 'PREVENTIVE';
      case 'resident_request':
        return 'REQUEST';
      case 'emergency':
        return 'EMERGENCY';
      default:
        return type.toUpperCase();
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'scheduled':
      case 'assigned':
        return AppColors.adminPrimary;
      case 'in_progress':
        return AppColors.warning;
      case 'urgent':
        return AppColors.error;
      case 'completed':
        return AppColors.success;
      default:
        return context.colorScheme.onSurfaceVariant;
    }
  }

  String _getMonthYearString(DateTime date) {
    const months = [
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
    return '${months[date.month - 1]} ${date.year}';
  }
}

class _TraderSelectionDialog extends StatefulWidget {
  final String? initialValue;
  const _TraderSelectionDialog({this.initialValue});

  @override
  State<_TraderSelectionDialog> createState() => _TraderSelectionDialogState();
}

class _TraderSelectionDialogState extends State<_TraderSelectionDialog> {
  List<Map<String, dynamic>> _traders = [];
  bool _isLoading = true;
  String? _selectedTrader;

  @override
  void initState() {
    super.initState();
    _loadTraders();
    _selectedTrader = widget.initialValue;
  }

  Future<void> _loadTraders() async {
    try {
      final traders = await SupabaseService().getServiceProviders();
      setState(() {
        _traders = traders;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Select Service Provider'),
      content: _isLoading
          ? const SizedBox(
              height: 100,
              child: Center(child: CircularProgressIndicator()),
            )
          : _traders.isEmpty
              ? const Text('No onboarded traders found. Please onboard traders first.')
              : SizedBox(
                  width: double.maxFinite,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _traders.length,
                    itemBuilder: (context, index) {
                      final trader = _traders[index];
                      final name = trader['company_name'] ?? 'Unknown';
                      final category = trader['category'] ?? '';
                      
                      return RadioListTile<String>(
                        title: Text(name),
                        subtitle: Text(category),
                        value: name,
                        groupValue: _selectedTrader,
                        onChanged: (value) {
                          setState(() => _selectedTrader = value);
                        },
                      );
                    },
                  ),
                ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _selectedTrader == null
              ? null
              : () => Navigator.pop(context, _selectedTrader),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.adminPrimary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Assign'),
        ),
      ],
    );
  }
}
