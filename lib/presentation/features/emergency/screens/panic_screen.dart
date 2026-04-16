import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/buttons/app_button.dart';
import '../../../../core/services/supabase_service.dart';
import 'package:animate_do/animate_do.dart';

class PanicScreen extends StatefulWidget {
  const PanicScreen({super.key});

  @override
  State<PanicScreen> createState() => _PanicScreenState();
}

class _PanicScreenState extends State<PanicScreen> {
  int _countdown = 5;
  Timer? _timer;
  bool _isAlarmSent = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown > 0) {
        setState(() => _countdown--);
      } else {
        _sendAlarm();
      }
    });
  }

  void _cancelAlarm() {
    _timer?.cancel();
    Navigator.of(context).pop();
  }

  Future<void> _sendAlarm() async {
    _timer?.cancel();
    setState(() => _isAlarmSent = true);

    // Trigger alarm in backend
    await SupabaseService().triggerPanic();

    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Emergency Alert Sent! Security has been notified.'),
        backgroundColor: AppColors.error,
        duration: Duration(seconds: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.error,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!_isAlarmSent) ...[
              Text(
                'SENDING ALERT IN',
                style: AppTypography.titleLarge.copyWith(
                  color: Colors.white,
                  letterSpacing: 2.0,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Pulse(
                infinite: true,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.2),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      '$_countdown',
                      style: AppTypography.displayLarge.copyWith(
                        color: AppColors.error,
                        fontSize: 80,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Text(
                  'Security and your emergency contacts will be notified immediately.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyLarge.copyWith(color: Colors.white),
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: AppButton(
                  text: 'CANCEL',
                  onPressed: _cancelAlarm,
                  backgroundColor: Colors.white,
                  textColor: AppColors.error,
                  isFullWidth: true,
                  size: AppButtonSize.lg,
                ),
              ),
            ] else ...[
              ZoomIn(
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 120,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'ALERT SENT',
                style: AppTypography.headlineLarge.copyWith(
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Help is on the way.',
                style: AppTypography.titleLarge.copyWith(color: Colors.white70),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }
}
