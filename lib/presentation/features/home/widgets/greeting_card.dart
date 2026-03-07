import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_shadows.dart';

class GreetingCard extends StatelessWidget {
  final String userName;
  final String date;
  final String weather;
  final String temperature;

  const GreetingCard({
    super.key,
    required this.userName,
    required this.date,
    required this.weather,
    required this.temperature,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppShadows.level2,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good morning,',
                style: AppTypography.bodyLarge.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                userName,
                style: AppTypography.headlineSmall.copyWith(
                  color: AppColors.primary600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                date,
                style: AppTypography.bodySmall.copyWith(
                  color: context.colorScheme.outline,
                ),
              ),
            ],
          ),
          Column(
            children: [
              const Icon(
                Icons.wb_sunny_rounded,
                color: AppColors.warning,
                size: 32,
              ),
              const SizedBox(height: 4),
              Text(temperature, style: AppTypography.titleMedium),
              Text(
                weather,
                style: AppTypography.labelSmall.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
