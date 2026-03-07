import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/loading/skeleton_loader.dart';

class AmenitiesConfigScreen extends StatefulWidget {
  const AmenitiesConfigScreen({super.key});

  @override
  State<AmenitiesConfigScreen> createState() => _AmenitiesConfigScreenState();
}

class _AmenitiesConfigScreenState extends State<AmenitiesConfigScreen> {
  List<Map<String, dynamic>> _amenities = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAmenities();
  }

  Future<void> _loadAmenities() async {
    setState(() => _isLoading = true);

    try {
      // TODO: Replace with actual Supabase query
      await Future.delayed(const Duration(seconds: 1));

      setState(() {
        _amenities = [
          {
            'id': '1',
            'name': 'Swimming Pool',
            'icon': Icons.pool,
            'operating_hours': '6:00 AM - 10:00 PM',
            'booking_advance_days': 3,
            'max_duration_hours': 2,
            'pricing': 'Free for residents',
            'status': 'available',
          },
          {
            'id': '2',
            'name': 'Gym & Fitness Center',
            'icon': Icons.fitness_center,
            'operating_hours': '5:00 AM - 11:00 PM',
            'booking_advance_days': 1,
            'max_duration_hours': 3,
            'pricing': 'Free for residents',
            'status': 'available',
          },
          {
            'id': '3',
            'name': 'Event Hall',
            'icon': Icons.event,
            'operating_hours': '8:00 AM - 11:00 PM',
            'booking_advance_days': 14,
            'max_duration_hours': 8,
            'pricing': '₦50,000 per day',
            'status': 'available',
          },
          {
            'id': '4',
            'name': 'Tennis Court',
            'icon': Icons.sports_tennis,
            'operating_hours': '6:00 AM - 8:00 PM',
            'booking_advance_days': 2,
            'max_duration_hours': 1,
            'pricing': 'Free for residents',
            'status': 'maintenance',
          },
        ];
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading amenities: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showEditModal(Map<String, dynamic> amenity) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildEditModal(amenity),
    ).then((result) {
      if (result == true) {
        _loadAmenities();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final availableCount = _amenities
        .where((a) => a['status'] == 'available')
        .length;
    final maintenanceCount = _amenities
        .where((a) => a['status'] == 'maintenance')
        .length;

    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Amenities Configuration'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Amenity',
            onPressed: () {
              // TODO: Show add amenity modal
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Stats Bar
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  'Total',
                  _amenities.length.toString(),
                  AppColors.adminPrimary,
                ),
                _buildStatItem(
                  'Available',
                  availableCount.toString(),
                  AppColors.success,
                ),
                _buildStatItem(
                  'Maintenance',
                  maintenanceCount.toString(),
                  AppColors.warning,
                ),
              ],
            ),
          ),

          // Amenities Grid
          Expanded(
            child: _isLoading
                ? const SkeletonGrid(itemCount: 4)
                : RefreshIndicator(
                    onRefresh: _loadAmenities,
                    child: GridView.builder(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: AppSpacing.md,
                            mainAxisSpacing: AppSpacing.md,
                            childAspectRatio: 0.85,
                          ),
                      itemCount: _amenities.length,
                      itemBuilder: (context, index) {
                        final amenity = _amenities[index];
                        return _buildAmenityCard(amenity);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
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
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildAmenityCard(Map<String, dynamic> amenity) {
    final status = amenity['status'] as String;
    final isAvailable = status == 'available';

    return Card(
      child: InkWell(
        onTap: () => _showEditModal(amenity),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon and Status
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: BoxDecoration(
                      color: AppColors.adminPrimary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(
                      amenity['icon'] as IconData,
                      color: AppColors.adminPrimary,
                      size: 28,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isAvailable
                          ? AppColors.success.withValues(alpha: 0.1)
                          : AppColors.warning.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      status.toUpperCase(),
                      style: AppTypography.labelSmall.copyWith(
                        color: isAvailable
                            ? AppColors.success
                            : AppColors.warning,
                        fontWeight: FontWeight.w600,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppSpacing.sm),

              // Name
              Text(
                amenity['name'],
                style: AppTypography.titleSmall.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: AppSpacing.xs),

              // Operating Hours
              Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 12,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.xxxs),
                  Expanded(
                    child: Text(
                      amenity['operating_hours'],
                      style: AppTypography.labelSmall.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppSpacing.xxs),

              // Pricing
              Row(
                children: [
                  Icon(
                    Icons.attach_money,
                    size: 12,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.xxxs),
                  Expanded(
                    child: Text(
                      amenity['pricing'],
                      style: AppTypography.labelSmall.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

              const Spacer(),

              // Edit Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _showEditModal(amenity),
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Configure'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEditModal(Map<String, dynamic> amenity) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(
                  amenity['icon'] as IconData,
                  color: AppColors.adminPrimary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(amenity['name'], style: AppTypography.titleLarge),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.md),

            // Operating Hours
            ListTile(
              leading: const Icon(Icons.access_time),
              title: const Text('Operating Hours'),
              subtitle: Text(amenity['operating_hours']),
              trailing: const Icon(Icons.edit),
              contentPadding: EdgeInsets.zero,
              onTap: () {
                // TODO: Show time picker
              },
            ),

            const Divider(),

            // Booking Rules
            ListTile(
              leading: const Icon(Icons.rule),
              title: const Text('Booking Advance Notice'),
              subtitle: Text('${amenity['booking_advance_days']} days'),
              trailing: const Icon(Icons.edit),
              contentPadding: EdgeInsets.zero,
              onTap: () {
                // TODO: Show number picker
              },
            ),

            const Divider(),

            ListTile(
              leading: const Icon(Icons.timer),
              title: const Text('Max Booking Duration'),
              subtitle: Text('${amenity['max_duration_hours']} hours'),
              trailing: const Icon(Icons.edit),
              contentPadding: EdgeInsets.zero,
              onTap: () {
                // TODO: Show number picker
              },
            ),

            const Divider(),

            // Pricing
            ListTile(
              leading: const Icon(Icons.attach_money),
              title: const Text('Pricing'),
              subtitle: Text(amenity['pricing']),
              trailing: const Icon(Icons.edit),
              contentPadding: EdgeInsets.zero,
              onTap: () {
                // TODO: Show pricing input
              },
            ),

            const Divider(),

            // Status Toggle
            SwitchListTile(
              secondary: const Icon(Icons.toggle_on),
              title: const Text('Available for Booking'),
              value: amenity['status'] == 'available',
              onChanged: (value) {
                // TODO: Update status
              },
              contentPadding: EdgeInsets.zero,
            ),

            const SizedBox(height: AppSpacing.md),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // TODO: Save changes
                  Navigator.pop(context, true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Save Changes'),
              ),
            ),

            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }
}
