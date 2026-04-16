import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/buttons/app_button.dart';
import '../../../../core/services/supabase_service.dart';
import 'package:intl/intl.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';

class GuardPatrolScreen extends StatefulWidget {
  const GuardPatrolScreen({super.key});

  @override
  State<GuardPatrolScreen> createState() => _GuardPatrolScreenState();
}

class _GuardPatrolScreenState extends State<GuardPatrolScreen> {
  final SupabaseService _supabase = SupabaseService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _checkpoints = [];
  Map<String, dynamic>? _currentPatrol;
  StreamSubscription<Position>? _positionStream;
  LatLng? _currentLocation;
  final MapController _mapController = MapController();
  bool _isTrackingActive = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final user = _supabase.client.auth.currentUser;
      if (user != null) {
        final patrol = await _supabase.getCurrentPatrol(user.id);
        final checkpoints = await _supabase.getCheckpoints();
        
        if (mounted) {
          setState(() {
            _currentPatrol = patrol;
            _checkpoints = checkpoints;
          });
          
          if (patrol != null) {
            _startLocationTracking();
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading patrol data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _startPatrol() async {
    setState(() => _isLoading = true);
    await _supabase.startPatrol();
    await _loadData();
  }

  Future<void> _endPatrol() async {
    if (_currentPatrol == null) return;
    setState(() => _isLoading = true);
    
    try {
      await _supabase.endPatrol(_currentPatrol!['id'].toString());
      
      // Stop tracking when patrol ends
      _positionStream?.cancel();
      _positionStream = null;
      if (mounted) {
        setState(() => _isTrackingActive = false);
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Patrol ended successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      await _loadData();
    }
  }

  Future<void> _startLocationTracking() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    if (permission == LocationPermission.deniedForever) return;

    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen((Position position) {
      if (mounted) {
        setState(() {
          _currentLocation = LatLng(position.latitude, position.longitude);
          _isTrackingActive = true;
        });
        _supabase.updateLocation(position.latitude, position.longitude);
      }
    });

    _positionStream?.onError((error) {
      if (mounted) {
        setState(() => _isTrackingActive = false);
        debugPrint('Location stream error: $error');
      }
    });
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  Future<void> _markCheckpointComplete(String checkpointId) async {
    try {
      await _supabase.markCheckpointComplete(checkpointId);
      await _loadData(); // Refresh UI
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Checkpoint verified successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final patrolStartedAt = _currentPatrol != null
        ? DateTime.tryParse(_currentPatrol!['started_at'] ?? '')
        : null;

    Map<String, dynamic>? nextCp;
    List<Widget> checkpointWidgets = [];

    for (var cp in _checkpoints) {
      bool isCompleted = false;
      String timeStr = 'Pending';
      if (cp['last_check'] != null) {
        final lastCheck = DateTime.parse(cp['last_check']);
        if (patrolStartedAt != null && lastCheck.isAfter(patrolStartedAt)) {
          isCompleted = true;
          timeStr = DateFormat('hh:mm a').format(lastCheck.toLocal());
        }
      }

      if (!isCompleted && nextCp == null) {
        nextCp = cp;
      }

      bool isCurrent = nextCp != null && nextCp['id'] == cp['id'];

      checkpointWidgets.add(
        _buildCheckpointItem(
          cp['name'],
          timeStr,
          isCompleted,
          isCurrent: isCurrent,
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          // Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(1.3521, 103.8198),
              initialZoom: 16.0,
              onTap: (tapPosition, point) {
                // Future use
              },
            ),
            children: [
                    TileLayer(
                      urlTemplate: 'https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                      userAgentPackageName: 'com.justin.resident_app',
                    ),
              if (_currentLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentLocation!,
                      width: 80,
                      height: 80,
                      child: const Icon(
                        Icons.my_location,
                        color: AppColors.roleSecurity,
                        size: 32,
                      ),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: _checkpoints
                    .where((cp) => cp['latitude'] != null)
                    .map((cp) => Marker(
                          point: LatLng(cp['latitude'], cp['longitude']),
                          width: 40,
                          height: 40,
                          child: Icon(
                            Icons.location_on,
                            color: cp['status'] == 'alert'
                                ? AppColors.error
                                : AppColors.success,
                            size: 24,
                          ),
                        ))
                    .toList(),
              ),
            ],
          ),

          // Checkpoints Bottom Sheet
          DraggableScrollableSheet(
            initialChildSize: 0.35,
            minChildSize: 0.15,
            maxChildSize: 0.8,
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Patrol Checkpoints',
                          style: AppTypography.headlineSmall,
                        ),
                        if (_currentPatrol != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _isTrackingActive ? AppColors.success : AppColors.warning,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _isTrackingActive ? Icons.gps_fixed : Icons.gps_not_fixed,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _isTrackingActive ? 'GPS ACTIVE' : 'GPS WAIT',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Start Patrol Button
                    if (_currentPatrol == null)
                      AppButton(
                        text: 'Start New Patrol',
                        onPressed: _startPatrol,
                        isFullWidth: true,
                        backgroundColor: AppColors.secondary600,
                        icon: const Icon(Icons.play_arrow, color: Colors.white),
                      ),

                    // Current Checkpoint Card
                    if (nextCp != null)
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.secondary50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.secondary200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.secondary600,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Current',
                                    style: AppTypography.labelSmall.copyWith(
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  nextCp['name'] ?? 'Unknown',
                                  style: AppTypography.titleMedium,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Scan NFC tag or QR code to verify',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppButton(
                              text: 'Mark Complete',
                              onPressed: () => _markCheckpointComplete(nextCp!['id']),
                              isFullWidth: true,
                              backgroundColor: AppColors.secondary600,
                            ),
                          ],
                        ),
                      )
                    else if (_currentPatrol != null)
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.success),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.check_circle, color: AppColors.success, size: 48),
                            const SizedBox(height: 8),
                            Text(
                              'All Checkpoints Completed',
                              style: AppTypography.titleMedium.copyWith(color: AppColors.success),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppButton(
                              text: 'End Patrol',
                              onPressed: _endPatrol,
                              isFullWidth: true,
                              backgroundColor: AppColors.success,
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: AppSpacing.lg),

                    // List of generated checkpoint widgets
                    ...checkpointWidgets,
                  ],
                ),
              );
            },
          ),

          // Floating Incident Button
          Positioned(
            right: 16,
            bottom: 250, // Above the sheet usually
            child: FloatingActionButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Report Incident Dialog - Coming Soon'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              backgroundColor: AppColors.error,
              child: const Icon(Icons.report_problem, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckpointItem(
    String title,
    String time,
    bool isCompleted, {
    bool isCurrent = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: isCompleted
                  ? AppColors.success
                  : (isCurrent ? AppColors.secondary600 : Colors.grey[300]),
              shape: BoxShape.circle,
            ),
            child: isCompleted
                ? const Icon(Icons.check, size: 16, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: isCompleted || isCurrent
                  ? AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.bold,
                    )
                  : AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
            ),
          ),
          Text(
            time,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
