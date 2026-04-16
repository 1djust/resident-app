import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme/app_theme.dart';
import 'core/config/backend_config.dart';
import 'core/services/supabase_service.dart';

import 'presentation/features/onboarding/screens/splash_screen.dart';
import 'presentation/features/onboarding/screens/reset_password_screen.dart';
import 'core/widgets/connectivity_wrapper.dart';

/// Global notifier that signals a password recovery event was detected.
/// Splash screen checks this to avoid navigating away before the reset screen appears.
final ValueNotifier<bool> passwordRecoveryDetected = ValueNotifier<bool>(false);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (FlutterErrorDetails details) {
    debugPrint('CRITICAL_CRASH_FOUND: ${details.exception}');
    debugPrint('CRITICAL_CRASH_STACK: ${details.stack}');
    FlutterError.presentError(details);
  };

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

class JustInApp extends StatefulWidget {
  const JustInApp({super.key});

  @override
  State<JustInApp> createState() => _JustInAppState();
}

class _JustInAppState extends State<JustInApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _setupAuthStateListener();
  }

  /// Listen for Supabase auth events.
  /// On mobile, when the user taps the reset password link in their email,
  /// the deep link (com.justin.justin://login-callback) opens the app,
  /// Supabase processes the token, and fires passwordRecovery event.
  void _setupAuthStateListener() {
    if (BackendConfig.isConfigured) {
      SupabaseService().client.auth.onAuthStateChange.listen((data) {
        final AuthChangeEvent event = data.event;
        if (event == AuthChangeEvent.passwordRecovery) {
          debugPrint('AuthEvent: Password recovery detected');
          passwordRecoveryDetected.value = true;
          _navigatorKey.currentState?.pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (context) => const ResetPasswordScreen(),
            ),
            (route) => false,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'JustIn',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        return ConnectivityWrapper(child: child);
      },
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
