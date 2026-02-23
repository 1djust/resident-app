import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import 'unit_verification_screen.dart';
import 'pending_approval_screen.dart';
import '../../../../core/services/supabase_service.dart';
import 'role_selection_screen.dart';
import '../../../layout/main_layout.dart';
import '../../admin/screens/admin_dashboard_screen.dart' as features;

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

    final session = SupabaseService().client.auth.currentSession;
    if (session != null) {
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
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.security_rounded, // Placeholder for Shield+Home
                    size: 60,
                    color: Colors.white,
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
                      'JustIn',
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
