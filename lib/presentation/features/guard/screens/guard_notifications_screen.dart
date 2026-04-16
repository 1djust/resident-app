import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../widgets/feedback/empty_state.dart';
import '../../../../widgets/loading/skeleton_loader.dart';

class GuardNotificationsScreen extends StatefulWidget {
  const GuardNotificationsScreen({super.key});

  @override
  State<GuardNotificationsScreen> createState() => _GuardNotificationsScreenState();
}

class _GuardNotificationsScreenState extends State<GuardNotificationsScreen> {
  Future<void> _markAsRead(String id) async {
    try {
      final supabase = Supabase.instance.client;
      await supabase
          .from('notifications')
          .update({'is_read': true})
          .eq('id', id);
    } catch (e) {
      // Silent failure
    }
  }

  Future<void> _deleteNotification(String id) async {
    try {
      final supabase = Supabase.instance.client;
      await supabase.from('notifications').delete().eq('id', id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting notification: $e'),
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
        title: const Text('Security Alerts'),
        backgroundColor: AppColors.roleSecurity,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: SupabaseService().streamNotifications(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData) {
            return const SkeletonListScreen(cardCount: 6, statCount: 0);
          }

          final notifications = snapshot.data!;

          if (notifications.isEmpty) {
            return EmptyStateWidget(
              icon: Icons.notifications_none,
              title: 'No Alerts',
              description: 'All clear for now!',
              iconColor: context.colorScheme.onSurfaceVariant,
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.sm),
            itemCount: notifications.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return _buildNotificationCard(notification);
            },
          );
        },
      ),
    );
  }

  Widget _buildNotificationCard(Map<String, dynamic> notification) {
    final isRead = notification['is_read'] == true;
    final type = notification['type'] ?? 'info';

    return Dismissible(
      key: Key(notification['id']),
      background: Container(
        color: AppColors.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.md),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      direction: DismissDirection.endToStart,
      onDismissed: (direction) {
        _deleteNotification(notification['id']);
      },
      child: Card(
        color: isRead ? AppColors.surface : context.theme.scaffoldBackgroundColor,
        elevation: isRead ? 0 : 2,
        child: InkWell(
          onTap: () async {
            if (!isRead) {
              await _markAsRead(notification['id']);
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTypeIcon(type),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              notification['title'],
                              style: AppTypography.titleMedium.copyWith(
                                fontWeight: isRead
                                    ? FontWeight.normal
                                    : FontWeight.bold,
                              ),
                            ),
                          ),
                          if (!isRead) ...[
                            const SizedBox(width: 8),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.roleSecurity,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            color: context.colorScheme.outline,
                            onPressed: () =>
                                _deleteNotification(notification['id']),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        notification['message'],
                        style: AppTypography.bodyMedium.copyWith(
                          color: isRead
                              ? context.colorScheme.onSurfaceVariant
                              : context.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _formatTime(notification['created_at']),
                        style: AppTypography.labelSmall.copyWith(
                          color: context.colorScheme.outline,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypeIcon(String type) {
    IconData icon;
    Color color;

    switch (type) {
      case 'alert':
        icon = Icons.error_outline;
        color = AppColors.error;
        break;
      case 'success':
        icon = Icons.check_circle_outline;
        color = AppColors.success;
        break;
      case 'warning':
        icon = Icons.warning_amber_rounded;
        color = AppColors.warning;
        break;
      case 'info':
      default:
        icon = Icons.info_outline;
        color = AppColors.roleSecurity;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }

  String _formatTime(String? dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr).toLocal();
      final now = DateTime.now();
      final diff = now.difference(date);

      if (diff.inMinutes < 60) {
        return '${diff.inMinutes}m ago';
      } else if (diff.inHours < 24) {
        return '${diff.inHours}h ago';
      } else {
        return '${diff.inDays}d ago';
      }
    } catch (_) {
      return '';
    }
  }
}
