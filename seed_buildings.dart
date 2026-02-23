import 'package:supabase/supabase.dart';
import 'lib/core/config/backend_config.dart';

void main() async {
  print('--- Seeding Buildings ---');

  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
    authOptions: AuthClientOptions(authFlowType: AuthFlowType.implicit),
  );

  final buildings = ['Tower A', 'Tower B', 'Tower C', 'Tower D', 'Villas'];

  try {
    print('Authenticating as admin...');
    try {
      await supabase.auth.signInWithPassword(
        email: 'admin@test.com',
        password: 'password123',
      );
      print('✅ Authenticated.');
    } catch (e) {
      print(
        '⚠️ Authentication failed (User might not exist). Proceeding anonymously...',
      );
      // If auth fails, we try anyway (maybe public insert is allowed?), but likely it will fail again.
      // But this gives us a better chance if the user ran createAdminUser previously with these defaults.
    }

    print('Checking existing buildings...');
    final currentBuildings = await supabase.from('buildings').select();

    if (currentBuildings.isNotEmpty) {
      print('ℹ️ Table already has data. Skipping seed to avoid duplicates.');
      print('Current buildings: ${currentBuildings.length}');
      return;
    }

    print('Inserting ${buildings.length} buildings...');
    for (final name in buildings) {
      await supabase.from('buildings').insert({'building_name': name});
      print('  - Added: $name');
    }

    print('✅ Seeding complete!');
  } catch (e) {
    print('❌ Error seeding buildings: $e');
  }
}
