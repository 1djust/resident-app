import 'package:supabase/supabase.dart';
import 'lib/core/config/backend_config.dart';

void main() async {
  print('--- Inspecting Buildings Schema ---');

  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
    authOptions: AuthClientOptions(authFlowType: AuthFlowType.implicit),
  );

  try {
    // 1. Check if table is empty
    final existing = await supabase.from('buildings').select().limit(1);
    if (existing.isNotEmpty) {
      print('Found existing row: ${existing.first}');
      print('Keys: ${existing.first.keys.toList()}');
    } else {
      print('Table is empty. Trying to insert with "name"...');
      try {
        await supabase.from('buildings').insert({'name': 'Test Building'});
        print('Success with "name" column.');
      } catch (e) {
        print('Failed with "name". Error: $e');

        print('Trying "building_name"...');
        try {
          await supabase.from('buildings').insert({
            'building_name': 'Test Building',
          });
          print('Success with "building_name" column.');
        } catch (e2) {
          print('Failed with "building_name". Error: $e2');
        }
      }
    }
  } catch (e) {
    print('Error: $e');
  }
}
