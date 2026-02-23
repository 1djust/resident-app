import 'package:supabase/supabase.dart';
import 'lib/core/config/backend_config.dart';
import 'dart:io';

Future<void> main() async {
  print('--- Debug Street Addition ---');

  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
  );

  try {
    // 1. Sign in as Admin
    print('Signing in as admin...');
    await supabase.auth.signInWithPassword(
      email: 'admin@test.com',
      password: 'password123',
    );
    print('Signed in.');

    // 2. Check existing streets
    print('\nChecking existing streets...');
    final streets = await supabase.from('streets').select();
    print('Found ${streets.length} streets:');
    for (var s in streets) {
      print('- ${s['name']} (${s['type']}) [Active: ${s['is_active']}]');
    }

    // 3. Try to add "PannVilla C"
    final newStreetName = "PannVilla C";
    final newStreetType = "Road";

    // Check if it already exists
    final exists = streets.any(
      (s) => s['name'] == newStreetName && s['type'] == newStreetType,
    );
    if (exists) {
      print(
        '\nWARNING: "$newStreetName" "$newStreetType" ALREADY EXISTS in the database!',
      );
      print(
        'If you don\'t see it in the app, it might be a UI filtering issue.',
      );
    } else {
      print('\nAttempting to insert "$newStreetName"...');
      try {
        await supabase.from('streets').insert({
          'name': newStreetName,
          'type': newStreetType,
          'is_active': true,
        });
        print('SUCCESS: Street added via script.');
      } catch (e) {
        print('FAILURE: Could not insert street. Error:');
        print(e);
      }
    }
  } catch (e) {
    print('Error: $e');
  }
}
