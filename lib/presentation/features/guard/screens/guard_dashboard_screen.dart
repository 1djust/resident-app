import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';
import '../widgets/visitor_queue_item.dart';
import '../layout/guard_main_layout.dart';
import 'guard_notifications_screen.dart';


class GuardDashboardScreen extends StatefulWidget {
  const GuardDashboardScreen({super.key});

  @override
  State<GuardDashboardScreen> createState() => _GuardDashboardScreenState();
}

class _GuardDashboardScreenState extends State<GuardDashboardScreen> {
  final _supabase = Supabase.instance.client;
  Map<String, dynamic>? _profile;
  // Map<String, dynamic>? _activePatrol;
  Map<String, dynamic>? _activeAttendance;

  List<Map<String, dynamic>> _visitors = [];
  bool _isLoadingVisitors = true;
  RealtimeChannel? _visitorsChannel;
  RealtimeChannel? _incidentsChannel;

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
    if (_incidentsChannel != null) {
      _supabase.removeChannel(_incidentsChannel!);
    }
    super.dispose();
  }

  Future<void> _fetchData() async {
    final user = _supabase.auth.currentUser;
    if (user != null) {
      final profile = await SupabaseService().getProfile();
      // final patrol = await SupabaseService().getCurrentPatrol(user.id);
      final attendance = await SupabaseService().getActiveAttendanceLog(user.id);

      if (mounted) {
        setState(() {
          _profile = profile;
          // _activePatrol = patrol;
          _activeAttendance = attendance;
        });
      }
    }
  }

  Future<void> _clockIn() async {
    try {
      await SupabaseService().clockIn();
      await _fetchData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Clocked In successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _clockOut() async {
    if (_activeAttendance == null) return;
    try {
      await SupabaseService().clockOut(_activeAttendance!['id']);
      await _fetchData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Clocked Out successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  /*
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
  */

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
    debugPrint('Setting up guard dashboard real-time subscriptions...');
    _visitorsChannel = _supabase.channel('visitors_dashboard_realtime').onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'visitors',
      callback: (payload) {
        debugPrint('VISITORS REALTIME EVENT: ${payload.eventType}');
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
        }
      },
    )..subscribe((status, error) {
      debugPrint('Visitors dashboard subscription status: $status');
      if (error != null) debugPrint('Visitors dashboard subscription error: $error');
    });

    _incidentsChannel = _supabase.channel('incidents_dashboard_realtime').onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'incidents',
      callback: (payload) {
        debugPrint('INCIDENTS DASHBOARD REALTIME EVENT: ${payload.eventType}');
        if (mounted) {
          if (payload.eventType == PostgresChangeEvent.insert) {
            final newIncident = payload.newRecord;
            final title = newIncident['title'] ?? 'New Incident';
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('ALERT: Incident Reported - $title'),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 8),
                action: SnackBarAction(
                  label: 'VIEW',
                  textColor: Colors.white,
                  onPressed: () {
                    // Switch to the Incidents tab (index 3)
                    GuardMainLayout.layoutKey.currentState?.switchToTab(3);
                  },
                ),
              ),
            );
          }
          _fetchData(); // Refresh stats
        }
      },
    )..subscribe((status, error) {
      debugPrint('Incidents dashboard subscription status: $status');
      if (error != null) debugPrint('Incidents dashboard subscription error: $error');
    });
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
        automaticallyImplyLeading: false,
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
                      builder: (context) => const GuardNotificationsScreen(),
                    ),
                  ).then((_) => _fetchData()); // Refresh on return
                },
              );
            },
          ),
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
              _buildAttendanceCard(),
              // const SizedBox(height: AppSpacing.lg),
              // ActiveShiftCard(
              //   patrol: _activePatrol,
              //   onStartPatrol: _startPatrol,
              //   onEndPatrol: _endPatrol,
              // ),
              const SizedBox(height: AppSpacing.lg),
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
    final date = DateTime.tryParse(timestamp);
    if (date == null) return 'N/A';
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }

  Widget _buildAttendanceCard() {
    final isClockedIn = _activeAttendance != null;
    final clockInTime = isClockedIn
        ? DateTime.tryParse(_activeAttendance!['clock_in'] ?? '')
        : null;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                isClockedIn ? Icons.timer : Icons.timer_off,
                color: isClockedIn ? AppColors.success : AppColors.secondary600,
                size: 24,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isClockedIn ? 'On Duty' : 'Off Duty',
                      style: AppTypography.titleMedium.copyWith(
                        color: isClockedIn ? AppColors.success : null,
                      ),
                    ),
                    if (isClockedIn && clockInTime != null)
                      Text(
                        'Clocked in at ${_formatClockTime(clockInTime)}',
                        style: AppTypography.bodySmall,
                      ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: isClockedIn ? _clockOut : _clockIn,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isClockedIn ? AppColors.error : AppColors.primary600,
                  foregroundColor: Colors.white,
                ),
                child: Text(isClockedIn ? 'Clock Out' : 'Clock In'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatClockTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}
