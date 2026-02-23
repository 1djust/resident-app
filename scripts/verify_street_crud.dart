import 'package:supabase/supabase.dart';
import 'dart:io';

// Hardcoding for verification script
const supabaseUrl = 'https://lomrnhgydbbevmtfgxiy.supabase.co';
const supabaseKey =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImxvbXJuaGd5ZGJiZXZtdGZneGl5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzA2MjE2NTQsImV4cCI6MjA4NjE5NzY1NH0.QF-r-2EYQr5UjUhySave4at9VIqXL8T9Wn_PyDBE47E';

Future<void> main() async {
  final client = SupabaseClient(supabaseUrl, supabaseKey);

  print('--- 1. Authenticating as Admin ---');
  // 1. Authenticate as Admin
  try {
    final authResponse = await client.auth.signInWithPassword(
      email: 'justusolawole@gmail.com',
      password: 'password123',
    );

    if (authResponse.user == null) {
      print('Failed to login as admin.');
      return;
    }
    print(
      'Logged in as: ${authResponse.user!.email} (${authResponse.user!.id})',
    );

    // 2. Create a Test Street
    final testStreetName =
        'Test Street ${DateTime.now().millisecondsSinceEpoch}';
    print('\n--- 2. Creating Street: "$testStreetName" ---');

    final streetData = await client
        .from('streets')
        .insert({'name': testStreetName, 'type': 'Close', 'is_active': true})
        .select()
        .single();

    print('Street Created Successfully!');
    print('ID: ${streetData['id']}');
    print('Name: ${streetData['name']}');

    final streetId = streetData['id'];

    // 3. Verify Visibility as Admin
    print('\n--- 3. Verifying Visibility (Admin) ---');
    final adminStreets = await client
        .from('streets')
        .select()
        .eq('id', streetId);
    if (adminStreets.isNotEmpty) {
      print('SUCCESS: Admin can see the new street.');
    } else {
      print('FAILURE: Admin cannot see the new street (RLS Issue?)');
    }

    // 4. Verify Visibility as Anonymous/Public (Resident View)
    print('\n--- 4. Verifying Visibility (Public/Resident) ---');
    // Create a NEW client without auth to simulate public/anon access
    final publicClient = SupabaseClient(supabaseUrl, supabaseKey);

    final publicStreets = await publicClient
        .from('streets')
        .select()
        .eq('id', streetId);

    if (publicStreets.isNotEmpty) {
      print('SUCCESS: Public/Resident can see the new street.');
    } else {
      print('FAILURE: Public/Resident CANNOT see the new street.');
      print(
        'Possible Cause: "Public can view active streets" policy is missing or restrictive.',
      );
    }

    // Cleanup
    print('\n--- 5. Cleanup ---');
    await client.from('streets').delete().eq('id', streetId);
    print('Test street deleted.');
  } catch (e) {
    print('\n!!! ERROR !!!');
    print(e);
  }
}
