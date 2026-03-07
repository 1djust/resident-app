import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'maintenance_scheduler_screen.dart';
import 'service_providers_management_screen.dart';

class FacilitiesDashboardScreen extends StatelessWidget {
  const FacilitiesDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Facilities Management'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: ResponsiveHelper.gridPadding(context),
        child: GridView.count(
          crossAxisCount: ResponsiveHelper.dashboardGridCols(context),
          crossAxisSpacing: AppSpacing.md,
          mainAxisSpacing: AppSpacing.md,
          childAspectRatio: 0.55, // Adjusted to fix remaining bottom overflow
          children: [
            _buildModuleCard(
              context,
              icon: Icons.engineering,
              title: 'Maintenance Traders',
              subtitle: 'Manage onboarded trades',
              color: Colors.deepPurple,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ServiceProvidersManagementScreen(),
                  ),
                );
              },
            ),
            /* _buildModuleCard(
              context,
              icon: Icons.location_city,
              title: 'Amenities',
              subtitle: 'Configure amenities',
              color: AppColors.adminPrimary,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AmenitiesConfigScreen(),
                  ),
                );
              },
            ), */
            _buildModuleCard(
              context,
              icon: Icons.build_circle,
              title: 'Maintenance',
              subtitle: 'Schedule & track',
              color: AppColors.warning,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MaintenanceSchedulerScreen(),
                  ),
                );
              },
            ),
            /* _buildModuleCard(
              context,
              icon: Icons.inventory,
              title: 'Asset Inventory',
              subtitle: 'Track equipment',
              color: AppColors.success,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AssetInventoryScreen(),
                  ),
                );
              },
            ), */
          ],
        ),
      ),
    );
  }

  Widget _buildModuleCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Icon(icon, size: 48, color: color),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                title,
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                subtitle,
                style: AppTypography.bodySmall.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
