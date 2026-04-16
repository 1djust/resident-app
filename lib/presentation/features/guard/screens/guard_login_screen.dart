import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/buttons/app_button.dart';
import '../../../../widgets/inputs/app_text_field.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/utils/security_utils.dart';
import '../layout/guard_main_layout.dart';

class GuardLoginScreen extends StatefulWidget {
  const GuardLoginScreen({super.key});

  @override
  State<GuardLoginScreen> createState() => _GuardLoginScreenState();
}

class _GuardLoginScreenState extends State<GuardLoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _selectedShift;
  bool _isLoading = false;
  bool _obscurePassword = true;
  final _rateLimiter = LoginRateLimiter();

  final List<String> _shifts = [
    'Morning (6AM - 2PM)',
    'Afternoon (2PM - 10PM)',
    'Night (10PM - 6AM)',
  ];

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your email address first'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Password'),
        content: Text(
          'We will send a password reset link to:\n$email',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await SupabaseService().client.auth.resetPasswordForEmail(
        email,
        redirectTo: 'com.justin.justin://login-callback',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password reset link sent! Check your email.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _handleClockIn() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty || _selectedShift == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_rateLimiter.isLocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_rateLimiter.lockoutMessage),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final supabase = SupabaseService().client;

      // 1. Sign In
      await supabase.auth.signInWithPassword(email: email, password: password);

      // 2. Check Role
      final profile = await SupabaseService().getProfile();

      if (profile == null) {
        throw Exception('Profile not found.');
      }

      final role = profile['role'] as String?;
      final isActive = profile['is_active'] == true;

      if (role != 'security_guard' && role != 'security_supervisor') {
        // Not a guard - sign out immediately
        await supabase.auth.signOut();
        throw Exception('Access denied. Security personnel only.');
      }

      if (!isActive) {
        // Not approved
        await supabase.auth.signOut();
        throw Exception('Your account is pending approval.');
      }

      if (!mounted) return;

      // 3. Navigate to Guard Dashboard
      _rateLimiter.reset();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => GuardMainLayout(key: GuardMainLayout.layoutKey)),
      );
    } catch (e) {
      if (mounted) {
        _rateLimiter.recordFailure();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()), // Temporarily show raw error
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.of(context).size.height -
                  MediaQuery.of(context).padding.top -
                  MediaQuery.of(context).padding.bottom -
                  (AppSpacing.lg * 2),
            ),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              const Spacer(),
              const Icon(
                Icons.security_rounded,
                size: 64,
                color: AppColors.secondary600,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Guard Portal',
                style: AppTypography.headlineLarge.copyWith(
                  color: AppColors.secondary600,
                ),
                textAlign: TextAlign.center,
              ),
              Text(
                'Secure Access',
                style: AppTypography.bodyLarge.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxl),

              // Email Field
              AppTextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                label: 'Guard Email',
                hint: 'guard@example.com',
                prefixIcon: const Icon(Icons.email_outlined),
              ),
              const SizedBox(height: AppSpacing.md),

              // Password Field
              AppTextField(
                controller: _passwordController,
                label: 'Password',
                hint: 'Enter password',
                prefixIcon: const Icon(Icons.lock_outline),
                obscureText: _obscurePassword,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () {
                    setState(() => _obscurePassword = !_obscurePassword);
                  },
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _handleForgotPassword,
                  child: Text(
                    'Forgot Password?',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.secondary600,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Shift Selection
              DropdownButtonFormField<String>(
                initialValue: _selectedShift,
                decoration: InputDecoration(
                  labelText: 'Select Shift',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.md,
                  ),
                ),
                items: _shifts.map((shift) {
                  return DropdownMenuItem(value: shift, child: Text(shift));
                }).toList(),
                onChanged: (value) {
                  setState(() => _selectedShift = value);
                },
              ),
              const SizedBox(height: AppSpacing.xl),

              // Submit Button
              AppButton(
                text: 'CLOCK IN',
                onPressed: _isLoading ? () {} : _handleClockIn,
                variant: AppButtonVariant.primary,
                backgroundColor: AppColors.secondary600,
                size: AppButtonSize.lg,
                isFullWidth: true,
                isLoading: _isLoading,
              ),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Back to Role Selection',
                  style: AppTypography.bodyMedium.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
