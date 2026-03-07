import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/buttons/app_button.dart';

class ActiveShiftCard extends StatelessWidget {
  final Map<String, dynamic>? patrol;
  final VoidCallback? onStartPatrol;
  final VoidCallback? onEndPatrol;

  const ActiveShiftCard({
    super.key,
    this.patrol,
    this.onStartPatrol,
    this.onEndPatrol,
  });

  @override
  Widget build(BuildContext context) {
    if (patrol == null) {
      return _buildStartPatrolCard();
    }

    final checked = patrol!['checked_count'] ?? 0;
    final total = patrol!['total_checkpoints'] ?? 0;
    final progress = patrol!['progress'] ?? 0.0;
    final nextCheckpoint = patrol!['next_checkpoint'] ?? 'Unknown';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Active Patrol', style: AppTypography.titleLarge),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.secondary100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'In Progress',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.secondary700,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Progress',
                      style: AppTypography.labelSmall.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$checked/$total checkpoints',
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Next Checkpoint',
                      style: AppTypography.labelSmall.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      nextCheckpoint,
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LinearProgressIndicator(
            value: progress.toDouble(),
            backgroundColor: AppColors.secondary100,
            valueColor: const AlwaysStoppedAnimation<Color>(
              AppColors.secondary600,
            ),
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            text: 'End Patrol',
            onPressed: onEndPatrol,
            isFullWidth: true,
            variant: AppButtonVariant.primary,
            backgroundColor: AppColors.error,
          ),
        ],
      ),
    );
  }

  Widget _buildStartPatrolCard() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            Icons.local_police_outlined,
            size: 48,
            color: AppColors.secondary600,
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Ready for Patrol', style: AppTypography.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Start a new patrol route to track checkpoints.',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            text: 'Start Patrol',
            onPressed: onStartPatrol,
            isFullWidth: true,
            variant: AppButtonVariant.primary,
            backgroundColor: AppColors.secondary600,
          ),
        ],
      ),
    );
  }
}
