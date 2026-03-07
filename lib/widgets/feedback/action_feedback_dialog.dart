import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/app_spacing.dart';
import '../buttons/app_button.dart';

enum FeedbackType { success, error, info, warning }

class ActionFeedbackDialog extends StatelessWidget {
  final FeedbackType type;
  final String title;
  final String description;
  final String primaryButtonText;
  final VoidCallback onPrimaryCallback;
  final String? secondaryButtonText;
  final VoidCallback? onSecondaryCallback;

  const ActionFeedbackDialog({
    super.key,
    required this.type,
    required this.title,
    required this.description,
    required this.primaryButtonText,
    required this.onPrimaryCallback,
    this.secondaryButtonText,
    this.onSecondaryCallback,
  });

  Color get _color {
    switch (type) {
      case FeedbackType.success:
        return AppColors.success;
      case FeedbackType.error:
        return AppColors.error;
      case FeedbackType.warning:
        return AppColors.warning;
      case FeedbackType.info:
        return AppColors.primary500;
    }
  }

  IconData get _icon {
    switch (type) {
      case FeedbackType.success:
        return Icons.check_circle_outline_rounded;
      case FeedbackType.error:
        return Icons.error_outline_rounded;
      case FeedbackType.warning:
        return Icons.warning_amber_rounded;
      case FeedbackType.info:
        return Icons.info_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: context.colorScheme.onSurface.withValues(alpha: 0.1),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: _color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(_icon, color: _color, size: 48),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                style: AppTypography.headlineSmall.copyWith(
                  color: context.colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                description,
                style: AppTypography.bodyMedium.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                text: primaryButtonText,
                onPressed: onPrimaryCallback,
                isFullWidth: true,
                backgroundColor: _color,
              ),
              if (secondaryButtonText != null &&
                  onSecondaryCallback != null) ...[
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: onSecondaryCallback,
                  child: Text(
                    secondaryButtonText!,
                    style: AppTypography.bodyMedium.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
