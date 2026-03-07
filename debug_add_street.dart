import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'lib/core/config/backend_config.dart';

Future<void> main() async {
  stdout.writeln('--- Debug Street Addition ---');

  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
  );

  try {
    // 1. Sign in as Admin
    stdout.writeln('Signing in as admin...');
    await supabase.auth.signInWithPassword(
      email: 'admin@test.com',
      password: 'password123',
    );
    stdout.writeln('Signed in.');

    // 2. Check existing streets
    stdout.writeln('\nChecking existing streets...');
    final streets = await supabase.from('streets').select();
    stdout.writeln('Found ${streets.length} streets:');
    for (var s in streets) {
      stdout.writeln(
        '- ${s['name']} (${s['type']}) [Active: ${s['is_active']}]',
      );
    }

    // 3. Try to add "PannVilla C"
    final newStreetName = "PannVilla C";
    final newStreetType = "Road";

    // Check if it already exists
    final exists = streets.any(
      (s) => s['name'] == newStreetName && s['type'] == newStreetType,
    );
    if (exists) {
      stdout.writeln(
        '\nWARNING: "$newStreetName" "$newStreetType" ALREADY EXISTS in the database!',
      );
      stdout.writeln(
        'If you don\'t see it in the app, it might be a UI filtering issue.',
      );
    } else {
      stdout.writeln('\nAttempting to insert "$newStreetName"...');
      try {
        await supabase.from('streets').insert({
          'name': newStreetName,
          'type': newStreetType,
          'is_active': true,
        });
        debugPrint('SUCCESS: Street added via script.');
      } catch (e) {
        debugPrint('FAILURE: Could not insert street. Error:');
        debugPrint('$e');
      }
    }
  } catch (e) {
    debugPrint('Error: $e');
  }
}
