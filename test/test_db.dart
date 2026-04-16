import 'package:supabase_flutter/supabase_flutter.dart';

// Run with: flutter test test/test_db.dart --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...

void main() async {
  const url = String.fromEnvironment('SUPABASE_URL');
  const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  if (url.isEmpty || anonKey.isEmpty) {
    print('ERROR: Supabase credentials not provided');
    return;
  }

  await Supabase.initialize(url: url, anonKey: anonKey);
  final client = Supabase.instance.client;

  try {
    print('Fetching checkpoints...');
    final checkpoints = await client.from('checkpoints').select();
    print('Checkpoints: $checkpoints');

    print('Fetching patrols...');
    final patrols = await client.from('patrols').select();
    print('Patrols: $patrols');
    
    print('Fetching profiles with latitude/longitude...');
    final profiles = await client.from('profiles').select('id, full_name, role, latitude, longitude').eq('role', 'security_guard');
    print('Guard Profiles: $profiles');

  } catch (e) {
    print('Error: $e');
  }
}
