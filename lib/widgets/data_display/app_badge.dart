import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

enum AppBadgeVariant { success, warning, error, info, neutral, primary }

class AppBadge extends StatelessWidget {
  final String text;
  final AppBadgeVariant variant;
  final bool isSmall;

  const AppBadge({
    super.key,
    required this.text,
    this.variant = AppBadgeVariant.neutral,
    this.isSmall = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? AppSpacing.xs : AppSpacing.sm,
        vertical: isSmall ? AppSpacing.xxxs : AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: _getBackgroundColor(),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: variant == AppBadgeVariant.neutral
            ? Border.all(color: AppColors.outline)
            : null,
      ),
      child: Text(
        text,
        style: (isSmall ? AppTypography.labelSmall : AppTypography.labelMedium)
            .copyWith(color: _getTextColor(), fontWeight: FontWeight.w600),
      ),
    );
  }

  Color _getBackgroundColor() {
    switch (variant) {
      case AppBadgeVariant.success:
        return AppColors.success.withValues(alpha: 0.1);
      case AppBadgeVariant.warning:
        return AppColors.warning.withValues(alpha: 0.1);
      case AppBadgeVariant.error:
        return AppColors.error.withValues(alpha: 0.1);
      case AppBadgeVariant.info:
        return AppColors.info.withValues(alpha: 0.1);
      case AppBadgeVariant.neutral:
        return Colors.transparent;
      case AppBadgeVariant.primary:
        return AppColors.primary50.withValues(alpha: 0.5);
    }
  }

  Color _getTextColor() {
    switch (variant) {
      case AppBadgeVariant.success:
        return AppColors.success;
      case AppBadgeVariant.warning:
        return AppColors.warning;
      case AppBadgeVariant.error:
        return AppColors.error;
      case AppBadgeVariant.info:
        return AppColors.info;
      case AppBadgeVariant.neutral:
        return AppColors.textSecondary;
      case AppBadgeVariant.primary:
        return AppColors.primary700;
    }
  }
}
