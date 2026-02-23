import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'dart:math';
import '../config/backend_config.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();

  factory SupabaseService() => _instance;

  SupabaseService._internal();

  SupabaseClient get client => Supabase.instance.client;

  Future<void> initialize() async {
    await Supabase.initialize(
      url: BackendConfig.supabaseUrl,
      anonKey: BackendConfig.supabaseAnonKey,
    );
  }

  // Auth Methods
  Future<void> signInWithOtp(String phone) async {
    await client.auth.signInWithOtp(phone: phone);
  }

  Future<AuthResponse> verifyOtp(String phone, String token) async {
    return await client.auth.verifyOTP(
      type: OtpType.sms,
      token: token,
      phone: phone,
    );
  }

  Future<void> signOut() async {
    await client.auth.signOut();
  }

  Future<void> signInWithTestAccount() async {
    debugPrint('Attempts to sign in with test account...');
    try {
      await client.auth.signInWithPassword(
        email: 'test@example.com',
        password: 'password123',
      );
      debugPrint('Sign in successful');
    } catch (e) {
      debugPrint('Sign in failed: $e. Attempting to create account...');
      try {
        await client.auth.signUp(
          email: 'test@example.com',
          password: 'password123',
        );
        debugPrint('Account creation successful');
      } catch (signupError) {
        debugPrint('Error creating test account: $signupError');
        rethrow;
      }
    }
  }

  Future<void> createAdminUser() async {
    const email = 'admin@test.com';
    const password = 'password123';

    try {
      try {
        await client.auth.signInWithPassword(email: email, password: password);
      } catch (_) {
        await client.auth.signUp(email: email, password: password);
      }

      final user = client.auth.currentUser;
      if (user != null) {
        // Upsert profile with admin role
        await client.from('profiles').upsert({
          'id': user.id, // Correct column name for standard Supabase schema
          'role': 'property_manager',
          'full_name': 'Test Admin',
          // 'is_active': true, // Column likely missing or default
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    } catch (e) {
      debugPrint('Error creating admin user: $e');
      rethrow;
    }
  }

  // Building Methods
  Future<List<Map<String, dynamic>>> getBuildings() async {
    try {
      final response = await client
          .from('buildings')
          .select()
          .order('building_name', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching buildings: $e');
      return [];
    }
  }

  Future<void> addBuilding(String name) async {
    await client.from('buildings').insert({'building_name': name});
  }

  Future<void> updateBuilding(String id, String name) async {
    await client.from('buildings').update({'building_name': name}).eq('id', id);
  }

  Future<void> deleteBuilding(String id) async {
    await client.from('buildings').delete().eq('id', id);
  }

  // Emergency Methods
  Future<void> triggerPanic() async {
    final user = client.auth.currentUser;
    if (user == null) {
      debugPrint('Warning: Attempted to trigger panic without logged in user');
      return;
    }

    try {
      await client.from('emergency_alerts').insert({
        'user_id': user.id,
        'created_at': DateTime.now().toIso8601String(),
        'status': 'pending',
        'type': 'panic_button',
      });
    } catch (e) {
      debugPrint('Error triggering panic alert: $e');
      // For now, we consider it sent even if backend fails (UI shows sent)
      // In production, we might want offline queueing
    }
  }

  // Profile Methods
  Future<Map<String, dynamic>?> getProfile() async {
    final user = client.auth.currentUser;
    if (user == null) return null;
    try {
      final data = await client
          .from('profiles')
          .select('*, houses(house_number, streets(name, type))')
          .eq('id', user.id)
          .single();
      debugPrint('Profile fetched successfully: $data');
      return data;
    } catch (e) {
      debugPrint('Error fetching profile with relation: $e');

      // Fallback: Try fetching profile without relation
      try {
        debugPrint('Attempting fallback: Fetch profile without relation...');
        final data = await client
            .from('profiles')
            .select()
            .eq('id', user.id)
            .single();
        debugPrint('Fallback success: $data');
        return data;
      } catch (fallbackError) {
        debugPrint('Fallback failed: $fallbackError');
        return null;
      }
    }
  }

  // Street Methods
  Future<List<Map<String, dynamic>>> getStreets({
    bool onlyActive = true,
  }) async {
    try {
      var query = client.from('streets').select();
      if (onlyActive) {
        query = query.eq('is_active', true);
      }
      return List<Map<String, dynamic>>.from(
        await query.order('name', ascending: true),
      );
    } catch (e) {
      debugPrint('Error fetching streets: $e');
      return [];
    }
  }

  Future<String> addStreet(String name, String type) async {
    final response = await client
        .from('streets')
        .insert({'name': name, 'type': type, 'is_active': true})
        .select()
        .single();
    return response['id'] as String;
  }

  Future<void> updateStreet(String id, String name, String type) async {
    await client
        .from('streets')
        .update({'name': name, 'type': type})
        .eq('id', id);
  }

  Future<void> toggleStreetStatus(String id, bool isActive) async {
    await client.from('streets').update({'is_active': isActive}).eq('id', id);
  }

  // House Methods
  Future<List<Map<String, dynamic>>> getHouses(
    String streetId, {
    bool onlyActive = true,
  }) async {
    try {
      var query = client.from('houses').select().eq('street_id', streetId);

      if (onlyActive) {
        query = query.eq('is_active', true);
      }
      return List<Map<String, dynamic>>.from(
        await query.order('house_number', ascending: true),
      );
    } catch (e) {
      debugPrint('Error fetching houses: $e');
      return [];
    }
  }

  Future<void> addHouse(String streetId, String number) async {
    await client.from('houses').insert({
      'street_id': streetId,
      'house_number': number,
      'is_active': true,
    });
  }

  Future<void> updateHouse(String id, String number) async {
    await client.from('houses').update({'house_number': number}).eq('id', id);
  }

  Future<void> toggleHouseStatus(String id, bool isActive) async {
    await client.from('houses').update({'is_active': isActive}).eq('id', id);
  }

  // Helper method to generate UUID v4
  String _generateUuid() {
    final random = Random();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));

    // Set version (4) and variant bits
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    return '${_bytesToHex(bytes.sublist(0, 4))}-'
        '${_bytesToHex(bytes.sublist(4, 6))}-'
        '${_bytesToHex(bytes.sublist(6, 8))}-'
        '${_bytesToHex(bytes.sublist(8, 10))}-'
        '${_bytesToHex(bytes.sublist(10, 16))}';
  }

  String _bytesToHex(List<int> bytes) {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<void> createProfile(Map<String, dynamic> data) async {
    final user = client.auth.currentUser;

    final profileData = {
      'is_active': false, // Default to false (pending)
      'role': 'resident', // Default role if not provided
      'email': user?.email, // Ensure email is saved with profile
      ...data,
      'created_at': DateTime.now().toIso8601String(),
    };

    // Use authenticated user ID if available, otherwise generate UUID
    profileData['id'] = user?.id ?? _generateUuid();

    await client.from('profiles').upsert(profileData);
  }

  Future<void> updateProfileStatus(String userId, String status) async {
    // Map status 'approved' to is_active: true
    // Map 'rejected' or 'pending' to is_active: false
    final bool isActive = status == 'approved';
    await client
        .from('profiles')
        .update({'is_active': isActive})
        .eq('id', userId);
  }

  Future<void> deleteProfile(String userId) async {
    await client.from('profiles').delete().eq('id', userId);
  }

  Future<List<Map<String, dynamic>>> getPendingProfiles() async {
    try {
      final response = await client
          .from('profiles')
          .select()
          .eq('is_active', false) // Use is_active: false as pending
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching pending profiles: $e');
      return [];
    }
  }

  Stream<List<Map<String, dynamic>>> streamPendingProfiles() {
    return client
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('is_active', false)
        .order('created_at', ascending: false);
  }

  // Visitor Methods
  Future<List<Map<String, dynamic>>> getVisitors({String? status}) async {
    final user = client.auth.currentUser;
    if (user == null) return [];

    try {
      var query = client.from('visitors').select().eq('user_id', user.id);
      if (status != null) {
        query = query.eq('status', status);
      }
      return List<Map<String, dynamic>>.from(
        await query.order('created_at', ascending: false),
      );
    } catch (e) {
      debugPrint('Error fetching visitors: $e');
      return [];
    }
  }

  Future<void> createVisitor(Map<String, dynamic> data) async {
    final user = client.auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    final accessCode = (Random().nextInt(900000) + 100000).toString();

    await client.from('visitors').insert({
      ...data,
      'user_id': user.id,
      'status': 'pre_approved', // Default status
      'access_code': accessCode,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<Map<String, dynamic>?> validateAccessCode(String code) async {
    try {
      final response = await client
          .from('visitors')
          .select('*, profiles(full_name, houses(house_number))')
          .eq('access_code', code)
          .maybeSingle();

      if (response == null) return null;

      // Check if status is valid for entry (e.g. pre_approved)
      if (response['status'] != 'pre_approved') {
        throw Exception(
          'Visitor is not in pre-approved state (Status: ${response['status']})',
        );
      }

      return response;
    } catch (e) {
      debugPrint('Error validating access code: $e');
      rethrow;
    }
  }

  // Notification Methods
  Future<void> createNotification({
    required String title,
    required String message,
    String type = 'info',
    String? userId,
  }) async {
    try {
      await client.from('notifications').insert({
        'title': title,
        'message': message,
        'type': type,
        'user_id': userId,
        'is_read': false,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Error creating notification: $e');
      // Non-blocking error
    }
  }

  Stream<List<Map<String, dynamic>>> streamNotifications() {
    return client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false);
  }

  Stream<int> streamUnreadNotificationsCount() {
    return client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .order('created_at')
        .map((data) => data.where((n) => n['is_read'] == false).length);
  }

  // Activity Log Methods
  Future<List<Map<String, dynamic>>> getActivityLogs() async {
    final user = client.auth.currentUser;
    if (user == null) return [];

    try {
      return List<Map<String, dynamic>>.from(
        await client
            .from('activity_logs')
            .select()
            .eq('user_id', user.id)
            .order('created_at', ascending: false)
            .limit(10),
      );
    } catch (e) {
      debugPrint('Error fetching activity logs: $e');
      return [];
    }
  }

  // Security Dashboard Methods
  Future<Map<String, dynamic>> getSecurityStats() async {
    try {
      // 1. Guards on Duty: Count active sessions or specific status in profiles/shifts
      // For now, let's count profiles with role 'security_guard' who are 'is_active'
      final guardsResponse = await client
          .from('profiles')
          .select('id')
          .eq('role', 'security_guard')
          .eq('is_active', true)
          .count(CountOption.exact);
      final guardsOnDuty = guardsResponse.count;

      // 2. Active Patrols: Count 'in_progress' patrols
      final patrolsResponse = await client
          .from('patrols')
          .select('id')
          .eq('status', 'in_progress')
          .count(CountOption.exact);
      final activePatrols = patrolsResponse.count;

      // 3. Incidents Today: Created >= today start
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final incidentsTodayResponse = await client
          .from('incidents')
          .select('id')
          .gte('created_at', startOfDay.toIso8601String())
          .count(CountOption.exact);
      final incidentsToday = incidentsTodayResponse.count;

      // 4. Open Incidents: status NOT 'resolved' or 'closed'
      final openIncidentsResponse = await client
          .from('incidents')
          .select('id')
          .neq('status', 'resolved')
          .neq('status', 'closed')
          .count(CountOption.exact);
      final openIncidents = openIncidentsResponse.count;

      return {
        'guards_on_duty': guardsOnDuty,
        'total_guards':
            guardsOnDuty, // Placeholder, maybe fetch total registered guards
        'active_patrols': activePatrols,
        'incidents_today': incidentsToday,
        'incidents_open': openIncidents,
      };
    } catch (e) {
      debugPrint('Error fetching security stats: $e');
      return {
        'guards_on_duty': 0,
        'total_guards': 0,
        'active_patrols': 0,
        'incidents_today': 0,
        'incidents_open': 0,
      };
    }
  }

  Future<List<Map<String, dynamic>>> getCheckpoints() async {
    try {
      final response = await client
          .from('checkpoints')
          .select()
          .order('name', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching checkpoints: $e');
      return [];
    }
  }

  // Guard Dashboard Specific Methods
  Future<Map<String, dynamic>> getGuardStats(String userId) async {
    try {
      // 1. Visitors Today (Assigned to this guard? Or just total check-ins handled?)
      // For now, let's count visitors created/handled today
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);

      // Count visitors processed today (check-in/out)
      // Assuming 'updated_at' or 'entry_time' is tracked.
      // For simplicity, let's count visitors *created* today for now
      final visitorsResponse = await client
          .from('visitors')
          .select('id')
          .gte('created_at', startOfDay.toIso8601String())
          .count(CountOption.exact);

      // 2. Open Incidents (assigned to user?)
      // For now, count all open incidents (guard sees all)
      final incidentsResponse = await client
          .from('incidents')
          .select('id')
          .neq('status', 'resolved')
          .neq('status', 'closed')
          .count(CountOption.exact);

      // 3. Alerts (Panic buttons triggered today)
      final alertsResponse = await client
          .from('emergency_alerts')
          .select('id')
          .gte('created_at', startOfDay.toIso8601String())
          .count(CountOption.exact);

      return {
        'visitors': visitorsResponse.count,
        'incidents': incidentsResponse.count,
        'alerts': alertsResponse.count,
      };
    } catch (e) {
      debugPrint('Error fetching guard stats: $e');
      return {'visitors': 0, 'incidents': 0, 'alerts': 0};
    }
  }

  Future<Map<String, dynamic>?> getCurrentPatrol(String userId) async {
    try {
      // 1. Get active patrol
      final patrolResponse = await client
          .from('patrols')
          .select()
          .eq('guard_id', userId)
          .eq('status', 'in_progress')
          .maybeSingle();

      if (patrolResponse == null) return null;

      final patrolStartedAt = DateTime.parse(patrolResponse['started_at']);

      // 2. Get total checkpoints
      final allCheckpointsResponse = await client
          .from('checkpoints')
          .select('id, name, last_check');
      final allCheckpoints = List<Map<String, dynamic>>.from(
        allCheckpointsResponse,
      );
      final totalCheckpoints = allCheckpoints.length;

      // 3. Calculate progress (checkpoints updated AFTER patrol started)
      int checkedCount = 0;
      String? nextCheckpoint;

      for (var cp in allCheckpoints) {
        if (cp['last_check'] != null) {
          final lastCheck = DateTime.parse(cp['last_check']);
          if (lastCheck.isAfter(patrolStartedAt)) {
            checkedCount++;
          } else {
            // First unchecked point is "next"
            nextCheckpoint ??= cp['name'];
          }
        } else {
          nextCheckpoint ??= cp['name'];
        }
      }

      return {
        'id': patrolResponse['id'],
        'started_at': patrolResponse['started_at'],
        'checked_count': checkedCount,
        'total_checkpoints': totalCheckpoints,
        'next_checkpoint': nextCheckpoint ?? 'All Checked',
        'progress': totalCheckpoints > 0
            ? checkedCount / totalCheckpoints
            : 0.0,
      };
    } catch (e) {
      debugPrint('Error fetching current patrol: $e');
      return null;
    }
  }

  Future<void> startPatrol() async {
    final user = client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    await client.from('patrols').insert({
      'guard_id': user.id,
      'status': 'in_progress',
      'started_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> endPatrol(String patrolId) async {
    await client
        .from('patrols')
        .update({
          'status': 'completed',
          'ended_at': DateTime.now().toIso8601String(),
        })
        .eq('id', patrolId);
  }
}
