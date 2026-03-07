import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/cards/app_card.dart';

class GuardIncidentsScreen extends StatelessWidget {
  const GuardIncidentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Incidents'),
        actions: [
          IconButton(icon: const Icon(Icons.filter_list), onPressed: () {}),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('New Incident Form - Coming Soon'),
              duration: Duration(seconds: 2),
            ),
          );
        },
        label: const Text('Report Incident'),
        icon: const Icon(Icons.add_alert),
        backgroundColor: AppColors.error,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _buildIncidentCard(
            type: 'Maintainance',
            description: 'Broken elevator in Block B',
            time: '10 mins ago',
            priority: 'High',
            priorityColor: AppColors.warning,
            status: 'Assigned',
          ),
          _buildIncidentCard(
            type: 'Security',
            description: 'Suspicious vehicle at main gate',
            time: '1 hour ago',
            priority: 'Medium',
            priorityColor: Colors.orange,
            status: 'Resolved',
          ),
          _buildIncidentCard(
            type: 'Medical',
            description: 'Resident slip and fall near pool',
            time: '2 hours ago',
            priority: 'Critical',
            priorityColor: AppColors.error,
            status: 'Closed',
          ),
        ],
      ),
    );
  }

  Widget _buildIncidentCard({
    required String type,
    required String description,
    required String time,
    required String priority,
    required Color priorityColor,
    required String status,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: priorityColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      priority,
                      style: AppTypography.labelSmall.copyWith(
                        color: priorityColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    time,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getIconForType(type),
                      color: AppColors.primary700,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(type, style: AppTypography.titleSmall),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Status: $status', style: AppTypography.labelSmall),
                  TextButton(
                    onPressed: () {},
                    child: const Text('View Details'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'Medical':
        return Icons.medical_services;
      case 'Maintainance':
        return Icons.build;
      case 'Security':
        return Icons.security;
      default:
        return Icons.report;
    }
  }
}
