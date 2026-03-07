import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';
import '../widgets/active_shift_card.dart';
import '../widgets/guard_stats_row.dart';
import '../widgets/visitor_queue_item.dart';

class GuardDashboardScreen extends StatefulWidget {
  const GuardDashboardScreen({super.key});

  @override
  State<GuardDashboardScreen> createState() => _GuardDashboardScreenState();
}

class _GuardDashboardScreenState extends State<GuardDashboardScreen> {
  final _supabase = Supabase.instance.client;
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _stats;
  Map<String, dynamic>? _activePatrol;

  List<Map<String, dynamic>> _visitors = [];
  bool _isLoadingVisitors = true;
  RealtimeChannel? _visitorsChannel;

  @override
  void initState() {
    super.initState();
    _fetchData();
    _loadVisitors();
    _setupRealtimeSubscription();
  }

  @override
  void dispose() {
    if (_visitorsChannel != null) {
      _supabase.removeChannel(_visitorsChannel!);
    }
    super.dispose();
  }

  Future<void> _fetchData() async {
    final user = _supabase.auth.currentUser;
    if (user != null) {
      final profile = await SupabaseService().getProfile();
      final stats = await SupabaseService().getGuardStats(user.id);
      final patrol = await SupabaseService().getCurrentPatrol(user.id);

      if (mounted) {
        setState(() {
          _profile = profile;
          _stats = stats;
          _activePatrol = patrol;
        });
      }
    }
  }

  Future<void> _startPatrol() async {
    try {
      await SupabaseService().startPatrol();
      await _fetchData();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Patrol Started')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _endPatrol() async {
    if (_activePatrol == null) return;
    try {
      await SupabaseService().endPatrol(_activePatrol!['id']);
      await _fetchData();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Patrol Completed')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _loadVisitors() async {
    setState(() {
      _isLoadingVisitors = true;
    });
    try {
      final response = await _supabase
          .from('visitors')
          .select('*, profiles(full_name, houses(house_number))')
          .order('created_at', ascending: false);
      
      if (mounted) {
        setState(() {
          _visitors = List<Map<String, dynamic>>.from(response);
          _isLoadingVisitors = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching visitors: $e');
      if (mounted) {
        setState(() {
          _isLoadingVisitors = false;
        });
      }
    }
  }

  void _setupRealtimeSubscription() {
    _visitorsChannel = _supabase.channel('public:visitors').onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'visitors',
      callback: (payload) {
        final newRecord = payload.newRecord;
        if (mounted) {
          final visitorName = newRecord['name'] ?? 'A new visitor';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('New Visitor Expected: $visitorName'),
              backgroundColor: AppColors.primary600,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 5),
            ),
          );
          _loadVisitors();
          _fetchData(); // Refresh stats if there are any
        }
      },
    )..subscribe();
  }

  Future<void> _updateVisitorStatus(String id, String status) async {
    try {
      await _supabase
          .from('visitors')
          .update({
            'status': status,
            if (status == 'checked_in')
              'entry_time': DateTime.now().toIso8601String(),
            if (status == 'checked_out')
              'exit_time': DateTime.now().toIso8601String(),
          })
          .eq('id', id);
      
      await _loadVisitors(); // Refresh UI and visitors after status update
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error updating status: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final guardName = _profile?['full_name'] ?? 'Officer';

    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Good Afternoon, $guardName',
              style: AppTypography.titleMedium,
            ),
            Text(
              'Shift ends in 04:32:18', // Placeholder logic for now
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.secondary600,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.wifi, size: 16, color: AppColors.success),
                const SizedBox(width: 4),
                Text(
                  'Online',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await _fetchData();
          await _loadVisitors();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ActiveShiftCard(
                patrol: _activePatrol,
                onStartPatrol: _startPatrol,
                onEndPatrol: _endPatrol,
              ),
              const SizedBox(height: AppSpacing.lg),
              GuardStatsRow(
                visitorCount: _stats?['visitors'] ?? 0,
                incidentCount: _stats?['incidents'] ?? 0,
                alertCount: _stats?['alerts'] ?? 0,
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Visitor Queue', style: AppTypography.titleLarge),
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _loadVisitors,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Builder(
                builder: (context) {
                  if (_isLoadingVisitors && _visitors.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final activeVisitors = _visitors
                      .where((v) => v['status'] != 'checked_out')
                      .toList();

                  if (activeVisitors.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: Center(child: Text('No visitors in queue')),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: activeVisitors.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final visitor = activeVisitors[index];
                      final status = visitor['status'];
                      final isCheckedIn = status == 'checked_in';
                      final resident = visitor['profiles'] != null
                          ? visitor['profiles']['full_name']
                          : 'Unknown';
                      final unit =
                          (visitor['profiles'] != null &&
                              visitor['profiles']['houses'] != null)
                          ? visitor['profiles']['houses']['house_number']
                          : '-';

                      return VisitorQueueItem(
                        visitorName: visitor['name'] ?? 'Guest',
                        residentName: resident ?? 'Resident',
                        unitNumber: unit ?? '-',
                        timeWaiting: _getTimeText(visitor['created_at']),
                        isCheckedIn: isCheckedIn,
                        onCheckIn: status != 'checked_out'
                            ? () => _updateVisitorStatus(
                                visitor['id'],
                                isCheckedIn ? 'checked_out' : 'checked_in',
                              )
                            : null,
                        onCallResident: () {
                          // Placeholder for call functionality
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Calling resident...'),
                            ),
                          );
                        },
                        accessCode: visitor['access_code'],
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getTimeText(String? timestamp) {
    if (timestamp == null) return '';
    final diff = DateTime.now().difference(DateTime.parse(timestamp));
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }
}
