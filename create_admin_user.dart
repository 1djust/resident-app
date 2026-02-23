import 'package:supabase/supabase.dart';
import 'lib/core/config/backend_config.dart';

import 'dart:io';

void main() async {
  print('--- Create Admin User ---');

  stdout.write('Enter Admin Email: ');
  final adminEmail = stdin.readLineSync()?.trim();

  if (adminEmail == null || adminEmail.isEmpty) {
    print('Email is required.');
    return;
  }

  stdout.write('Enter Admin Password (min 6 chars): ');
  // Note: stdin.readLineSync() echoes password. For real CLI apps, use a package to hide it.
  final adminPassword = stdin.readLineSync()?.trim();

  if (adminPassword == null || adminPassword.length < 6) {
    print('Password must be at least 6 characters.');
    return;
  }

  stdout.write('Enter Admin Name [System Administrator]: ');
  String? inputName = stdin.readLineSync()?.trim();
  final adminName = (inputName == null || inputName.isEmpty)
      ? 'System Administrator'
      : inputName;

  print('\nInitializing Supabase...');
  // Use SupabaseClient directly to avoid Flutter dependencies in CLI script
  // Use SupabaseClient directly with custom auth options to avoid storage issues in CLI
  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
    authOptions: AuthClientOptions(authFlowType: AuthFlowType.implicit),
  );

  try {
    print('Attempting to create/sign in user: $adminEmail');

    AuthResponse response;
    try {
      // Try to sign up first
      response = await supabase.auth.signUp(
        email: adminEmail,
        password: adminPassword,
        data: {'full_name': adminName},
      );
      print('User signed up successfully.');
    } catch (e) {
      print('Sign up failed with error: $e');
      // If user exists, sign in
      print('User might already exist, attempting sign in...');
      try {
        response = await supabase.auth.signInWithPassword(
          email: adminEmail,
          password: adminPassword,
        );
        print('User signed in successfully.');
      } catch (signInError) {
        print('\n--- ERROR DETAILS ---');
        print('Sign Up Error: $e');
        print('Sign In Error: $signInError');
        print('---------------------');
        print('Possible causes:');
        print(
          '1. Signups might be disabled in your Supabase project settings.',
        );
        print('2. Email verification might be required (check your inbox).');
        print(
          '3. You might be using an incorrect API URL or Key in backend_config.dart.',
        );
        return;
      }
    }

    final user = response.user;
    if (user == null) {
      print('Error: Could not retrieve user.');
      return;
    }

    print('User ID: ${user.id}');
    print('Updating profile to ADMIN role and APPROVED status...');

    await supabase.from('profiles').upsert({
      'id': user.id,
      'full_name': adminName,
      // 'email': adminEmail, // Email is not in the profiles table schema
      'role': 'admin',
      // 'status': 'approved', // Status column is confirmed missing
      'is_active': true, // Ensure the user is active
      'created_at': DateTime.now().toIso8601String(),
    });

    print('\n----------- SUCCESS -----------');
    print('User $adminEmail is now an ADMIN.');
    print('You can now log in to the app with these credentials.');
    print('-------------------------------');
  } catch (e) {
    print('Error: $e');
  }
}
