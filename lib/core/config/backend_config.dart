/// Supabase configuration.
///
/// The anon key is public by design — security is enforced via
/// Row Level Security (RLS) policies on the Supabase database.
///
/// REQUIRED: Pass credentials via --dart-define at build time:
///   flutter run --dart-define=SUPABASE_URL=https://your-project.supabase.co \
///               --dart-define=SUPABASE_ANON_KEY=your-anon-key
class BackendConfig {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
