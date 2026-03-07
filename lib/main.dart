import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'core/theme/app_theme.dart';
import 'core/config/backend_config.dart';
import 'core/services/supabase_service.dart';

import 'presentation/features/onboarding/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Graceful error widget in production
  if (kReleaseMode) {
    ErrorWidget.builder = (FlutterErrorDetails details) {
      return Material(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Something went wrong.\nPlease restart the app.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red.shade700, fontSize: 16),
            ),
          ),
        ),
      );
    };
  }

  // Initialize Backend Services
  if (!BackendConfig.isConfigured) {
    debugPrint(
      '⚠️ Supabase not configured. '
      'Pass --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=... at build time.',
    );
  } else {
    try {
      await SupabaseService().initialize();
    } catch (e) {
      debugPrint('Supabase initialization failed: $e');
    }
  }

  runApp(const JustInApp());
}

class JustInApp extends StatelessWidget {
  const JustInApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'JustIn',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
