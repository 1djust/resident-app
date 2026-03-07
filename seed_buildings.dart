import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'lib/core/config/backend_config.dart';

void main() async {
  stdout.writeln('--- Seeding Buildings ---');

  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
    authOptions: AuthClientOptions(authFlowType: AuthFlowType.implicit),
  );

  final buildings = ['Tower A', 'Tower B', 'Tower C', 'Tower D', 'Villas'];

  try {
    stdout.writeln('Authenticating as admin...');
    try {
      await supabase.auth.signInWithPassword(
        email: 'admin@test.com',
        password: 'password123',
      );
      stdout.writeln('✅ Authenticated.');
    } catch (e) {
      stdout.writeln(
        '⚠️ Authentication failed (User might not exist). Proceeding anonymously...',
      );
      // If auth fails, we try anyway (maybe public insert is allowed?), but likely it will fail again.
      // But this gives us a better chance if the user ran createAdminUser previously with these defaults.
    }

    stdout.writeln('Checking existing buildings...');
    final currentBuildings = await supabase.from('buildings').select();

    if (currentBuildings.isNotEmpty) {
      stdout.writeln('ℹ️ Table already has data. Skipping seed to avoid duplicates.');
      stdout.writeln('Current buildings: ${currentBuildings.length}');
      return;
    }

    stdout.writeln('Inserting ${buildings.length} buildings...');
    for (final name in buildings) {
      await supabase.from('buildings').insert({'building_name': name});
      stdout.writeln('  - Added: $name');
    }

    stdout.writeln('✅ Seeding complete!');
  } catch (e) {
    stdout.writeln('❌ Error seeding buildings: $e');
  }
}
