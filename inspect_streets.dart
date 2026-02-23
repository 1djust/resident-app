import 'package:supabase/supabase.dart';
import 'lib/core/config/backend_config.dart';
import 'dart:io';

Future<void> main() async {
  print('--- Inspect Streets and Houses ---');

  // Initialize Supabase Client
  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
  );

  try {
    // 1. Fetch Streets (All)
    print('\nFetching all streets (without RLS constraint for Anon Key)...');
    final streets = await supabase.from('streets').select().order('created_at');

    if (streets.isEmpty) {
      print('No streets found.');
    } else {
      print('Found ${streets.length} streets:');
      for (final street in streets) {
        print(
          '- [${street['is_active'] ? 'ACTIVE' : 'INACTIVE'}] ${street['name']} ${street['type']} (ID: ${street['id']})',
        );
      }
    }

    // 2. Fetch Houses for the first street (if any)
    if (streets.isNotEmpty) {
      final firstStreetId = streets.first['id'];
      print('\nFetching houses for first street ID: $firstStreetId ...');
      final houses = await supabase
          .from('houses')
          .select()
          .eq('street_id', firstStreetId)
          .order('house_number');

      if (houses.isEmpty) {
        print('No houses found for this street.');
      } else {
        print('Found ${houses.length} houses:');
        for (final house in houses) {
          print(
            '- [${house['is_active'] ? 'ACTIVE' : 'INACTIVE'}] ${house['house_number']} (ID: ${house['id']})',
          );
        }
      }
    }
  } catch (e) {
    print('Error: $e');
  }
}
