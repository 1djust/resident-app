import 'package:supabase_flutter/supabase_flutter.dart';
import 'lib/core/config/backend_config.dart';

void main() async {
  print('--- Fetching maintenance_requests Column Metadata ---');
  await Supabase.initialize(
    url: BackendConfig.supabaseUrl,
    anonKey: BackendConfig.supabaseAnonKey,
  );

  final client = Supabase.instance.client;

  try {
    // Attempting to query information_schema (might be restricted)
    final response = await client.rpc('get_table_columns', params: {'table_name': 'maintenance_requests'});
    print('RPC Result: $response');
  } catch (e) {
    print('RPC Error (expected if not defined): $e');
    
    try {
        // Fallback: Use my previous method of triggering hint
        final response = await client.from('maintenance_requests').select('this_does_not_exist').limit(1);
        print('Hint Success: $response');
    } catch (e) {
        print('COLUMNS HINT ERROR: $e');
    }
  }
}
