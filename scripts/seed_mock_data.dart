import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:just_in/core/config/backend_config.dart';

Future<void> main() async {
  stdout.writeln('--- Seeding Real Data ---');

  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
  );

  try {
    stdout.writeln('Signing in as target user...');

    // Sign in directly as the user whose UI we are targeting
    // If the password fails, user may need to provide their actual password
    // or we bypass RLS by using a service_role key temporarily if available.
    // Usually password123 is what test accounts use.
    await supabase.auth.signInWithPassword(
      email: 'kobah78440@iaciu.com',
      password: 'password123',
    );

    final user = supabase.auth.currentUser;
    if (user == null) {
      stdout.writeln('Failed to login as kobah78440@iaciu.com.');
      return;
    }

    final targetUserId = user.id;

    stdout.writeln('Signed in as UI user: $targetUserId');

    // Create pre-approved visitors
    stdout.writeln('Creating expected visitors...');
    await supabase.from('visitors').insert([
      {
        'name': 'Sarah Johnson',
        'phone': '1234567890',
        'purpose': 'guest',
        'status': 'pre_approved',
        'arrival_date': DateTime.now().toIso8601String().split('T')[0],
        'arrival_time': '10:00 AM',
        'user_id': targetUserId,
      },
      {
        'name': 'Amazon Delivery',
        'phone': '0987654321',
        'purpose': 'delivery',
        'status': 'pre_approved',
        'arrival_date': DateTime.now().toIso8601String().split('T')[0],
        'arrival_time': '02:00 PM',
        'user_id': targetUserId,
      },
      {
        'name': 'Cable Repair Team',
        'phone': '5551239876',
        'purpose': 'maintenance',
        'status': 'history',
        'arrival_date': DateTime.now()
            .subtract(const Duration(days: 2))
            .toIso8601String()
            .split('T')[0],
        'arrival_time': '09:30 AM',
        'user_id': targetUserId,
      },
    ]);

    // Create activity logs
    stdout.writeln('Creating activity logs...');
    await supabase.from('activity_logs').insert([
      {
        'title': 'Maintenance Scheduled',
        'description': 'Plumbing repair for Unit 4B',
        'event_type': 'maintenance',
        'created_at': DateTime.now()
            .subtract(const Duration(hours: 2))
            .toIso8601String(),
        'user_id': targetUserId,
      },
      {
        'title': 'Visitor Arrived',
        'description': 'Michael Chen checked in at Main Gate',
        'event_type': 'visitor',
        'created_at': DateTime.now()
            .subtract(const Duration(minutes: 45))
            .toIso8601String(),
        'user_id': targetUserId,
      },
      {
        'title': 'Community Alert',
        'description': 'Water shutoff maintenance tomorrow 10AM-2PM',
        'event_type': 'alert',
        'created_at': DateTime.now()
            .subtract(const Duration(days: 1))
            .toIso8601String(),
        'user_id': targetUserId,
      },
    ]);

    stdout.writeln('Successfully seeded real data!');
  } catch (e) {
    stdout.writeln('Error seeding data: $e');
  }
}
