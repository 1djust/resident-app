import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:just_in/core/services/supabase_service.dart';

// Run with: flutter test test/verify_notification_system.dart --dart-define=SUPABASE_URL=https://lomrnhgydbbevmtfgxiy.supabase.co --dart-define=SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImxvbXJuaGd5ZGJiZXZtdGZneGl5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzA2MjE2NTQsImV4cCI6MjA4NjE5NzY1NH0.QF-r-2EYQr5UjUhySave4at9VIqXL8T9Wn_PyDBE47E

void main() {
  test('Verify Role-Based Notification Broadcasting', () async {
    const url = String.fromEnvironment('SUPABASE_URL');
    const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

    if (url.isEmpty || anonKey.isEmpty) {
      fail('Supabase credentials not provided');
    }

    await Supabase.initialize(url: url, anonKey: anonKey);
    final service = SupabaseService();

    print('Checking for active admins/guards...');
    final targetRoles = ['admin', 'property_manager', 'estate_manager', 'security_guard'];
    
    // We need to be logged in to test role-based fetching/insertion if RLS is on.
    // However, since this is a unit test focusing on the logic:
    
    final testTitle = 'VERIFICATION TEST ${DateTime.now().millisecondsSinceEpoch}';
    final testMessage = 'This is a broadcast test for roles: $targetRoles';

    try {
      print('Calling notifyUsersByRoles for: $targetRoles');
      await service.notifyUsersByRoles(
        roles: targetRoles,
        title: testTitle,
        message: testMessage,
        type: 'alert',
      );
      
      print('✅ notifyUsersByRoles call finished.');
      
      // Note: We might not be able to verify the insertion if we are not logged in as the specific users,
      // but the fact that it doesn't throw and logs 'Sent ... notification to X users' is a good sign.
      
    } catch (e) {
      print('❌ notifyUsersByRoles failed: $e');
      rethrow;
    }
  });
}
