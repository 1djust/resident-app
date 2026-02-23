import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class GuardStatsRow extends StatelessWidget {
  final int visitorCount;
  final int incidentCount;
  final int alertCount;

  const GuardStatsRow({
    super.key,
    this.visitorCount = 0,
    this.incidentCount = 0,
    this.alertCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _buildStatItem(
          'Visitors',
          visitorCount.toString(),
          AppColors.primary600,
        ),
        const SizedBox(width: AppSpacing.sm),
        _buildStatItem(
          'Incidents',
          incidentCount.toString(),
          AppColors.success,
        ),
        const SizedBox(width: AppSpacing.sm),
        _buildStatItem('Alerts', alertCount.toString(), AppColors.error),
      ],
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.sm,
          horizontal: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.outline),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: AppTypography.titleLarge.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
