import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'lib/core/config/backend_config.dart';

Future<void> main() async {
  debugPrint('--- Checking Streets via Anon Key ---');

  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
  );

  try {
    final streets = await supabase.from('streets').select();
    debugPrint('Found ${streets.length} streets:');
    for (final s in streets) {
      debugPrint('- ${s['name']} (${s['type']}) [Active: ${s['is_active']}]');
    }

    if (streets.isEmpty) {
      debugPrint(
        '\nNo streets found. If you added streets as Admin, this means either:',
      );
      debugPrint('1. They were not saved.');
      debugPrint(
        '2. RLS policies are blocking the Anon key (Run master_rls_fix.sql to fix this).',
      );
    }
  } catch (e) {
    debugPrint('Error: $e');
  }
}
