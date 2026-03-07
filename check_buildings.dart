import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'lib/core/config/backend_config.dart';

void main() async {
  stdout.writeln('--- Checking Buildings Schema ---');

  // Initialize client
  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
    authOptions: AuthClientOptions(authFlowType: AuthFlowType.implicit),
  );

  try {
    stdout.writeln('Checking for "buildings" table...');
    // Try to select 1 row from buildings
    final response = await supabase.from('buildings').select().limit(1);
    stdout.writeln('✅ "buildings" table exists.');
    stdout.writeln('Sample data: $response');
  } catch (e) {
    stdout.writeln('❌ "buildings" table check failed.');
    stdout.writeln('Error: $e');
    stdout.writeln(
      '\nNOTE: If this failed with 404/PGRST204, the table does not exist.',
    );
  }
}
