import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/supabase_service.dart';

class LiveMapScreen extends StatefulWidget {
  const LiveMapScreen({super.key});

  @override
  State<LiveMapScreen> createState() => _LiveMapScreenState();
}

class _LiveMapScreenState extends State<LiveMapScreen> {
  final MapController _mapController = MapController();
  List<Map<String, dynamic>> _activeGuards = [];
  List<Map<String, dynamic>> _checkpoints = [];
  bool _isLoading = true;
  bool _hasCenteredOnGuard = false;
  final List<String> _debugLogs = [];
  StreamSubscription? _guardStreamSubscription;

  void _addLog(String log) {
    if (mounted) {
      setState(() {
        _debugLogs.insert(0, '${DateTime.now().hour}:${DateTime.now().minute}:${DateTime.now().second} - $log');
        if (_debugLogs.length > 20) _debugLogs.removeLast();
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _loadCheckpoints();
    _initDebugStream();
  }

  void _initDebugStream() {
    _addLog('Initializing Guard Stream...');
    _guardStreamSubscription = SupabaseService().streamGuardLocations().listen(
      (data) {
        if (!mounted) return;
        _addLog('Stream Update: ${data.length} total guards found.');
        
        final now = DateTime.now().toUtc();
        final List<Map<String, dynamic>> active = [];
        
        for (var g in data) {
          final name = g['full_name'] ?? 'Unknown';
          if (g['latitude'] == null || g['longitude'] == null) {
            _addLog('  - $name: lat/lng is null!');
            continue;
          }
          if (g['last_seen_at'] == null) {
            _addLog('  - $name: last_seen is null!');
            continue;
          }
          
          final String timeStr = g['last_seen_at'];
          final lastSeen = DateTime.tryParse(timeStr.endsWith('Z') || timeStr.contains('+') ? timeStr : '${timeStr}Z');
          
          if (lastSeen != null) {
            final diff = now.difference(lastSeen).inMinutes;
            if (diff <= 10 && diff >= -10) {
              active.add(g);
              _addLog('  - $name active (diff: $diff m)');
            } else {
              _addLog('  - $name skipped (diff: $diff m)');
            }
          }
        }
        
        setState(() {
          _activeGuards = active;
        });
      },
      onError: (err) => _addLog('STREAM ERROR: $err'),
      onDone: () => _addLog('Stream Closed.'),
    );
  }

  @override
  void dispose() {
    _guardStreamSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadCheckpoints() async {
    final checkpoints = await SupabaseService().getCheckpoints();
    if (mounted) {
      setState(() {
        _checkpoints = checkpoints;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Security Live Map [DEBUG]'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _hasCenteredOnGuard = false;
              _loadCheckpoints();
              _guardStreamSubscription?.cancel();
              _initDebugStream();
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _activeGuards.isNotEmpty ? AppColors.success : Colors.grey,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Guards: ${_activeGuards.length}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (_isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final activeGuards = _activeGuards;

          // Auto-center on the first guard if we haven't yet
          if (!_hasCenteredOnGuard && activeGuards.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && !_hasCenteredOnGuard) {
                final firstGuard = activeGuards.first;
                _mapController.move(
                  LatLng(firstGuard['latitude'], firstGuard['longitude']),
                  16.0,
                );
                setState(() => _hasCenteredOnGuard = true);
              }
            });
          }
          
          return Scaffold(
            body: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: const MapOptions(
                    initialCenter: LatLng(6.46520, 3.64542), // Crown Est
                    initialZoom: 16.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                      userAgentPackageName: 'com.justin.resident_app',
                    ),
                    // Checkpoint Markers
                    MarkerLayer(
                      markers: _checkpoints.where((cp) => cp['latitude'] != null).map((cp) {
                        return Marker(
                          point: LatLng(cp['latitude'], cp['longitude']),
                          width: 40,
                          height: 40,
                          child: _buildCheckpointMarker(cp),
                        );
                      }).toList(),
                    ),
                    // Guard Markers
                    MarkerLayer(
                      markers: activeGuards.map((guard) {
                        return Marker(
                          point: LatLng(guard['latitude'], guard['longitude']),
                          width: 50,
                          height: 50,
                          child: _buildGuardMarker(guard),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                // DEBUG OVERLAY
                Positioned(
                  left: 10,
                  bottom: 100,
                  child: Container(
                    width: 250,
                    height: 200,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('DEBUG LOG',
                                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                            Text('ID: ${SupabaseService().client.auth.currentUser?.id.substring(0, 5) ?? 'Anon'}',
                                style: const TextStyle(color: Colors.yellow, fontSize: 8)),
                          ],
                        ),
                        const Divider(color: Colors.white24),
                        Expanded(
                          child: ListView.builder(
                            itemCount: _debugLogs.length,
                            itemBuilder: (context, index) => Text(
                              _debugLogs[index],
                              style: const TextStyle(color: Colors.green, fontSize: 9, fontFamily: 'monospace'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            floatingActionButton: activeGuards.isNotEmpty
                ? FloatingActionButton.extended(
                    onPressed: () {
                      final firstGuard = activeGuards.first;
                      _mapController.move(
                        LatLng(firstGuard['latitude'], firstGuard['longitude']),
                        16.0,
                      );
                    },
                    backgroundColor: AppColors.adminPrimary,
                    icon: const Icon(Icons.my_location, color: Colors.white),
                    label: const Text('Focus on Guard', style: TextStyle(color: Colors.white)),
                  )
                : null,
          );
        },
      ),
    );
  }

  Widget _buildCheckpointMarker(Map<String, dynamic> cp) {
    final status = cp['status'] ?? 'secure';
    Color color;
    switch (status) {
      case 'alert':
        color = AppColors.error;
        break;
      case 'patrol_needed':
        color = AppColors.warning;
        break;
      default:
        color = AppColors.success;
    }

    return Tooltip(
      message: cp['name'],
      child: Icon(Icons.location_on, color: color, size: 30),
    );
  }

  Widget _buildGuardMarker(Map<String, dynamic> guard) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: AppColors.roleSecurity),
          ),
          child: Text(
            (guard['full_name'] ?? 'Guard').split(' ')[0],
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ),
        const Icon(Icons.shield, color: AppColors.roleSecurity, size: 30),
      ],
    );
  }
}
