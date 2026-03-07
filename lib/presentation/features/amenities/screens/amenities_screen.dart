import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/buttons/app_button.dart';
import '../../../../widgets/cards/app_card.dart';

class AmenitiesScreen extends StatefulWidget {
  const AmenitiesScreen({super.key});

  @override
  State<AmenitiesScreen> createState() => _AmenitiesScreenState();
}

class _AmenitiesScreenState extends State<AmenitiesScreen> {
  final List<String> _categories = [
    'All',
    'Sports',
    'Leisure',
    'Events',
    'Wellness',
  ];
  int _selectedCategoryIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Amenities'), centerTitle: true),
      body: Column(
        children: [
          _buildCategoryList(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _buildAmenityCard(
                  name: 'Tennis Court',
                  status: 'Available Now',
                  rating: 4.8,
                  imageColor: Colors.orange,
                ),
                _buildAmenityCard(
                  name: 'Swimming Pool',
                  status: 'Busy',
                  rating: 4.5,
                  imageColor: Colors.blue,
                ),
                _buildAmenityCard(
                  name: 'Party Hall',
                  status: 'Booked',
                  rating: 4.9,
                  imageColor: Colors.purple,
                  isBooked: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryList() {
    return SizedBox(
      height: 60,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final isSelected = _selectedCategoryIndex == index;
          return Center(
            child: GestureDetector(
              onTap: () => setState(() => _selectedCategoryIndex = index),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary600 : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary600
                        : AppColors.outline,
                  ),
                ),
                child: Text(
                  _categories[index],
                  style: AppTypography.labelMedium.copyWith(
                    color: isSelected ? Colors.white : context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAmenityCard({
    required String name,
    required String status,
    required double rating,
    required Color imageColor,
    bool isBooked = false,
  }) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: imageColor.withValues(alpha: 0.2),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
            ),
            child: Center(
              child: Icon(Icons.image, size: 48, color: imageColor),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(name, style: AppTypography.titleMedium),
                    Row(
                      children: [
                        Icon(
                          Icons.star,
                          size: 16,
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          rating.toString(),
                          style: AppTypography.labelMedium,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  status,
                  style: AppTypography.bodySmall.copyWith(
                    color: isBooked ? AppColors.error : AppColors.success,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  text: isBooked ? 'Join Waitlist' : 'Book Now',
                  onPressed: () {},
                  variant: isBooked
                      ? AppButtonVariant.outline
                      : AppButtonVariant.primary,
                  size: AppButtonSize.sm,
                  isFullWidth: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
