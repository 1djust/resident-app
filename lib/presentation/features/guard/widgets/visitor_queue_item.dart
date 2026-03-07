import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/cards/app_card.dart';

class VisitorQueueItem extends StatelessWidget {
  final String visitorName;
  final String residentName;
  final String unitNumber;
  final String timeWaiting;
  final VoidCallback? onCheckIn;
  final VoidCallback? onCallResident;
  final bool isCheckedIn;
  final String? accessCode;

  const VisitorQueueItem({
    super.key,
    required this.visitorName,
    required this.residentName,
    required this.unitNumber,
    required this.timeWaiting,
    this.onCheckIn,
    this.onCallResident,
    this.isCheckedIn = false,
    this.accessCode,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isCheckedIn
                  ? AppColors.success.withValues(alpha: 0.1)
                  : AppColors.primary100,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                visitorName.isNotEmpty ? visitorName[0].toUpperCase() : '?',
                style: AppTypography.titleMedium.copyWith(
                  color: isCheckedIn ? AppColors.success : AppColors.primary700,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(visitorName, style: AppTypography.titleMedium),
                Text(
                  'For $residentName ($unitNumber)',
                  style: AppTypography.bodySmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (accessCode != null) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Code: $accessCode',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.primary700,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isCheckedIn
                      ? AppColors.success.withValues(alpha: 0.1)
                      : AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isCheckedIn ? 'Active' : timeWaiting,
                  style: AppTypography.labelSmall.copyWith(
                    color: isCheckedIn ? AppColors.success : AppColors.warning,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (onCallResident != null)
                    _ActionButton(
                      icon: Icons.phone,
                      color: AppColors.primary600,
                      onTap: onCallResident!,
                    ),
                  if (!isCheckedIn && onCheckIn != null) ...[
                    const SizedBox(width: 8),
                    _ActionButton(
                      icon: Icons.login,
                      color: AppColors.success,
                      onTap: onCheckIn!,
                    ),
                  ],
                  if (isCheckedIn && onCheckIn != null) ...[
                    const SizedBox(width: 8),
                    _ActionButton(
                      icon: Icons.logout,
                      color: AppColors.error,
                      onTap:
                          onCheckIn!, // Re-using onCheckIn for toggle/checkout for now, or rename to onAction
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }
}
