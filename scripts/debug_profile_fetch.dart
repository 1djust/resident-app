import 'package:supabase/supabase.dart';
import '../lib/core/config/backend_config.dart';

Future<void> main() async {
  // Hardcoding for debug script to ensure no env var issues
  const supabaseUrl = 'https://lomrnhgydbbevmtfgxiy.supabase.co';
  const supabaseKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImxvbXJuaGd5ZGJiZXZtdGZneGl5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzA2MjE2NTQsImV4cCI6MjA4NjE5NzY1NH0.QF-r-2EYQr5UjUhySave4at9VIqXL8T9Wn_PyDBE47E';

  print('Initializing Supabase with hardcoded values...');
  print('URL: $supabaseUrl');
  print('Key: ${supabaseKey.substring(0, 10)}...');

  final client = SupabaseClient(supabaseUrl, supabaseKey);

  final email = 'debug_admin_${DateTime.now().millisecondsSinceEpoch}@test.com';
  final password = 'password123';

  try {
    // 1. Sign Up/In
    print('Creating test user: $email');
    final authResponse = await client.auth.signUp(
      email: email,
      password: password,
    );
    print('SignUp response received. User: ${authResponse.user}');

    var user = authResponse.user;

    if (user == null) {
      print('SignUp returned null user. Trying SignIn...');
      final signInResponse = await client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      print('SignIn response received. User: ${signInResponse.user}');
      user = signInResponse.user;
    }

    if (user == null) {
      print('CRITICAL: Could not authenticate user. Aborting.');
      return;
    }

    final userId = user.id;
    print('User authenticated: $userId');

    // 2. Create Profile (Simulate what happens in the app/sql)
    print('Creating profile...');
    await client.from('profiles').upsert({
      'id': userId,
      'full_name': 'Debug Admin',
      'role': 'property_manager',
      'is_active': true,
      // Intentionally leaving house_id null as admins might not have one
    });

    // 3. Attempt Fetch using the EXACT query from SupabaseService
    print('Attempting to fetch profile with relation...');

    try {
      final data = await client
          .from('profiles')
          .select('*, houses(house_number, streets(name, type))')
          .eq('id', userId)
          .single();

      print('SUCCESS: Profile fetched successfully');
      print('Data: $data');

      if (data['houses'] == null) {
        print(
          'Note: "houses" field is null (Expected for admin without house)',
        );
      }
    } catch (fetchError) {
      print('\n!!! FETCH ERROR !!!');
      print('This is the error causing the app to redirect to onboarding:');
      print(fetchError.toString());
      print('\nPossible causes:');
      print('1. Schema mismatch: The "house_id" FK might be missing.');
      print(
        '2. Relation name mismatch: PostgREST might expect plural/singular.',
      );
      print('3. RLS Policy: You might not have permission to read "houses".');
    }
  } catch (e) {
    print('General Error: $e');
  }
}
