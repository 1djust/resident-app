import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_spacing.dart';

import '../../../../widgets/cards/app_card.dart';
import '../../../../widgets/data_display/app_badge.dart';
import 'create_service_request_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Future<List<Map<String, dynamic>>> _requestsFuture;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _requestsFuture = _fetchRequests();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _fetchRequests() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return [];

    try {
      final response = await Supabase.instance.client
          .from('maintenance_requests')
          .select()
          .eq('user_id', user.id)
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
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary600,
          tabs: const [
            Tab(text: 'My Requests'),
            Tab(text: 'Marketplace'),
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
                  color: AppColors.textTertiary,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'No requests items found',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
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
              date: DateFormat(
                'MMM d, yyyy',
              ).format(DateTime.parse(request['created_at'])),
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

  Widget _buildMarketplaceGrid() {
    return GridView.count(
      padding: const EdgeInsets.all(AppSpacing.lg),
      crossAxisCount: 2,
      crossAxisSpacing: AppSpacing.md,
      mainAxisSpacing: AppSpacing.md,
      childAspectRatio: 0.7,
      children: [
        _buildServiceItem(
          title: 'House Cleaning',
          price: '₦5,000/hr',
          rating: 4.8,
          icon: Icons.cleaning_services_rounded,
          color: Colors.teal,
        ),
        _buildServiceItem(
          title: 'Laundry',
          price: '₦2,500/load',
          rating: 4.5,
          icon: Icons.local_laundry_service_rounded,
          color: Colors.blue,
        ),
        _buildServiceItem(
          title: 'Car Wash',
          price: '₦3,000',
          rating: 4.7,
          icon: Icons.local_car_wash_rounded,
          color: Colors.indigo,
        ),
        _buildServiceItem(
          title: 'Pest Control',
          price: 'Variable',
          rating: 4.9,
          icon: Icons.bug_report_rounded,
          color: Colors.orange,
        ),
      ],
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
                  color: AppColors.textTertiary,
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
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                date,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildServiceItem({
    required String title,
    required String price,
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
            title,
            style: AppTypography.titleSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            price,
            style: AppTypography.labelMedium.copyWith(
              color: AppColors.primary600,
              fontWeight: FontWeight.bold,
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
        ],
      ),
    );
  }
}
