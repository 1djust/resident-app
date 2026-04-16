import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/theme_extension.dart';
import 'announcement_detail_screen.dart';

class AnnouncementArchiveScreen extends StatefulWidget {
  final Map<String, dynamic>? profile;

  const AnnouncementArchiveScreen({super.key, this.profile});

  @override
  State<AnnouncementArchiveScreen> createState() => _AnnouncementArchiveScreenState();
}

class _AnnouncementArchiveScreenState extends State<AnnouncementArchiveScreen> {

  List<Map<String, dynamic>> _filterAnnouncements(List<Map<String, dynamic>> all) {
    if (widget.profile == null) return all;
    
    final houses = widget.profile?['houses'];
    String? residentStreet;

    if (houses != null) {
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
        title: const Text('All Announcements'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: Supabase.instance.client
            .from('announcements')
            .stream(primaryKey: ['id'])
            .eq('status', 'sent')
            .order('sent_date', ascending: false),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final filtered = _filterAnnouncements(snapshot.data!);

          if (filtered.isEmpty) {
            return const Center(child: Text('No announcements found'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: filtered.length,
            separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              final announcement = filtered[index];
              final sentDate = announcement['sent_date']?.toString().split('T')[0] ?? '';
              
              return Card(
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  side: BorderSide(color: AppColors.adminPrimary.withValues(alpha: 0.1)),
                ),
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AnnouncementDetailScreen(announcement: announcement),
                      ),
                    );
                  },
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
                              child: Icon(Icons.campaign_rounded, size: 16, color: AppColors.adminPrimary),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                announcement['title'] ?? '',
                                style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          announcement['content'] ?? '',
                          style: AppTypography.bodyMedium.copyWith(color: context.colorScheme.onSurfaceVariant),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Icon(Icons.access_time, size: 12, color: context.colorScheme.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Text(
                              sentDate,
                              style: AppTypography.labelSmall.copyWith(color: context.colorScheme.onSurfaceVariant),
                            ),
                            const Spacer(),
                            Text(
                              announcement['target_audience'] ?? '',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.adminPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
