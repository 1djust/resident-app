import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

enum AppButtonVariant { primary, secondary, outline, ghost, tonal }

enum AppButtonSize { sm, md, lg }

class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final Widget? icon;
  final bool isLoading;
  final bool isFullWidth;

  const AppButton({
    super.key,
    required this.text,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.md,
    this.icon,
    this.isLoading = false,
    this.isFullWidth = false,
    this.backgroundColor,
    this.textColor,
  });

  final Color? backgroundColor;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final isDisabled = onPressed == null || isLoading;

    return SizedBox(
      width: isFullWidth ? double.infinity : null,
      height: _getHeight(),
      child: ElevatedButton(
        onPressed: isDisabled ? null : onPressed,
        style: _getStyle(),
        child: isLoading
            ? _buildLoader()
            : Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    IconTheme(
                      data: IconThemeData(
                        size: _getIconSize(),
                        color: _getTextColor(isDisabled),
                      ),
                      child: icon!,
                    ),
                    SizedBox(width: AppSpacing.xs),
                  ],
                  Text(
                    text,
                    style: _getTextStyle().copyWith(
                      color: _getTextColor(isDisabled),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  double _getHeight() {
    switch (size) {
      case AppButtonSize.sm:
        return 32;
      case AppButtonSize.md:
        return 44;
      case AppButtonSize.lg:
        return 56;
    }
  }

  double _getIconSize() {
    switch (size) {
      case AppButtonSize.sm:
        return 16;
      case AppButtonSize.md:
        return 20;
      case AppButtonSize.lg:
        return 24;
    }
  }

  TextStyle _getTextStyle() {
    switch (size) {
      case AppButtonSize.sm:
        return AppTypography.labelMedium;
      case AppButtonSize.md:
        return AppTypography.labelLarge;
      case AppButtonSize.lg:
        return AppTypography.titleMedium;
    }
  }

  Color _getTextColor(bool isDisabled) {
    if (isDisabled) return AppColors.textTertiary;
    if (textColor != null) return textColor!;

    switch (variant) {
      case AppButtonVariant.primary:
        return Colors.white;
      case AppButtonVariant.secondary:
        return Colors.white; // Assuming secondary (Teal) uses white text
      case AppButtonVariant.outline:
      case AppButtonVariant.ghost:
        return AppColors.primary600;
      case AppButtonVariant.tonal:
        return AppColors.primary700;
    }
  }

  ButtonStyle _getStyle() {
    return ElevatedButton.styleFrom(
      backgroundColor: _getBackgroundColor(),
      foregroundColor: _getTextColor(false), // Handled manually above
      elevation: _getElevation(),
      padding: _getPadding(),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: _getBorder(),
      ),
      disabledBackgroundColor: AppColors.surfaceVariant,
      disabledForegroundColor: AppColors.textTertiary,
    ).copyWith(
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (variant == AppButtonVariant.ghost ||
            variant == AppButtonVariant.outline) {
          return AppColors.primary50.withValues(alpha: 0.5);
        }
        return Colors.white.withValues(alpha: 0.1);
      }),
    );
  }

  Color _getBackgroundColor() {
    if (backgroundColor != null) return backgroundColor!;
    switch (variant) {
      case AppButtonVariant.primary:
        return AppColors.primary600;
      case AppButtonVariant.secondary:
        return AppColors.secondary500;
      case AppButtonVariant.outline:
      case AppButtonVariant.ghost:
        return Colors.transparent;
      case AppButtonVariant.tonal:
        return AppColors.primary100;
    }
  }

  double _getElevation() {
    if (variant == AppButtonVariant.primary ||
        variant == AppButtonVariant.secondary) {
      return 2; // Low elevation for filled buttons
    }
    return 0;
  }

  BorderSide _getBorder() {
    if (variant == AppButtonVariant.outline) {
      return const BorderSide(color: AppColors.outline, width: 1);
    }
    return BorderSide.none;
  }

  EdgeInsetsGeometry _getPadding() {
    switch (size) {
      case AppButtonSize.sm:
        return const EdgeInsets.symmetric(horizontal: AppSpacing.sm);
      case AppButtonSize.md:
        return const EdgeInsets.symmetric(horizontal: AppSpacing.md);
      case AppButtonSize.lg:
        return const EdgeInsets.symmetric(horizontal: AppSpacing.lg);
    }
  }

  Widget _buildLoader() {
    return SizedBox(
      width: _getIconSize(),
      height: _getIconSize(),
      child: CircularProgressIndicator(
        strokeWidth: 2,
        valueColor: AlwaysStoppedAnimation<Color>(_getTextColor(false)),
      ),
    );
  }
}
