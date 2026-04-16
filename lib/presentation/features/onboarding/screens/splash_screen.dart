import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/config/backend_config.dart';
import 'unit_verification_screen.dart';
import 'pending_approval_screen.dart';
import '../../../../core/services/supabase_service.dart';
import 'role_selection_screen.dart';
import '../../../layout/main_layout.dart';
import '../../admin/screens/admin_dashboard_screen.dart' as features;
import '../../../../main.dart' show passwordRecoveryDetected;

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    // Artificial delay for splash effect
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    // If a password recovery event was already detected, do NOT navigate.
    // The auth state listener in main.dart will handle routing to ResetPasswordScreen.
    if (passwordRecoveryDetected.value) {
      debugPrint('SplashScreen: Password recovery in progress, skipping normal navigation');
      return;
    }

    try {
      if (!BackendConfig.isConfigured) {
        throw Exception('Supabase is not configured. Please provide SUPABASE_URL and SUPABASE_ANON_KEY via --dart-define.');
      }

      final session = SupabaseService().client.auth.currentSession;
      if (session != null) {
        // Double-check: recovery event might have fired during the delay
        if (passwordRecoveryDetected.value) {
          debugPrint('SplashScreen: Password recovery detected after session check, skipping navigation');
          return;
        }
        // User is logged in, check if they have a profile
        final profile = await SupabaseService().getProfile();

        if (!mounted) return;

        if (profile != null) {
          // Profile exists, check role and status
          final role = profile['role'];
          final isActive = profile['is_active'] == true;

          if (role == 'admin' ||
              role == 'property_manager' ||
              role == 'estate_manager') {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (context) => const features.AdminDashboardScreen(),
              ),
            );
          } else if (isActive) {
            // Approved resident/guard
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (context) => const MainLayout()),
            );
          } else {
            // Profile exists but not active/approved
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (context) => const PendingApprovalScreen(),
              ),
            );
          }
        } else {
          // No profile, go to Onboarding
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const UnitVerificationScreen(),
            ),
          );
        }
      } else {
        // Not logged in
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const RoleSelectionScreen()),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(days: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.primary600, AppColors.primary800],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FadeInDown(
                duration: const Duration(milliseconds: 1000),
                child: SizedBox(
                  width: 120,
                  height: 120,
                  child: Image.asset(
                    'assets/images/light_city.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FadeInUp(
                duration: const Duration(milliseconds: 1000),
                delay: const Duration(milliseconds: 500),
                child: Column(
                  children: [
                    Text(
                      'Light City',
                      style: AppTypography.displayLarge.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your Community, Connected',
                      style: AppTypography.bodyLarge.copyWith(
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 60),
              FadeIn(
                delay: const Duration(milliseconds: 1500),
                child: const CircularProgressIndicator(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
