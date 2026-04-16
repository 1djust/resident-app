import 'dart:ui';
import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_spacing.dart';
import '../widgets/greeting_card.dart';
import '../widgets/quick_action_item.dart';
import '../widgets/activity_feed_item.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../layout/main_layout.dart';
import 'resident_payment_history_screen.dart';
import 'announcement_detail_screen.dart';
import 'announcement_archive_screen.dart';
import 'resident_notifications_screen.dart';
import '../../emergency/screens/panic_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _supabase = Supabase.instance.client;
  Map<String, dynamic>? _profile;
  int _visitorCount = 0;
  late final PageController _announcementController;

  @override
  void initState() {
    super.initState();
    _announcementController = PageController(viewportFraction: 0.85);
    _loadData();
  }

  @override
  void dispose() {
    _announcementController.dispose();
    super.dispose();
  }

  // Removed _setupAnnouncementsSubscription - handled by StreamBuilder

  Future<void> _loadData() async {
    try {
      final futures = await Future.wait([
        SupabaseService().getProfile(),
        SupabaseService().getVisitors(),
      ]);

      if (mounted) {
        setState(() {
          _profile = futures[0] as Map<String, dynamic>?;
          final visitors = futures[1] as List<Map<String, dynamic>>;
          _visitorCount = visitors
              .where(
                (v) =>
                    v['status'] == 'pre_approved' ||
                    v['status'] == 'checked_in',
              )
              .length;
        });
      }

      // Load announcements no longer needed here - handled by StreamBuilder
    } catch (e) {
      if (mounted) {}
    }
  }

  // Removed _loadAnnouncements - now using StreamBuilder stream directly

  List<Map<String, dynamic>> _filterAnnouncements(
      List<Map<String, dynamic>> all) {
    final houses = _profile?['houses'];
    String? residentStreet;

    if (houses != null) {
      // Handle both Map and List structures for safety
      final houseData = (houses is List && houses.isNotEmpty) ? houses.first : houses;
      
      if (houseData is Map) {
        final streets = houseData['streets'];
        if (streets != null) {
          final name = streets['name'] as String? ?? '';
          final type = streets['type'] as String? ?? '';
          residentStreet = type.isNotEmpty ? '$name $type' : name;
        }
      }
    }

    return all.where((a) {
      final target = a['target_audience'] as String? ?? '';
      if (target == 'All Residents') return true;
      if (residentStreet != null && target == residentStreet) return true;
      return false;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          StreamBuilder<int>(
            stream: SupabaseService().streamUnreadNotificationsCount(),
            builder: (context, snapshot) {
              final count = snapshot.data ?? 0;
              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.notifications_none_rounded,
                      color: context.colorScheme.onSurface,
                      size: 28,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ResidentNotificationsScreen(),
                        ),
                      );
                    },
                  ),
                  if (count > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          count > 9 ? '9+' : '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: SafeArea(
        top: false, // AppBar handles top padding
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GreetingCard(
                userName:
                    _profile?['full_name']?.split(' ').first ?? 'Resident',
                date: _formatDate(DateTime.now()),
                weather: 'Sunny',
                temperature: '24°C',
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Quick Actions', style: AppTypography.titleLarge),
              const SizedBox(height: AppSpacing.md),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: AppSpacing.md,
                mainAxisSpacing: AppSpacing.md,
                childAspectRatio: 1.5,
                children: [
                  QuickActionItem(
                    title: 'My Visitors',
                    icon: Icons.people_rounded,
                    color: AppColors.primary600,
                    backgroundColor: AppColors.primary50,
                    badgeText: _visitorCount > 0 ? '$_visitorCount' : null,
                    onTap: () {
                      context
                          .findAncestorStateOfType<MainLayoutState>()
                          ?.changeTab(1);
                    },
                  ),
                  QuickActionItem(
                    title: 'Request Service',
                    icon: Icons.build_rounded,
                    color: AppColors.warning,
                    backgroundColor: const Color(0xFFFFFBEB),
                    onTap: () {
                      context
                          .findAncestorStateOfType<MainLayoutState>()
                          ?.changeTab(2);
                    },
                  ),
                  QuickActionItem(
                    title: 'Payments',
                    icon: Icons.receipt_long_rounded,
                    color: AppColors.success,
                    backgroundColor: const Color(0xFFECFDF5),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const ResidentPaymentHistoryScreen(),
                        ),
                      );
                    },
                  ),
                  QuickActionItem(
                    title: 'Emergency SOS',
                    icon: Icons.warning_rounded,
                    color: AppColors.error,
                    backgroundColor: const Color(0xFFFEF2F2),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PanicScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: AppSpacing.xl),

              // Announcements Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Announcements', style: AppTypography.titleLarge),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AnnouncementArchiveScreen(
                            profile: _profile,
                          ),
                        ),
                      );
                    },
                    child: Text(
                      'View all',
                      style: TextStyle(
                        color: AppColors.adminPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              StreamBuilder<List<Map<String, dynamic>>>(
                stream: _supabase
                    .from('announcements')
                    .stream(primaryKey: ['id'])
                    .eq('status', 'sent')
                    .order('sent_date', ascending: false),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  if (!snapshot.hasData) {
                    return const SizedBox(
                      height: 140,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  final allAnnouncements = snapshot.data!;
                  final filtered = _filterAnnouncements(allAnnouncements);

                  if (filtered.isEmpty) {
                    return Container(
                      height: 100,
                      decoration: BoxDecoration(
                        color: context.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.campaign_outlined,
                              size: 32,
                              color: context.colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.4),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'No recent announcements',
                              style: AppTypography.labelMedium.copyWith(
                                color: context.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return SizedBox(
                    height: 150, // Fixed height for carousel
                    child: ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context).copyWith(
                        dragDevices: {
                          PointerDeviceKind.touch,
                          PointerDeviceKind.mouse,
                          PointerDeviceKind.trackpad,
                        },
                      ),
                      child: PageView.builder(
                        controller: _announcementController,
                        padEnds: false,
                        physics: const BouncingScrollPhysics(),
                        itemCount: filtered.length > 5 ? 5 : filtered.length,
                        itemBuilder: (context, index) {
                          return Padding(
                            padding:
                                const EdgeInsets.only(right: AppSpacing.md),
                            child: _buildAnnouncementCard(filtered[index]),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: AppSpacing.xl),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Recent Activity', style: AppTypography.titleLarge),
                  TextButton(
                    onPressed: () {},
                    child: Text('View all', style: AppTypography.labelLarge),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              StreamBuilder<List<Map<String, dynamic>>>(
                stream: SupabaseService().streamActivityLogs(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.md),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }
                  final logs = snapshot.data ?? [];
                  if (logs.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                      child: Center(
                        child: Text(
                          'No recent activity',
                          style: TextStyle(color: context.colorScheme.onSurfaceVariant),
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: logs.map((log) {
                      return ActivityFeedItem(
                        title: log['title'] ?? 'Activity',
                        description: log['description'] ?? '',
                        time: _formatTime(log['created_at']),
                        icon: _getIconForType(log['event_type']),
                        iconColor: _getColorForType(log['event_type']),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
  Widget _buildAnnouncementCard(Map<String, dynamic> announcement) {
    final sentDate = announcement['sent_date']?.toString().split('T')[0] ?? '';
    final isNewDate = DateTime.tryParse(announcement['sent_date'] ?? '');
    final isNew = isNewDate != null &&
        isNewDate.difference(DateTime.now()).inHours.abs() < 24;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.adminPrimary.withValues(alpha: 0.08),
            AppColors.adminPrimary.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: AppColors.adminPrimary.withValues(alpha: 0.1),
        ),
      ),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  AnnouncementDetailScreen(announcement: announcement),
            ),
          );
        },
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.adminPrimary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.campaign_rounded,
                      size: 16,
                      color: AppColors.adminPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      announcement['title'] ?? '',
                      style: AppTypography.titleMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isNew)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.adminPrimary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'NEW',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                announcement['content'] ?? '',
                style: AppTypography.bodySmall.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 12,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    sentDate,
                    style: AppTypography.labelSmall.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(
                    Icons.people_outline,
                    size: 12,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      announcement['target_audience'] ?? '',
                      style: AppTypography.labelSmall.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    final months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
  }

  String _formatTime(String? timestamp) {
    if (timestamp == null) return 'Just now';
    final date = DateTime.tryParse(timestamp);
    if (date == null) return 'Just now';
    final now = DateTime.now();
    final difference = now.difference(date);
    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  IconData _getIconForType(String? type) {
    switch (type) {
      case 'visitor':
        return Icons.person_add_rounded;
      case 'maintenance':
        return Icons.build_rounded;
      case 'alert':
        return Icons.warning_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  Color _getColorForType(String? type) {
    switch (type) {
      case 'visitor':
        return AppColors.primary600;
      case 'maintenance':
        return context.colorScheme.onSurfaceVariant;
      case 'alert':
        return AppColors.error;
      default:
        return AppColors.primary600;
    }
  }
}
