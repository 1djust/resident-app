import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'lib/core/config/backend_config.dart';

Future<void> main() async {
  debugPrint('--- Fix Existing Streets (Set is_active = true) ---');

  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
    authOptions: AuthClientOptions(authFlowType: AuthFlowType.implicit),
  );

  try {
    // 1. Sign in as Admin
    debugPrint('Signing in as admin...');
    try {
      await supabase.auth.signInWithPassword(
        email: 'admin@test.com',
        password: 'password123',
      );
      debugPrint('Signed in successfully.');
    } catch (e) {
      debugPrint('Admin sign-in failed: $e');
      debugPrint('Cannot proceed without admin privileges (RLS enforcement).');
      return;
    }

    // 2. Fetch all streets
    final streets = await supabase.from('streets').select();
    debugPrint('Found ${streets.length} streets.');

    // 3. Update them
    int updatedCount = 0;
    for (final street in streets) {
      if (street['is_active'] != true) {
        debugPrint('Updating street: ${street['name']}...');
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
    debugPrint('Found ${houses.length} houses.');

    for (final house in houses) {
      if (house['is_active'] != true) {
        // debugPrint('Updating house: ${house['house_number']}...');
        await supabase
            .from('houses')
            .update({'is_active': true})
            .eq('id', house['id']);
        updatedCount++;
      }
    }

    debugPrint('Fixed $updatedCount records (set is_active = true).');
  } catch (e) {
    debugPrint('Error: $e');
  }
}
