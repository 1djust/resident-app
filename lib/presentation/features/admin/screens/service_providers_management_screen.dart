import 'package:flutter/material.dart';
import 'package:just_in/core/theme/theme_extension.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/cards/app_card.dart';
import '../widgets/add_service_provider_modal.dart';

class ServiceProvidersManagementScreen extends StatefulWidget {
  const ServiceProvidersManagementScreen({super.key});

  @override
  State<ServiceProvidersManagementScreen> createState() =>
      _ServiceProvidersManagementScreenState();
}

class _ServiceProvidersManagementScreenState
    extends State<ServiceProvidersManagementScreen> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _providers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProviders();
  }

  Future<void> _loadProviders() async {
    setState(() => _isLoading = true);
    try {
      final data = await _supabase
          .from('service_providers')
          .select()
          .order('category', ascending: true);
      
      setState(() {
        _providers = List<Map<String, dynamic>>.from(data);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading providers: $e')),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleProviderStatus(String id, bool currentStatus) async {
    try {
      await _supabase
          .from('service_providers')
          .update({'is_active': !currentStatus})
          .eq('id', id);
      
      _loadProviders();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              !currentStatus ? 'Provider activated' : 'Provider deactivated',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating provider: $e')),
        );
      }
    }
  }

  Future<void> _deleteProvider(String id) async {
    // Show confirmation dialog first
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Trader'),
        content: const Text('Are you sure you want to delete this maintenance trader? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _supabase
          .from('service_providers')
          .delete()
          .eq('id', id);
      
      _loadProviders();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trader deleted successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting trader: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Maintenance Traders'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _providers.isEmpty
              ? _buildEmptyState(context)
              : _buildProvidersList(),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        onPressed: () async {
          final result = await showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (context) => Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: const AddServiceProviderModal(),
            ),
          );

          if (result == true) {
            _loadProviders();
          }
        },
        icon: const Icon(Icons.person_add),
        label: const Text('Onboard Trader'),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.engineering_outlined,
            size: 64,
            color: context.colorScheme.outline,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'No Maintenance Traders Onboarded',
            style: AppTypography.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Tap the button below to onboard your first trader.',
            style: AppTypography.bodyMedium.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProvidersList() {
    return RefreshIndicator(
      onRefresh: _loadProviders,
      child: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: _providers.length,
        separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          final provider = _providers[index];
          final isActive = provider['is_active'] as bool? ?? true;
          
          return AppCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              contentPadding: const EdgeInsets.all(AppSpacing.md),
              leading: CircleAvatar(
                backgroundColor: isActive 
                    ? AppColors.adminPrimary.withValues(alpha: 0.1)
                    : Colors.grey.withValues(alpha: 0.1),
                child: Icon(
                  Icons.handyman,
                  color: isActive ? AppColors.adminPrimary : Colors.grey,
                ),
              ),
              title: Text(
                provider['company_name'] ?? 'Unknown',
                style: AppTypography.titleSmall.copyWith(
                  decoration: isActive ? null : TextDecoration.lineThrough,
                  color: isActive ? null : Colors.grey,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    provider['category'] ?? 'Category',
                    style: AppTypography.bodySmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    provider['phone'] ?? '',
                    style: AppTypography.labelSmall.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: isActive,
                    onChanged: (value) => _toggleProviderStatus(provider['id'], isActive),
                    activeThumbColor: AppColors.success,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    color: AppColors.error,
                    onPressed: () => _deleteProvider(provider['id']),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
