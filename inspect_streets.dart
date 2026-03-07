import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'lib/core/config/backend_config.dart';

Future<void> main() async {
  debugPrint('--- Inspect Streets and Houses ---');

  // Initialize Supabase Client
  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
  );

  try {
    // 1. Fetch Streets (All)
    debugPrint('\nFetching all streets (without RLS constraint for Anon Key)...');
    final streets = await supabase.from('streets').select().order('created_at');

    if (streets.isEmpty) {
      debugPrint('No streets found.');
    } else {
      debugPrint('Found ${streets.length} streets:');
      for (final street in streets) {
        debugPrint(
          '- [${street['is_active'] ? 'ACTIVE' : 'INACTIVE'}] ${street['name']} ${street['type']} (ID: ${street['id']})',
        );
      }
    }

    // 2. Fetch Houses for the first street (if any)
    if (streets.isNotEmpty) {
      final firstStreetId = streets.first['id'];
      debugPrint('\nFetching houses for first street ID: $firstStreetId ...');
      final houses = await supabase
          .from('houses')
          .select()
          .eq('street_id', firstStreetId)
          .order('house_number');

      if (houses.isEmpty) {
        debugPrint('No houses found for this street.');
      } else {
        debugPrint('Found ${houses.length} houses:');
        for (final house in houses) {
          debugPrint(
            '- [${house['is_active'] ? 'ACTIVE' : 'INACTIVE'}] ${house['house_number']} (ID: ${house['id']})',
          );
        }
      }
    }
  } catch (e) {
    debugPrint('Error: $e');
  }
}
