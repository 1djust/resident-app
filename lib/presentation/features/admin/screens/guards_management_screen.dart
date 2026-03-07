import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../widgets/loading/skeleton_loader.dart';
import '../../../../widgets/feedback/empty_state.dart';
import '../widgets/guard_invite_modal.dart';

class GuardsManagementScreen extends StatefulWidget {
  const GuardsManagementScreen({super.key});

  @override
  State<GuardsManagementScreen> createState() => _GuardsManagementScreenState();
}

class _GuardsManagementScreenState extends State<GuardsManagementScreen> {
  String _selectedFilter = 'all';
  String _searchQuery = '';
  List<Map<String, dynamic>> _guards = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadGuards();
  }

  Future<void> _loadGuards() async {
    setState(() => _isLoading = true);

    try {
      final supabase = SupabaseService().client;
      var query = supabase.from('profiles').select().inFilter('role', [
        'security_guard',
        'security_supervisor',
      ]);

      // Apply active/inactive filter
      if (_selectedFilter == 'active') {
        query = query.eq('is_active', true);
      } else if (_selectedFilter == 'inactive') {
        query = query.eq('is_active', false);
      } else if (_selectedFilter == 'pending') {
        query = query.isFilter('invite_accepted_at', null);
      }

      final response = await query.order('created_at', ascending: false);

      setState(() {
        _guards = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading guards: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _toggleGuardStatus(String userId, bool currentStatus) async {
    try {
      final supabase = SupabaseService().client;
      final currentUser = supabase.auth.currentUser;

      await supabase
          .from('profiles')
          .update({
            'is_active': !currentStatus,
            'deactivated_at': !currentStatus
                ? null
                : DateTime.now().toIso8601String(),
            'deactivated_by': !currentStatus ? null : currentUser?.id,
          })
          .eq('id', userId); // Correct column name for standard Supabase schema

      await _loadGuards();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              currentStatus ? 'Guard deactivated' : 'Guard reactivated',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _resendInvite(String email) async {
    try {
      await SupabaseService().client.auth.admin.inviteUserByEmail(email);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invite resent successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showInviteModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const GuardInviteModal(),
    ).then((result) {
      if (result == true) {
        _loadGuards(); // Reload guards list
      }
    });
  }

  List<Map<String, dynamic>> get _filteredGuards {
    if (_searchQuery.isEmpty) return _guards;

    return _guards.where((guard) {
      final name = guard['full_name']?.toString().toLowerCase() ?? '';
      final email = guard['email']?.toString().toLowerCase() ?? '';
      final phone = guard['phone']?.toString().toLowerCase() ?? '';
      final query = _searchQuery.toLowerCase();

      return name.contains(query) ||
          email.contains(query) ||
          phone.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Security Guards'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showInviteModal,
        backgroundColor: AppColors.adminCTA,
        icon: const Icon(Icons.add),
        label: const Text('Invite Guard'),
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by name, email, or phone',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: context.theme.scaffoldBackgroundColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),

          // Filter Chips
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xxs,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All', 'all'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildFilterChip('Active', 'active'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildFilterChip('Inactive', 'inactive'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildFilterChip('Pending Invites', 'pending'),
                ],
              ),
            ),
          ),

          // Guards List
          Expanded(
            child: _isLoading
                ? const SkeletonListScreen(cardCount: 4, statCount: 0)
                : _filteredGuards.isEmpty
                ? const EmptyStateWidget(
                    icon: Icons.shield_outlined,
                    title: 'No Guards Found',
                    description: 'Invite security personnel to get started.',
                    iconColor: AppColors.adminPrimary,
                  )
                : RefreshIndicator(
                    onRefresh: _loadGuards,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      itemCount: _filteredGuards.length,
                      itemBuilder: (context, index) {
                        final guard = _filteredGuards[index];
                        return _buildGuardCard(guard);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => _selectedFilter = value);
        _loadGuards();
      },
      backgroundColor: context.theme.scaffoldBackgroundColor,
      selectedColor: AppColors.adminPrimary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : context.colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }

  Widget _buildGuardCard(Map<String, dynamic> guard) {
    final isActive = guard['is_active'] == true;
    final isPending = guard['invite_accepted_at'] == null;
    final role = guard['role'] == 'security_supervisor'
        ? 'Supervisor'
        : 'Regular Guard';
    final createdAt = guard['created_at'] != null
        ? DateTime.parse(guard['created_at'])
        : null;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: isActive
                      ? AppColors.adminPrimary
                      : context.colorScheme.outline,
                  child: Text(
                    (guard['full_name'] ?? 'G')[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        guard['full_name'] ?? 'Unknown',
                        style: AppTypography.titleMedium,
                      ),
                      Text(
                        guard['email'] ?? 'No email',
                        style: AppTypography.bodySmall.copyWith(
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isPending)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxs,
                      vertical: AppSpacing.xxxs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      'Pending',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.warning,
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxs,
                      vertical: AppSpacing.xxxs,
                    ),
                    decoration: BoxDecoration(
                      color: isActive
                          ? AppColors.success.withValues(alpha: 0.1)
                          : AppColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      isActive ? 'Active' : 'Inactive',
                      style: AppTypography.labelSmall.copyWith(
                        color: isActive ? AppColors.success : AppColors.error,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            Row(
              children: [
                Icon(Icons.phone, size: 16, color: context.colorScheme.onSurfaceVariant),
                const SizedBox(width: AppSpacing.xxxs),
                Text(
                  guard['phone'] ?? 'No phone',
                  style: AppTypography.bodySmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Icon(Icons.badge, size: 16, color: context.colorScheme.onSurfaceVariant),
                const SizedBox(width: AppSpacing.xxxs),
                Text(
                  role,
                  style: AppTypography.bodySmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            if (createdAt != null) ...[
              const SizedBox(height: AppSpacing.xxxs),
              Text(
                'Invited ${_formatDate(createdAt)}',
                style: AppTypography.labelSmall.copyWith(
                  color: context.colorScheme.outline,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xxs),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (isPending)
                  TextButton.icon(
                    onPressed: () => _resendInvite(guard['email']),
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Resend Invite'),
                  )
                else
                  TextButton.icon(
                    onPressed: () => _toggleGuardStatus(guard['id'], isActive),
                    icon: Icon(
                      isActive ? Icons.block : Icons.check_circle,
                      size: 16,
                    ),
                    label: Text(isActive ? 'Deactivate' : 'Reactivate'),
                    style: TextButton.styleFrom(
                      foregroundColor: isActive
                          ? AppColors.error
                          : AppColors.success,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) {
      return 'today';
    } else if (diff.inDays == 1) {
      return 'yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} days ago';
    } else if (diff.inDays < 30) {
      final weeks = (diff.inDays / 7).floor();
      return '$weeks ${weeks == 1 ? 'week' : 'weeks'} ago';
    } else {
      final months = (diff.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    }
  }
}
