import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_spacing.dart';

import '../../../../widgets/cards/app_card.dart';
import '../../../../widgets/data_display/app_badge.dart';
import 'create_service_request_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/supabase_service.dart';

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Future<List<Map<String, dynamic>>> _requestsFuture;
  RealtimeChannel? _requestsChannel;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _requestsFuture = _fetchRequests();
    _setupRequestsSubscription();
  }

  @override
  void dispose() {
    if (_requestsChannel != null) {
      Supabase.instance.client.removeChannel(_requestsChannel!);
    }
    _tabController.dispose();
    super.dispose();
  }

  void _setupRequestsSubscription() {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    debugPrint('Setting up maintenance requests subscription for user: ${user.id}');
    _requestsChannel = Supabase.instance.client
        .channel('maintenance_requests_realtime')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'maintenance_requests',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'reported_by',
            value: user.id,
          ),
          callback: (payload) {
            debugPrint('SERVICES REALTIME EVENT: ${payload.eventType}');
            _refreshRequests();
          },
        )
      ..subscribe((status, error) {
        debugPrint('Services subscription status: $status');
        if (error != null) debugPrint('Services subscription error: $error');
      });
  }

  Future<List<Map<String, dynamic>>> _fetchRequests() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return [];

    try {
      final response = await Supabase.instance.client
          .from('maintenance_requests')
          .select()
          .eq('reported_by', user.id)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching requests: $e');
      return [];
    }
  }

  void _refreshRequests() {
    setState(() {
      _requestsFuture = _fetchRequests();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Services'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary600,
          unselectedLabelColor: context.colorScheme.onSurfaceVariant,
          indicatorColor: AppColors.primary600,
          tabs: const [
            Tab(text: 'My Requests'),
            Tab(text: 'Maintenance Trades'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildRequestsList(), _buildMarketplaceGrid()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'services_screen_fab',
        onPressed: () async {
          final result = await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const CreateServiceRequestScreen(),
            ),
          );
          if (result == true) {
            _refreshRequests();
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('New Request'),
        backgroundColor: AppColors.primary600,
      ),
    );
  }

  Widget _buildRequestsList() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _requestsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final requests = snapshot.data ?? [];

        if (requests.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.assignment_outlined,
                  size: 48,
                  color: context.colorScheme.outline,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'No requests items found',
                  style: AppTypography.bodyMedium.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final request = requests[index];
            return _buildRequestCard(
              id: '#${request['id'].toString().substring(0, 8)}',
              title: request['title'] ?? request['category'] ?? 'Request',
              category: request['category'] ?? 'General',
              status: request['status'] ?? 'pending',
              date: request['created_at'] != null 
                  ? DateFormat('MMM d, yyyy').format(DateTime.parse(request['created_at']))
                  : 'N/A',
              badgeVariant: _getBadgeVariant(request['status']),
            );
          },
        );
      },
    );
  }

  AppBadgeVariant _getBadgeVariant(String? status) {
    switch (status) {
      case 'completed':
        return AppBadgeVariant.success;
      case 'in_progress':
      case 'assigned':
        return AppBadgeVariant.info;
      case 'pending':
        return AppBadgeVariant.warning;
      case 'cancelled':
        return AppBadgeVariant.error;
      default:
        return AppBadgeVariant.neutral;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'plumber':
        return Icons.plumbing_rounded;
      case 'electrician':
        return Icons.electrical_services_rounded;
      case 'carpenter':
        return Icons.handyman_rounded;
      case 'pest control':
        return Icons.pest_control_rounded;
      case 'cleaner':
        return Icons.cleaning_services_rounded;
      case 'painter':
        return Icons.format_paint_rounded;
      default:
        return Icons.build_rounded;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'plumber':
        return Colors.blue;
      case 'electrician':
        return Colors.orange;
      case 'carpenter':
        return Colors.brown;
      case 'pest control':
        return Colors.teal;
      case 'cleaner':
        return Colors.cyan;
      case 'painter':
        return Colors.purple;
      default:
        return AppColors.primary600;
    }
  }

  Widget _buildMarketplaceGrid() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: SupabaseService().getServiceProviders(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final providers = snapshot.data ?? [];

        if (providers.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.engineering_outlined,
                  size: 48,
                  color: context.colorScheme.outline,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'No service providers found',
                  style: AppTypography.bodyMedium.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(AppSpacing.lg),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: AppSpacing.md,
            mainAxisSpacing: AppSpacing.md,
            childAspectRatio: 0.55, // Adjusted from 0.65 to fix remaining overflow
          ),
          itemCount: providers.length,
          itemBuilder: (context, index) {
            final provider = providers[index];
            final category = provider['category'] ?? 'Service';
            return _buildServiceItem(
              companyName: provider['company_name'] ?? 'Provider',
              category: category,
              phone: provider['phone'] ?? '',
              rating: (provider['rating'] as num?)?.toDouble() ?? 5.0,
              icon: _getCategoryIcon(category),
              color: _getCategoryColor(category),
            );
          },
        );
      },
    );
  }

  Widget _buildRequestCard({
    required String id,
    required String title,
    required String category,
    required String status,
    required String date,
    required AppBadgeVariant badgeVariant,
  }) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                id,
                style: AppTypography.labelSmall.copyWith(
                  color: context.colorScheme.outline,
                ),
              ),
              AppBadge(text: status, variant: badgeVariant, isSmall: true),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(title, style: AppTypography.titleMedium),
          const SizedBox(height: 4),
          Text(
            category,
            style: AppTypography.bodySmall.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                date,
                style: AppTypography.labelSmall.copyWith(
                  color: context.colorScheme.outline,
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: context.colorScheme.outline,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildServiceItem({
    required String companyName,
    required String category,
    required String phone,
    required double rating,
    required IconData icon,
    required Color color,
  }) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            companyName,
            style: AppTypography.titleSmall,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            category,
            style: AppTypography.labelMedium.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.star, size: 14, color: AppColors.warning),
              const SizedBox(width: 4),
              Text(rating.toString(), style: AppTypography.labelSmall),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (phone.isNotEmpty)
            Text(
              phone,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.primary600,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),
    );
  }
}
