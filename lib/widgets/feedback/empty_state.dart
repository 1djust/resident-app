import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Reusable empty state widget with icon, title, description, and optional action.
class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? iconColor;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    this.description = '',
    this.actionLabel,
    this.onAction,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = iconColor ?? context.colorScheme.outline;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon with decorative background
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 48, color: color.withValues(alpha: 0.6)),
            ),

            const SizedBox(height: AppSpacing.lg),

            Text(
              title,
              style: AppTypography.titleMedium.copyWith(
                color: context.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),

            if (description.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                description,
                style: AppTypography.bodySmall.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],

            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add, size: 18),
                label: Text(actionLabel!),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Pre-built empty states for common screens
  static Widget residents({VoidCallback? onAdd}) => EmptyStateWidget(
    icon: Icons.people_outline,
    title: 'No Residents Found',
    description:
        'Add your first resident to get started with community management.',
    actionLabel: onAdd != null ? 'Add Resident' : null,
    onAction: onAdd,
    iconColor: AppColors.adminPrimary,
  );

  static Widget announcements({VoidCallback? onAdd}) => EmptyStateWidget(
    icon: Icons.campaign_outlined,
    title: 'No Announcements Yet',
    description: 'Create your first announcement to keep residents informed.',
    actionLabel: onAdd != null ? 'New Announcement' : null,
    onAction: onAdd,
    iconColor: AppColors.info,
  );

  static Widget surveys({VoidCallback? onAdd}) => EmptyStateWidget(
    icon: Icons.poll_outlined,
    title: 'No Surveys Yet',
    description: 'Create a survey to gather feedback from your community.',
    actionLabel: onAdd != null ? 'Create Survey' : null,
    onAction: onAdd,
    iconColor: AppColors.adminPrimary,
  );

  static Widget invoices({VoidCallback? onAdd}) => EmptyStateWidget(
    icon: Icons.receipt_long_outlined,
    title: 'No Invoices Found',
    description: 'Generate invoices to track billing and payments.',
    actionLabel: onAdd != null ? 'Generate Invoice' : null,
    onAction: onAdd,
    iconColor: AppColors.warning,
  );

  static Widget incidents() => const EmptyStateWidget(
    icon: Icons.shield_outlined,
    title: 'No Incidents Reported',
    description: 'All clear! No incidents have been reported.',
    iconColor: AppColors.success,
  );

  static Widget maintenance({VoidCallback? onAdd}) => EmptyStateWidget(
    icon: Icons.build_outlined,
    title: 'No Maintenance Tasks',
    description: 'Schedule maintenance to keep your facilities in top shape.',
    actionLabel: onAdd != null ? 'Schedule Task' : null,
    onAction: onAdd,
    iconColor: AppColors.warning,
  );

  static Widget assets({VoidCallback? onAdd}) => EmptyStateWidget(
    icon: Icons.inventory_2_outlined,
    title: 'No Assets Tracked',
    description: 'Add assets to start tracking inventory and warranties.',
    actionLabel: onAdd != null ? 'Add Asset' : null,
    onAction: onAdd,
    iconColor: AppColors.info,
  );

  static Widget searchResults() => const EmptyStateWidget(
    icon: Icons.search_off,
    title: 'No Results Found',
    description: 'Try adjusting your search or filters.',
    iconColor: AppColors.textTertiary,
  );

  static Widget error({VoidCallback? onRetry}) => EmptyStateWidget(
    icon: Icons.error_outline,
    title: 'Something Went Wrong',
    description: 'An error occurred while loading data. Please try again.',
    actionLabel: onRetry != null ? 'Retry' : null,
    onAction: onRetry,
    iconColor: AppColors.error,
  );
}