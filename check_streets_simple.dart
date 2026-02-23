import 'package:supabase/supabase.dart';
import 'lib/core/config/backend_config.dart';

Future<void> main() async {
  print('--- Checking Streets via Anon Key ---');

  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
  );

  try {
    final streets = await supabase.from('streets').select();
    print('Found ${streets.length} streets:');
    for (final s in streets) {
      print('- ${s['name']} (${s['type']}) [Active: ${s['is_active']}]');
    }

    if (streets.isEmpty) {
      print(
        '\nNo streets found. If you added streets as Admin, this means either:',
      );
      print('1. They were not saved.');
      print(
        '2. RLS policies are blocking the Anon key (Run master_rls_fix.sql to fix this).',
      );
    }
  } catch (e) {
    print('Error: $e');
  }
}
