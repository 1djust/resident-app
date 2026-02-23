import 'package:supabase/supabase.dart';
import 'lib/core/config/backend_config.dart';

void main() async {
  print('--- Checking Buildings Schema ---');

  // Initialize client
  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
    authOptions: AuthClientOptions(authFlowType: AuthFlowType.implicit),
  );

  try {
    print('Checking for "buildings" table...');
    // Try to select 1 row from buildings
    final response = await supabase.from('buildings').select().limit(1);
    print('✅ "buildings" table exists.');
    print('Sample data: $response');
  } catch (e) {
    print('❌ "buildings" table check failed.');
    print('Error: $e');
    print(
      '\nNOTE: If this failed with 404/PGRST204, the table does not exist.',
    );
  }
}
