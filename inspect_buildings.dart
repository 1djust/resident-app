import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'lib/core/config/backend_config.dart';

void main() async {
  stdout.writeln('--- Inspecting Buildings Schema ---');

  final supabase = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
    authOptions: AuthClientOptions(authFlowType: AuthFlowType.implicit),
  );

  try {
    // 1. Check if table is empty
    final existing = await supabase.from('buildings').select().limit(1);
    if (existing.isNotEmpty) {
      stdout.writeln('Found existing row: ${existing.first}');
      stdout.writeln('Keys: ${existing.first.keys.toList()}');
    } else {
      stdout.writeln('Table is empty. Trying to insert with "name"...');
      try {
        await supabase.from('buildings').insert({'name': 'Test Building'});
        stdout.writeln('Success with "name" column.');
      } catch (e) {
        stdout.writeln('Failed with "name". Error: $e');

        stdout.writeln('Trying "building_name"...');
        try {
          await supabase.from('buildings').insert({
            'building_name': 'Test Building',
          });
          stdout.writeln('Success with "building_name" column.');
        } catch (e2) {
          stdout.writeln('Failed with "building_name". Error: $e2');
        }
      }
    }
  } catch (e) {
    stdout.writeln('Error: $e');
  }
}
