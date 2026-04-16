import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/buttons/app_button.dart';
import '../../../../widgets/inputs/app_text_field.dart';
import '../../../../widgets/feedback/action_feedback_dialog.dart';
import 'unit_verification_screen.dart';
import '../../guard/screens/guard_login_screen.dart';
import '../../../layout/main_layout.dart';
import '../../admin/screens/admin_dashboard_screen.dart';
import 'pending_approval_screen.dart';

import '../../../../core/services/supabase_service.dart';
import '../../../../core/utils/security_utils.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isLoading = false;
  bool _isSignUpMode = true;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  final _rateLimiter = LoginRateLimiter();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleForgotPassword() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your email address first'),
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
        SnackBar(content: Text('Error: ${e.toString()}')),
      );
    }
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final phone = _phoneController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter email and password')),
      );
      return;
    }

    // CVE-JI-012: Rate limiting check
    if (_rateLimiter.isLocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_rateLimiter.lockoutMessage)),
      );
      return;
    }

    // CVE-JI-010: Password complexity for sign-up
    if (_isSignUpMode) {
      final passwordError = PasswordValidator.validate(password);
      if (passwordError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(passwordError)),
        );
        return;
      }

      // Confirm password match
      if (password != _confirmPasswordController.text.trim()) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Passwords do not match')),
        );
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      if (_isSignUpMode) {
        if (_isSignUpMode &&
            (firstName.isEmpty || lastName.isEmpty || phone.isEmpty)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please fill in all fields')),
          );
          setState(() => _isLoading = false);
          return;
        }

        // Sign up new user
        final authResponse = await SupabaseService().client.auth.signUp(
          email: email,
          password: password,
          data: {
            'first_name': firstName,
            'last_name': lastName,
            'phone': phone,
          },
        );

        if (!mounted) return;

        // Navigate to profile setup after sign-up
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => UnitVerificationScreen(
              firstName: firstName,
              lastName: lastName,
              phone: phone,
              userId: authResponse.user?.id,
              email: email,
            ),
          ),
        );
      } else {
        // Sign in existing user
        await SupabaseService().client.auth.signInWithPassword(
          email: email,
          password: password,
        );

        if (!mounted) return;

        _rateLimiter.reset(); // Reset on successful login

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Signed in successfully!')),
        );

        final profile = await SupabaseService().getProfile();

        if (!mounted) return;

        if (profile != null) {
          final role = profile['role'];
          final isActive = profile['is_active'] == true;
          final status = profile['status'];

          if (role == 'admin' ||
              role == 'property_manager' ||
              role == 'estate_manager') {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => const AdminDashboardScreen(),
              ),
              (route) => false,
            );
          } else if (status == 'rejected') {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Your account has been rejected. Please contact support.',
                ),
              ),
            );
            await SupabaseService().client.auth.signOut();
          } else if (isActive) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const MainLayout()),
              (route) => false,
            );
          } else {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (context) => const PendingApprovalScreen(),
              ),
            );
          }
        } else {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => UnitVerificationScreen(email: email),
            ),
          );
        }
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      _rateLimiter.recordFailure();
      if (e.code == 'user_already_exists') {
        showDialog(
          context: context,
          builder: (context) => ActionFeedbackDialog(
            type: FeedbackType.info,
            title: 'Account Exists',
            description:
                'This email is already associated with an account. Would you like to sign in instead?',
            primaryButtonText: 'Sign In',
            onPrimaryCallback: () {
              Navigator.pop(context);
              setState(() => _isSignUpMode = false);
            },
            secondaryButtonText: 'Cancel',
            onSecondaryCallback: () => Navigator.pop(context),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ErrorSanitizer.sanitize(e))),
        );
      }
    } catch (e) {
      if (!mounted) return;
      _rateLimiter.recordFailure();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorSanitizer.sanitize(e))),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _isSignUpMode ? 'Welcome Home' : 'Welcome Back',
                        style: AppTypography.headlineLarge,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _isSignUpMode
                            ? 'Create your account to get started'
                            : 'Sign in to your account',
                        style: AppTypography.bodyLarge.copyWith(
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      if (_isSignUpMode) ...[
                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                controller: _firstNameController,
                                label: 'First Name',
                                hint: 'John',
                                keyboardType: TextInputType.name,
                                prefixIcon: const Icon(Icons.person_outline),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: AppTextField(
                                controller: _lastNameController,
                                label: 'Last Name',
                                hint: 'Doe',
                                keyboardType: TextInputType.name,
                                prefixIcon: const Icon(Icons.person_outline),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          controller: _phoneController,
                          label: 'Phone Number',
                          hint: '+234 800 000 0000',
                          keyboardType: TextInputType.phone,
                          prefixIcon: const Icon(Icons.phone_outlined),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      AppTextField(
                        controller: _emailController,
                        label: 'Email',
                        hint: 'e.g. john@example.com',
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: const Icon(Icons.email_outlined),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        controller: _passwordController,
                        label: 'Password',
                        hint: 'Enter your password',
                        keyboardType: TextInputType.visiblePassword,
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
                      if (_isSignUpMode) ...[
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          controller: _confirmPasswordController,
                          label: 'Confirm Password',
                          hint: 'Re-enter your password',
                          keyboardType: TextInputType.visiblePassword,
                          prefixIcon: const Icon(Icons.lock_outline),
                          obscureText: _obscureConfirmPassword,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirmPassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                            onPressed: () {
                              setState(() => _obscureConfirmPassword = !_obscureConfirmPassword);
                            },
                          ),
                        ),
                      ],
                      if (!_isSignUpMode) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _handleForgotPassword,
                            child: Text(
                              'Forgot Password?',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.primary600,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        text: _isSignUpMode ? 'Sign Up' : 'Sign In',
                        onPressed: _handleLogin,
                        isLoading: _isLoading,
                        isFullWidth: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Center(
                        child: TextButton(
                          onPressed: () {
                            setState(() => _isSignUpMode = !_isSignUpMode);
                          },
                          child: Text(
                            _isSignUpMode
                                ? 'Already have an account? Sign In'
                                : 'Don\'t have an account? Sign Up',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.primary600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Row(
                        children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                            child: Text(
                              'or',
                              style: AppTypography.bodySmall.copyWith(
                                color: context.colorScheme.outline,
                              ),
                            ),
                          ),
                          const Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        text: 'I have a QR code',
                        variant: AppButtonVariant.outline,
                        isFullWidth: true,
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Scan QR Code'),
                              content: const Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.qr_code_scanner,
                                    size: 64,
                                    color: AppColors.primary500,
                                  ),
                                  SizedBox(height: 16),
                                  Text('Align QR code within the frame'),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'QR Code scanned successfully!',
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text('Simulate Scan'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const Spacer(),
                      Center(
                        child: TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const GuardLoginScreen(),
                              ),
                            );
                          },
                          child: Text(
                            'Guard Portal Access',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.secondary600,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Center(
                        child: TextButton(
                          onPressed: () {}, // Contact management
                          child: Text(
                            'Need help? Contact management',
                            style: AppTypography.bodySmall.copyWith(
                              color: context.colorScheme.outline,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
