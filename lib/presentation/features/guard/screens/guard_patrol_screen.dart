import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/buttons/app_button.dart';

class GuardPatrolScreen extends StatelessWidget {
  const GuardPatrolScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Map Placeholder
          Container(
            color: Colors.grey[200],
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.map, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Interactive Map\n(Google Maps Placeholder)',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyLarge.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Checkpoints Bottom Sheet
          DraggableScrollableSheet(
            initialChildSize: 0.35,
            minChildSize: 0.15,
            maxChildSize: 0.8,
            builder: (context, scrollController) {
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(24),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Patrol Checkpoints',
                      style: AppTypography.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Current Checkpoint Card
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.secondary50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.secondary200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.secondary600,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Current',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Parking Level B2',
                                style: AppTypography.titleMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Scan NFC tag or QR code to verify',
                            style: AppTypography.bodySmall.copyWith(
                              color: context.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          AppButton(
                            text: 'Mark Complete',
                            onPressed: () {},
                            isFullWidth: true,
                            backgroundColor: AppColors.secondary600,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: AppSpacing.lg),

                    // List
                    _buildCheckpointItem('Pool Area', '09:45 AM', true),
                    _buildCheckpointItem('Gym Entrance', '10:15 AM', true),
                    _buildCheckpointItem('Lobby Entrance', '10:30 AM', true),
                    _buildCheckpointItem(
                      'Parking Level B2',
                      'Pending',
                      false,
                      isCurrent: true,
                    ),
                    _buildCheckpointItem('Roof Access', 'Pending', false),
                    _buildCheckpointItem('Perimeter North', 'Pending', false),
                    _buildCheckpointItem('Perimeter South', 'Pending', false),
                  ],
                ),
              );
            },
          ),

          // Floating Incident Button
          Positioned(
            right: 16,
            bottom: 250, // Above the sheet usually
            child: FloatingActionButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Report Incident Dialog - Coming Soon'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              backgroundColor: AppColors.error,
              child: const Icon(Icons.report_problem, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckpointItem(
    String title,
    String time,
    bool isCompleted, {
    bool isCurrent = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: isCompleted
                  ? AppColors.success
                  : (isCurrent ? AppColors.secondary600 : Colors.grey[300]),
              shape: BoxShape.circle,
            ),
            child: isCompleted
                ? const Icon(Icons.check, size: 16, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: isCompleted || isCurrent
                  ? AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.bold,
                    )
                  : AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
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
    );
  }
}
