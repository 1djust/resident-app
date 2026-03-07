import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

import '../../presentation/features/admin/screens/residents_management_screen.dart';
import '../../presentation/features/admin/screens/guards_management_screen.dart';
import '../../presentation/features/admin/screens/billing_dashboard_screen.dart';
import '../../presentation/features/admin/screens/invoices_screen.dart';
import '../../presentation/features/admin/screens/expenses_screen.dart';
import '../../presentation/features/admin/screens/security_dashboard_screen.dart';
import '../../presentation/features/admin/screens/guard_roster_screen.dart';
import '../../presentation/features/admin/screens/incidents_screen.dart';
import '../../presentation/features/admin/screens/facilities_dashboard_screen.dart';
import '../../presentation/features/admin/screens/amenities_config_screen.dart';
import '../../presentation/features/admin/screens/maintenance_scheduler_screen.dart';
import '../../presentation/features/admin/screens/asset_inventory_screen.dart';
import '../../presentation/features/admin/screens/communications_dashboard_screen.dart';
import '../../presentation/features/admin/screens/announcements_screen.dart';
import '../../presentation/features/admin/screens/surveys_screen.dart';

class _SearchItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Widget Function() builder;

  const _SearchItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.builder,
  });
}

class GlobalSearchOverlay extends SearchDelegate<String> {
  final List<_SearchItem> _items = [
    _SearchItem(
      icon: Icons.people,
      title: 'Residents',
      subtitle: 'Manage residents & profiles',
      color: AppColors.success,
      builder: () => const ResidentsManagementScreen(),
    ),
    _SearchItem(
      icon: Icons.shield,
      title: 'Guards',
      subtitle: 'Manage security personnel',
      color: AppColors.adminPrimary,
      builder: () => const GuardsManagementScreen(),
    ),
    _SearchItem(
      icon: Icons.account_balance_wallet,
      title: 'Billing Dashboard',
      subtitle: 'Financial overview & KPIs',
      color: AppColors.success,
      builder: () => const BillingDashboardScreen(),
    ),
    _SearchItem(
      icon: Icons.receipt_long,
      title: 'Invoices',
      subtitle: 'View & manage invoices',
      color: AppColors.warning,
      builder: () => const InvoicesScreen(),
    ),
    _SearchItem(
      icon: Icons.money_off,
      title: 'Expenses',
      subtitle: 'Track estate expenses',
      color: AppColors.error,
      builder: () => const ExpensesScreen(),
    ),
    _SearchItem(
      icon: Icons.security,
      title: 'Security Dashboard',
      subtitle: 'Guard tracking & checkpoints',
      color: AppColors.adminPrimary,
      builder: () => const SecurityDashboardScreen(),
    ),
    _SearchItem(
      icon: Icons.calendar_month,
      title: 'Guard Roster',
      subtitle: 'Shift scheduling & roster',
      color: AppColors.info,
      builder: () => const GuardRosterScreen(),
    ),
    _SearchItem(
      icon: Icons.report_problem,
      title: 'Incidents',
      subtitle: 'Security incident reports',
      color: AppColors.error,
      builder: () => const IncidentsScreen(),
    ),
    _SearchItem(
      icon: Icons.build_circle,
      title: 'Facilities',
      subtitle: 'Amenities, maintenance & assets',
      color: AppColors.warning,
      builder: () => const FacilitiesDashboardScreen(),
    ),
    _SearchItem(
      icon: Icons.location_city,
      title: 'Amenities',
      subtitle: 'Configure amenity settings',
      color: AppColors.adminPrimary,
      builder: () => const AmenitiesConfigScreen(),
    ),
    _SearchItem(
      icon: Icons.build,
      title: 'Maintenance',
      subtitle: 'Schedule & track maintenance',
      color: AppColors.warning,
      builder: () => const MaintenanceSchedulerScreen(),
    ),
    _SearchItem(
      icon: Icons.inventory_2,
      title: 'Asset Inventory',
      subtitle: 'Equipment & warranty tracking',
      color: AppColors.success,
      builder: () => const AssetInventoryScreen(),
    ),
    _SearchItem(
      icon: Icons.campaign,
      title: 'Communications',
      subtitle: 'Announcements & surveys',
      color: AppColors.info,
      builder: () => const CommunicationsDashboardScreen(),
    ),
    _SearchItem(
      icon: Icons.newspaper,
      title: 'Announcements',
      subtitle: 'Create & send announcements',
      color: AppColors.info,
      builder: () => const AnnouncementsScreen(),
    ),
    _SearchItem(
      icon: Icons.poll,
      title: 'Surveys',
      subtitle: 'Collect resident feedback',
      color: AppColors.adminPrimary,
      builder: () => const SurveysScreen(),
    ),
  ];

  GlobalSearchOverlay()
    : super(
        searchFieldLabel: 'Search screens & actions...',
        searchFieldStyle: AppTypography.bodyLarge.copyWith(
          color: AppColors.textPrimary,
        ),
      );

  @override
  ThemeData appBarTheme(BuildContext context) {
    final theme = Theme.of(context);
    return theme.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: AppTypography.bodyLarge.copyWith(color: Colors.white70),
        border: InputBorder.none,
      ),
      textTheme: theme.textTheme.copyWith(
        titleLarge: AppTypography.bodyLarge.copyWith(color: Colors.white),
      ),
    );
  }

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(icon: const Icon(Icons.clear), onPressed: () => query = ''),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const AnimatedIcon(
        icon: AnimatedIcons.menu_arrow,
        progress: AlwaysStoppedAnimation(1.0),
      ),
      onPressed: () => close(context, ''),
    );
  }

  @override
  Widget buildResults(BuildContext context) => _buildSearchResults(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildSearchResults(context);

  Widget _buildSearchResults(BuildContext context) {
    final filtered = query.isEmpty
        ? _items
        : _items.where((item) {
            final q = query.toLowerCase();
            return item.title.toLowerCase().contains(q) ||
                item.subtitle.toLowerCase().contains(q);
          }).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: context.colorScheme.outline),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'No results for "$query"',
              style: AppTypography.titleMedium.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Try searching for residents, billing, security...',
              style: AppTypography.bodySmall.copyWith(
                color: context.colorScheme.outline,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.sm,
        horizontal: AppSpacing.xs,
      ),
      itemCount: filtered.length + (query.isEmpty ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 2),
      itemBuilder: (context, index) {
        if (query.isEmpty && index == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.xs,
              AppSpacing.sm,
              AppSpacing.xxs,
            ),
            child: Text(
              'ALL MODULES',
              style: AppTypography.labelSmall.copyWith(
                color: context.colorScheme.outline,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.2,
              ),
            ),
          );
        }

        final item = filtered[query.isEmpty ? index - 1 : index];
        return _SearchResultTile(
          item: item,
          onTap: () {
            close(context, item.title);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => item.builder()),
            );
          },
        );
      },
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  final _SearchItem item;
  final VoidCallback onTap;

  const _SearchResultTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: item.color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Icon(item.icon, color: item.color, size: 22),
      ),
      title: Text(
        item.title,
        style: AppTypography.titleSmall.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        item.subtitle,
        style: AppTypography.bodySmall.copyWith(color: context.colorScheme.onSurfaceVariant),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: 14,
        color: context.colorScheme.outline,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      onTap: onTap,
    );
  }
}