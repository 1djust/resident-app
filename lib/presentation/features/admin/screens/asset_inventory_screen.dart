import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/loading/skeleton_loader.dart';
import '../../../../widgets/feedback/empty_state.dart';

class AssetInventoryScreen extends StatefulWidget {
  const AssetInventoryScreen({super.key});

  @override
  State<AssetInventoryScreen> createState() => _AssetInventoryScreenState();
}

class _AssetInventoryScreenState extends State<AssetInventoryScreen> {
  String _selectedCondition = 'all';
  List<Map<String, dynamic>> _assets = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAssets();
  }

  Future<void> _loadAssets() async {
    setState(() => _isLoading = true);

    try {
      // TODO: Replace with actual Supabase query
      await Future.delayed(const Duration(seconds: 1));

      setState(() {
        _assets = [
          {
            'id': '1',
            'name': 'Pool Pump #1',
            'location': 'Pool Equipment Room',
            'purchase_date': '2022-03-15',
            'warranty_expiry': '2025-03-15',
            'condition': 'excellent',
            'last_service': '2024-01-20',
          },
          {
            'id': '2',
            'name': 'Elevator - Building A',
            'location': 'Building A Shaft',
            'purchase_date': '2020-06-10',
            'warranty_expiry': '2024-03-10',
            'condition': 'good',
            'last_service': '2024-02-01',
          },
          {
            'id': '3',
            'name': 'Generator - Main',
            'location': 'Generator House',
            'purchase_date': '2019-11-20',
            'warranty_expiry': '2023-11-20',
            'condition': 'fair',
            'last_service': '2024-01-15',
          },
          {
            'id': '4',
            'name': 'CCTV System',
            'location': 'Main Gate',
            'purchase_date': '2023-08-05',
            'warranty_expiry': '2024-08-05',
            'condition': 'excellent',
            'last_service': '2024-02-05',
          },
          {
            'id': '5',
            'name': 'Water Heater - Gym',
            'location': 'Gym Shower Room',
            'purchase_date': '2021-04-12',
            'warranty_expiry': '2024-02-28',
            'condition': 'poor',
            'last_service': '2023-11-10',
          },
        ];
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading assets: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredAssets {
    if (_selectedCondition == 'all') return _assets;
    return _assets.where((a) => a['condition'] == _selectedCondition).toList();
  }

  @override
  Widget build(BuildContext context) {
    final expiringCount = _getExpiringWarrantiesCount();

    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Asset Inventory'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Asset',
            onPressed: () {
              // TODO: Show add asset modal
            },
          ),
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Export Report',
            onPressed: () {
              // TODO: Export asset report
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Condition Filter
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildConditionChip('All', 'all'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildConditionChip('Excellent', 'excellent'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildConditionChip('Good', 'good'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildConditionChip('Fair', 'fair'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildConditionChip('Poor', 'poor'),
                ],
              ),
            ),
          ),

          // Stats Bar
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  'Total Assets',
                  _assets.length.toString(),
                  AppColors.adminPrimary,
                ),
                _buildStatItem(
                  'Warranty Expiring',
                  expiringCount.toString(),
                  AppColors.error,
                ),
              ],
            ),
          ),

          // Assets List
          Expanded(
            child: _isLoading
                ? const SkeletonListScreen(cardCount: 4, statCount: 0)
                : _filteredAssets.isEmpty
                ? EmptyStateWidget.assets()
                : RefreshIndicator(
                    onRefresh: _loadAssets,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: _filteredAssets.length,
                      itemBuilder: (context, index) {
                        final asset = _filteredAssets[index];
                        return _buildAssetCard(asset);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildConditionChip(String label, String value) {
    final isSelected = _selectedCondition == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedCondition = value),
      backgroundColor: context.theme.scaffoldBackgroundColor,
      selectedColor: _getConditionColor(value),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : context.colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        fontSize: 12,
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

  Widget _buildAssetCard(Map<String, dynamic> asset) {
    final condition = asset['condition'] as String;
    final warrantyExpiry = asset['warranty_expiry'] != null 
        ? DateTime.parse(asset['warranty_expiry']) 
        : DateTime.now().add(const Duration(days: 365));
    final daysUntilExpiry = warrantyExpiry.difference(DateTime.now()).inDays;
    final isExpiringSoon = daysUntilExpiry <= 30 && daysUntilExpiry >= 0;
    final isExpired = daysUntilExpiry < 0;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Name and Condition Badge
            Row(
              children: [
                Expanded(
                  child: Text(
                    asset['name'],
                    style: AppTypography.titleMedium.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxxs,
                  ),
                  decoration: BoxDecoration(
                    color: _getConditionColor(condition).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    condition.toUpperCase(),
                    style: AppTypography.labelSmall.copyWith(
                      color: _getConditionColor(condition),
                      fontWeight: FontWeight.w600,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.xs),

            // Location
            Row(
              children: [
                Icon(
                  Icons.location_on,
                  size: 14,
                  color: context.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xxxs),
                Text(
                  asset['location'],
                  style: AppTypography.labelSmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.xs),

            // Purchase and Warranty
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Purchase Date',
                        style: AppTypography.labelSmall.copyWith(
                          color: context.colorScheme.outline,
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        asset['purchase_date'],
                        style: AppTypography.bodySmall,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Warranty Expiry',
                        style: AppTypography.labelSmall.copyWith(
                          color: context.colorScheme.outline,
                          fontSize: 11,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            asset['warranty_expiry'],
                            style: AppTypography.bodySmall.copyWith(
                              color: isExpired
                                  ? AppColors.error
                                  : isExpiringSoon
                                  ? AppColors.warning
                                  : null,
                            ),
                          ),
                          if (isExpiringSoon || isExpired) ...[
                            const SizedBox(width: AppSpacing.xxxs),
                            Icon(
                              Icons.warning,
                              size: 14,
                              color: isExpired
                                  ? AppColors.error
                                  : AppColors.warning,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.xs),

            // Last Service
            Row(
              children: [
                Icon(Icons.build, size: 14, color: context.colorScheme.onSurfaceVariant),
                const SizedBox(width: AppSpacing.xxxs),
                Text(
                  'Last serviced: ${asset['last_service']}',
                  style: AppTypography.labelSmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),

            if (isExpiringSoon || isExpired) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(
                  color: (isExpired ? AppColors.error : AppColors.warning)
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning,
                      size: 16,
                      color: isExpired ? AppColors.error : AppColors.warning,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        isExpired
                            ? 'Warranty expired ${(-daysUntilExpiry)} days ago'
                            : 'Warranty expiring in $daysUntilExpiry days',
                        style: AppTypography.labelSmall.copyWith(
                          color: isExpired
                              ? AppColors.error
                              : AppColors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getConditionColor(String condition) {
    switch (condition) {
      case 'excellent':
        return AppColors.success;
      case 'good':
        return AppColors.adminPrimary;
      case 'fair':
        return AppColors.warning;
      case 'poor':
        return AppColors.error;
      default:
        return context.colorScheme.onSurfaceVariant;
    }
  }

  int _getExpiringWarrantiesCount() {
    return _assets.where((asset) {
      final warrantyExpiry = asset['warranty_expiry'] != null 
          ? DateTime.parse(asset['warranty_expiry']) 
          : DateTime.now().add(const Duration(days: 365));
      final daysUntilExpiry = warrantyExpiry.difference(DateTime.now()).inDays;
      return daysUntilExpiry <= 30;
    }).length;
  }
}
