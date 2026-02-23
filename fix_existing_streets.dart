import 'package:supabase/supabase.dart';
import 'lib/core/config/backend_config.dart';
import 'dart:io';

Future<void> main() async {
  print('--- Fix Existing Streets (Set is_active = true) ---');

  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
    authOptions: AuthClientOptions(authFlowType: AuthFlowType.implicit),
  );

  try {
    // 1. Sign in as Admin
    print('Signing in as admin...');
    try {
      await supabase.auth.signInWithPassword(
        email: 'admin@test.com',
        password: 'password123',
      );
      print('Signed in successfully.');
    } catch (e) {
      print('Admin sign-in failed: $e');
      print('Cannot proceed without admin privileges (RLS enforcement).');
      return;
    }

    // 2. Fetch all streets
    final streets = await supabase.from('streets').select();
    print('Found ${streets.length} streets.');

    // 3. Update them
    int updatedCount = 0;
    for (final street in streets) {
      if (street['is_active'] != true) {
        print('Updating street: ${street['name']}...');
        await supabase
            .from('streets')
            .update({'is_active': true})
            .eq('id', street['id']);
        updatedCount++;
      }
    }

    // 4. Same for houses?
    // Let's assume houses might also be affected
    final houses = await supabase.from('houses').select();
    print('Found ${houses.length} houses.');

    for (final house in houses) {
      if (house['is_active'] != true) {
        // print('Updating house: ${house['house_number']}...');
        await supabase
            .from('houses')
            .update({'is_active': true})
            .eq('id', house['id']);
        updatedCount++;
      }
    }

    print('Fixed $updatedCount records (set is_active = true).');
  } catch (e) {
    print('Error: $e');
  }
}
