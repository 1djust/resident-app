import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_extension.dart';

class AnnouncementDetailScreen extends StatefulWidget {
  final Map<String, dynamic> announcement;

  const AnnouncementDetailScreen({
    super.key,
    required this.announcement,
  });

  @override
  State<AnnouncementDetailScreen> createState() => _AnnouncementDetailScreenState();
}

class _AnnouncementDetailScreenState extends State<AnnouncementDetailScreen> {
  @override
  void initState() {
    super.initState();
    _markAsRead();
  }

  Future<void> _markAsRead() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      // Record the read in the database
      // The UNIQUE constraint on (announcement_id, user_id) 
      // ensures we don't count the same user multiple times.
      await Supabase.instance.client.from('announcement_reads').upsert({
        'announcement_id': widget.announcement['id'],
        'user_id': user.id,
      });
    } catch (e) {
      debugPrint('Error marking announcement as read: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final announcement = widget.announcement;
    final sentDate = announcement['sent_date']?.toString().split('T')[0] ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Announcement Details'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.campaign_rounded,
                  color: AppColors.adminPrimary,
                  size: 28,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    announcement['title'] ?? 'Announcement',
                    style: AppTypography.headlineSmall.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Icon(
                  Icons.access_time,
                  size: 16,
                  color: context.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Sent on $sentDate',
                  style: AppTypography.bodySmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.adminPrimary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    announcement['target_audience'] ?? 'All Residents',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.adminPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: AppSpacing.xl),
            Text(
              announcement['content'] ?? '',
              style: AppTypography.bodyLarge.copyWith(
                height: 1.6,
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            Center(
              child: Opacity(
                opacity: 0.5,
                child: Text(
                  'End of announcement',
                  style: AppTypography.labelSmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
