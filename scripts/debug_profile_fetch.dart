import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:just_in/core/config/backend_config.dart';

Future<void> main() async {
  stdout.writeln('--- Debugging All Profiles ---');

  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
  );

  try {
    stdout.writeln('Signing in as admin...');
    await supabase.auth.signInWithPassword(
      email: 'admin@test.com',
      password: 'password123',
    );

    // Find all recent profiles to manually scan for this user
    final response = await supabase
        .from('profiles')
        .select()
        .order('created_at', ascending: false)
        .limit(20);

    for (var profile in response) {
      stdout.writeln(
        'ID: ${profile['id']} | Name: ${profile['full_name']} | Email: ${profile['email']}',
      );
    }
  } catch (e) {
    stdout.writeln('Error: $e');
  }
}
