import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class KPICard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color? iconColor;
  final String? trendText;
  final bool? trendPositive;
  final Widget? miniChart;
  final VoidCallback? onTap;

  const KPICard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    this.iconColor,
    this.trendText,
    this.trendPositive,
    this.miniChart,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: AppColors.outline.withValues(alpha: 0.1)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with icon
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: AppTypography.labelMedium.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xxs),
                    decoration: BoxDecoration(
                      color: (iconColor ?? AppColors.adminPrimary).withValues(alpha: 
                        0.1,
                      ),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      color: iconColor ?? AppColors.adminPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),

              // Main value
              Text(
                value,
                style: AppTypography.displaySmall.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 32,
                ),
              ),

              // Subtitle or trend
              if (subtitle != null || trendText != null) ...[
                const SizedBox(height: AppSpacing.xxxs),
                Row(
                  children: [
                    if (trendText != null && trendPositive != null) ...[
                      Icon(
                        trendPositive!
                            ? Icons.trending_up
                            : Icons.trending_down,
                        size: 16,
                        color: trendPositive!
                            ? AppColors.success
                            : AppColors.error,
                      ),
                      const SizedBox(width: AppSpacing.xxxs),
                      Text(
                        trendText!,
                        style: AppTypography.labelSmall.copyWith(
                          color: trendPositive!
                              ? AppColors.success
                              : AppColors.error,
                        ),
                      ),
                    ] else if (subtitle != null) ...[
                      Text(
                        subtitle!,
                        style: AppTypography.labelSmall.copyWith(
                          color: context.colorScheme.outline,
                        ),
                      ),
                    ],
                  ],
                ),
              ],

              // Mini chart if provided
              if (miniChart != null) ...[
                const SizedBox(height: AppSpacing.xs),
                SizedBox(height: 40, child: miniChart),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
