import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/loading/skeleton_loader.dart';

class GuardRosterScreen extends StatefulWidget {
  const GuardRosterScreen({super.key});

  @override
  State<GuardRosterScreen> createState() => _GuardRosterScreenState();
}

class _GuardRosterScreenState extends State<GuardRosterScreen> {
  DateTime _selectedWeekStart = DateTime.now();
  List<Map<String, dynamic>> _shifts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selectedWeekStart = _getWeekStart(DateTime.now());
    _loadRoster();
  }

  DateTime _getWeekStart(DateTime date) {
    return date.subtract(Duration(days: date.weekday - 1));
  }

  Future<void> _loadRoster() async {
    setState(() => _isLoading = true);

    try {
      // TODO: Replace with actual Supabase query
      await Future.delayed(const Duration(seconds: 1));

      // Placeholder data
      setState(() {
        _shifts = [
          {
            'id': '1',
            'guard_name': 'John Doe',
            'day': 0, // Monday
            'start_time': '06:00',
            'end_time': '14:00',
            'shift_type': 'morning',
          },
          {
            'id': '2',
            'guard_name': 'Mike Johnson',
            'day': 0,
            'start_time': '14:00',
            'end_time': '22:00',
            'shift_type': 'afternoon',
          },
          {
            'id': '3',
            'guard_name': 'Sarah Williams',
            'day': 1, // Tuesday
            'start_time': '06:00',
            'end_time': '14:00',
            'shift_type': 'morning',
          },
          {
            'id': '4',
            'guard_name': 'David Lee',
            'day': 1,
            'start_time': '22:00',
            'end_time': '06:00',
            'shift_type': 'night',
          },
        ];
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading roster: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _previousWeek() {
    setState(() {
      _selectedWeekStart = _selectedWeekStart.subtract(const Duration(days: 7));
    });
    _loadRoster();
  }

  void _nextWeek() {
    setState(() {
      _selectedWeekStart = _selectedWeekStart.add(const Duration(days: 7));
    });
    _loadRoster();
  }

  @override
  Widget build(BuildContext context) {
    final weekEnd = _selectedWeekStart.add(const Duration(days: 6));

    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Guard Roster'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Shift',
            onPressed: () {
              // TODO: Show add shift modal
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Week Selector
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _previousWeek,
                ),
                Expanded(
                  child: Text(
                    '${_formatDate(_selectedWeekStart)} - ${_formatDate(weekEnd)}',
                    style: AppTypography.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _nextWeek,
                ),
              ],
            ),
          ),

          // Stats
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Total Shifts', _shifts.length.toString()),
                _buildStatItem('Unique Guards', _getUniqueGuards().toString()),
                _buildStatItem('Coverage', '85%'),
              ],
            ),
          ),

          // Roster Grid
          Expanded(
            child: _isLoading
                ? const SkeletonListScreen(cardCount: 5, statCount: 0)
                : RefreshIndicator(
                    onRefresh: _loadRoster,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Column(
                        children: List.generate(7, (dayIndex) {
                          final dayShifts = _shifts
                              .where((shift) => shift['day'] == dayIndex)
                              .toList();
                          return _buildDayRow(dayIndex, dayShifts);
                        }),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: AppTypography.titleLarge.copyWith(
            color: AppColors.adminPrimary,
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

  Widget _buildDayRow(int dayIndex, List<Map<String, dynamic>> dayShifts) {
    final dayDate = _selectedWeekStart.add(Duration(days: dayIndex));
    final isToday =
        dayDate.day == DateTime.now().day &&
        dayDate.month == DateTime.now().month;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      color: isToday ? AppColors.adminPrimary.withValues(alpha: 0.05) : null,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Day Header
            Row(
              children: [
                Text(
                  _getDayName(dayIndex),
                  style: AppTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isToday ? AppColors.adminPrimary : null,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  _formatDate(dayDate),
                  style: AppTypography.labelSmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                Text(
                  '${dayShifts.length} shifts',
                  style: AppTypography.labelSmall.copyWith(
                    color: context.colorScheme.outline,
                  ),
                ),
              ],
            ),

            if (dayShifts.isEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'No shifts scheduled',
                style: AppTypography.bodySmall.copyWith(
                  color: context.colorScheme.outline,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ] else ...[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: dayShifts
                    .map((shift) => _buildShiftChip(shift))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildShiftChip(Map<String, dynamic> shift) {
    final shiftType = shift['shift_type'] as String;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: _getShiftTypeColor(shiftType).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _getShiftTypeColor(shiftType), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            shift['guard_name'],
            style: AppTypography.labelMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xxxs),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.schedule, size: 12, color: context.colorScheme.onSurfaceVariant),
              const SizedBox(width: AppSpacing.xxxs),
              Text(
                '${shift['start_time']} - ${shift['end_time']}',
                style: AppTypography.labelSmall.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  int _getUniqueGuards() {
    final guardNames = _shifts.map((shift) => shift['guard_name']).toSet();
    return guardNames.length;
  }

  Color _getShiftTypeColor(String shiftType) {
    switch (shiftType) {
      case 'morning':
        return AppColors.warning;
      case 'afternoon':
        return AppColors.adminPrimary;
      case 'night':
        return AppColors.statusMedium;
      default:
        return context.colorScheme.onSurfaceVariant;
    }
  }

  String _getDayName(int dayIndex) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[dayIndex];
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
