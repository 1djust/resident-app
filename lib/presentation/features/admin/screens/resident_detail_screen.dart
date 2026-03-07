import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../widgets/loading/skeleton_loader.dart';

class ResidentDetailScreen extends StatefulWidget {
  final String residentId;

  const ResidentDetailScreen({super.key, required this.residentId});

  @override
  State<ResidentDetailScreen> createState() => _ResidentDetailScreenState();
}

class _ResidentDetailScreenState extends State<ResidentDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, dynamic>? _resident;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _loadResidentDetails();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadResidentDetails() async {
    setState(() => _isLoading = true);

    try {
      final supabase = SupabaseService().client;
      final response = await supabase
          .from('profiles')
          .select('*, houses(house_number, streets(name, type))')
          .eq('id', widget.residentId)
          .single();

      setState(() {
        _resident = response;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading resident: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(_resident?['full_name'] ?? 'Resident Details'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit Resident',
            onPressed: () {
              // TODO: Navigate to edit screen
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Profile'),
            Tab(text: 'Family'),
            Tab(text: 'Vehicles'),
            Tab(text: 'Documents'),
            Tab(text: 'History'),
            Tab(text: 'Messages'),
          ],
        ),
      ),
      body: _isLoading
          ? const SkeletonListScreen(cardCount: 3, statCount: 0)
          : TabBarView(
              controller: _tabController,
              children: [
                _buildProfileTab(),
                _buildPlaceholderTab('Family Members', Icons.family_restroom),
                _buildPlaceholderTab('Vehicles', Icons.directions_car),
                _buildPlaceholderTab('Documents', Icons.description),
                _buildPlaceholderTab('History', Icons.history),
                _buildPlaceholderTab('Messages', Icons.message),
              ],
            ),
    );
  }

  Widget _buildProfileTab() {
    if (_resident == null) return const SizedBox();

    final house = _resident!['houses'];
    final houseNumber = house?['house_number'] ?? 'N/A';
    final street = house?['streets'];
    final streetName = street != null
        ? '${street['name']} ${street['type']}'
        : 'N/A';
    final isActive = _resident!['is_active'] == true;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile Header
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: isActive
                      ? AppColors.adminPrimary
                      : context.colorScheme.outline,
                  child: Text(
                    (_resident!['full_name'] ?? 'R')[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontSize: 36),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _resident!['full_name'] ?? 'Unknown',
                  style: AppTypography.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxxs,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.success.withValues(alpha: 0.1)
                        : AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    isActive ? 'Active Resident' : 'Inactive',
                    style: AppTypography.labelMedium.copyWith(
                      color: isActive ? AppColors.success : AppColors.error,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Action Buttons
          Row(
            children: [
              if (!isActive)
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _updateStatus(true),
                          icon: const Icon(
                            Icons.check_circle,
                            color: Colors.white,
                          ),
                          label: const Text('Approve'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sm,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _confirmReject(),
                          icon: const Icon(Icons.cancel, color: Colors.white),
                          label: const Text('Reject'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.error,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sm,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (isActive)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _updateStatus(false),
                    icon: const Icon(Icons.block, color: Colors.white),
                    label: const Text('Deactivate'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // Contact Information
          _buildSectionTitle('Contact Information'),
          _buildInfoCard([
            _buildInfoRow(Icons.email, 'Email', _resident!['email'] ?? 'N/A'),
            _buildInfoRow(Icons.phone, 'Phone', _resident!['phone'] ?? 'N/A'),
          ]),

          const SizedBox(height: AppSpacing.md),

          // Address Information
          _buildSectionTitle('Address Information'),
          _buildInfoCard([
            _buildInfoRow(Icons.edit_road, 'Street', streetName),
            _buildInfoRow(Icons.home, 'House Number', houseNumber),
          ]),

          const SizedBox(height: AppSpacing.md),

          // Account Information
          _buildSectionTitle('Account Information'),
          _buildInfoCard([
            _buildInfoRow(
              Icons.calendar_today,
              'Move-In Date',
              _formatDate(_resident!['created_at']),
            ),
            _buildInfoRow(Icons.badge, 'Role', _resident!['role'] ?? 'N/A'),
          ]),
        ],
      ),
    );
  }

  Future<void> _updateStatus(bool approve) async {
    setState(() => _isLoading = true);
    try {
      await SupabaseService().updateProfileStatus(
        widget.residentId,
        approve ? 'approved' : 'rejected',
      );

      if (approve) {
        // Send notification to user (optional, can be added to service)
      }

      await _loadResidentDetails();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              approve
                  ? 'Resident approved successfully'
                  : 'Resident deactivated',
            ),
            backgroundColor: approve
                ? AppColors.success
                : AppColors.adminPrimary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating status: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _confirmReject() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Resident Request?'),
        content: const Text(
          'This will permanently remove the resident request. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Reject & Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isLoading = true);
      try {
        await SupabaseService().deleteProfile(widget.residentId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Resident request rejected and removed'),
              backgroundColor: AppColors.adminPrimary,
            ),
          );
          Navigator.of(context).pop(); // Go back to list
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error rejecting request: $e'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  Widget _buildPlaceholderTab(String title, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: context.colorScheme.outline),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            style: AppTypography.titleMedium.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Feature coming soon',
            style: AppTypography.bodySmall.copyWith(
              color: context.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        title,
        style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildInfoCard(List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(children: children),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.adminPrimary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.labelSmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(value, style: AppTypography.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return 'N/A';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return 'N/A';
    }
  }
}
