import 'package:flutter/material.dart';
import '../theme/app_spacing.dart';

/// Centralized responsive breakpoint helper.
/// Phone: < 600px | Tablet: 600-1024px | Desktop: > 1024px
class ResponsiveHelper {
  static bool isTablet(BuildContext context) =>
      MediaQuery.of(context).size.width >= 600;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= 1024;

  /// Grid cross-axis count: 1 for phone, 2 for tablet+
  static int gridCrossAxisCount(
    BuildContext context, {
    int phoneCols = 1,
    int tabletCols = 2,
  }) => isTablet(context) ? tabletCols : phoneCols;

  /// Card aspect ratio adjusted for device width
  static double cardAspectRatio(
    BuildContext context, {
    double phone = 1.5,
    double tablet = 1.8,
  }) => isTablet(context) ? tablet : phone;

  /// Horizontal padding: wider margin on tablets
  static EdgeInsets screenPadding(BuildContext context) => EdgeInsets.symmetric(
    horizontal: isTablet(context) ? AppSpacing.xl : AppSpacing.sm,
    vertical: AppSpacing.sm,
  );

  /// Module grid padding for dashboard grids
  static EdgeInsets gridPadding(BuildContext context) =>
      EdgeInsets.all(isTablet(context) ? AppSpacing.lg : AppSpacing.md);

  /// Dashboard grid cross-axis count for module cards
  static int dashboardGridCols(BuildContext context) =>
      isTablet(context) ? 3 : 2;
}
