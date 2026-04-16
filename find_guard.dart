import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:just_in/core/config/backend_config.dart';

void main() async {
  await Supabase.initialize(
    url: BackendConfig.supabaseUrl,
    anonKey: BackendConfig.supabaseAnonKey,
  );

  final client = Supabase.instance.client;

  try {
    final profile = await client
        .from('profiles')
        .select()
        .eq('full_name', 'Rescued Guard')
        .maybeSingle();
    
    if (profile != null) {
      print('GUARD_ID: ${profile['id']}');
    } else {
      print('Guard not found.');
      // List all profiles to see what we have
      final all = await client.from('profiles').select('id, full_name, email, role');
      print('All Profiles: $all');
    }
  } catch (e) {
    print('Error: $e');
  }
}
