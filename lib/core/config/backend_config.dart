class BackendConfig {
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://lomrnhgydbbevmtfgxiy.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImxvbXJuaGd5ZGJiZXZtdGZneGl5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzA2MjE2NTQsImV4cCI6MjA4NjE5NzY1NH0.QF-r-2EYQr5UjUhySave4at9VIqXL8T9Wn_PyDBE47E',
  );
}
