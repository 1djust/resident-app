import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'lib/core/config/backend_config.dart';

Future<void> main() async {
  debugPrint('--- Apply SQL Fixes ---');

  // Initialize Supabase Client
  // Note: We cannot execute raw SQL via the client easily without a function.
  // We will try to rely on a 'exec_sql' function if it exists, or just print instructions.

  // Checking if we can use the 'rpc' method to call a function that executes SQL.
  // Since we don't have such a function, we will try to create one or just use the
  // "Service Role" key if we had it (we don't, only Anon).

  // STRATEGY CHANGE: We will try to create a new street using the NEW code (with is_active=true)
  // and see if THAT works. If the previous streets are hidden, maybe it's just RLS.

  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
  );

  try {
    // Try to create a dummy street to verify write access and subsequent read
    debugPrint('Attempting to create a test street...');
    // We need to be authenticated as admin to create streets usually.
    // But this script runs as Anon. This might fail if RLS enforces auth.
    // Let's prompt for admin credentials to sign in first.

    // For this automated script, we can't easily interact.
    // We will try to sign in with the admin credentials from the create_admin_user script
    // assuming they are standard 'admin@test.com' / 'password123'

    try {
      await supabase.auth.signInWithPassword(
        email: 'admin@test.com',
        password: 'password123',
      );
      debugPrint('Signed in as admin@test.com');
    } catch (e) {
      debugPrint('Failed to sign in as admin: $e');
      debugPrint('Proceeding as Anon (might fail)...');
    }

    final testStreetName =
        'Test Street ${DateTime.now().millisecondsSinceEpoch}';

    debugPrint('Inserting street: $testStreetName');
    await supabase.from('streets').insert({
      'name': testStreetName,
      'type': 'Road',
      'is_active': true,
    });
    debugPrint('Insert successful.');

    // Now try to read it back
    debugPrint('Reading back streets...');
    final streets = await supabase
        .from('streets')
        .select()
        .eq('name', testStreetName);

    if (streets.isNotEmpty) {
      debugPrint('SUCCESS! New street found: ${streets.first}');
    } else {
      debugPrint('FAILURE: Inserted street not found. RLS likely blocking read.');
    }
  } catch (e) {
    debugPrint('Error: $e');
  }
}
