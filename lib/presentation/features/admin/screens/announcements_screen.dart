import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/loading/skeleton_loader.dart';
import '../../../../widgets/feedback/empty_state.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  List<Map<String, dynamic>> _announcements = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAnnouncements();
  }

  Future<void> _loadAnnouncements() async {
    setState(() => _isLoading = true);

    try {
      // TODO: Replace with actual Supabase query
      await Future.delayed(const Duration(seconds: 1));

      setState(() {
        _announcements = [
          {
            'id': '1',
            'title': 'Pool Maintenance Schedule',
            'content':
                'The swimming pool will be closed for maintenance from Feb 15-17.',
            'target_audience': 'All Residents',
            'status': 'sent',
            'sent_date': '2024-02-10 14:30',
            'read_count': 145,
            'total_recipients': 200,
          },
          {
            'id': '2',
            'title': 'Main Street Water Outage',
            'content':
                'Water supply will be interrupted on Feb 12 from 9 AM to 2 PM for tank cleaning.',
            'target_audience': 'Main Street',
            'status': 'sent',
            'sent_date': '2024-02-09 08:00',
            'read_count': 48,
            'total_recipients': 50,
          },
          {
            'id': '3',
            'title': 'Annual General Meeting',
            'content':
                'AGM scheduled for February 25th at 6 PM in the Event Hall. All residents are encouraged to attend.',
            'target_audience': 'All Residents',
            'status': 'scheduled',
            'scheduled_date': '2024-02-20 09:00',
            'total_recipients': 200,
          },
        ];
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading announcements: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showComposerModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AnnouncementComposerModal(),
    ).then((result) {
      if (result == true) {
        _loadAnnouncements();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final sentCount = _announcements.where((a) => a['status'] == 'sent').length;
    final scheduledCount = _announcements
        .where((a) => a['status'] == 'scheduled')
        .length;
    final avgReadRate = _calculateAvgReadRate();

    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Announcements'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showComposerModal,
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New Announcement'),
      ),
      body: Column(
        children: [
          // Stats Bar
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  'Total',
                  _announcements.length.toString(),
                  AppColors.adminPrimary,
                ),
                _buildStatItem('Sent', sentCount.toString(), AppColors.success),
                _buildStatItem(
                  'Scheduled',
                  scheduledCount.toString(),
                  AppColors.warning,
                ),
                _buildStatItem(
                  'Avg Read Rate',
                  '$avgReadRate%',
                  AppColors.info,
                ),
              ],
            ),
          ),

          // Announcements List
          Expanded(
            child: _isLoading
                ? const SkeletonListScreen(cardCount: 3, statCount: 0)
                : _announcements.isEmpty
                ? EmptyStateWidget.announcements(onAdd: _showComposerModal)
                : RefreshIndicator(
                    onRefresh: _loadAnnouncements,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: _announcements.length,
                      itemBuilder: (context, index) {
                        final announcement = _announcements[index];
                        return _buildAnnouncementCard(announcement);
                      },
                    ),
                  ),
          ),
        ],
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
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildAnnouncementCard(Map<String, dynamic> announcement) {
    final status = announcement['status'] as String;
    final isSent = status == 'sent';

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title and Status
            Row(
              children: [
                Expanded(
                  child: Text(
                    announcement['title'],
                    style: AppTypography.titleMedium.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isSent
                        ? AppColors.success.withValues(alpha: 0.1)
                        : AppColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: AppTypography.labelSmall.copyWith(
                      color: isSent ? AppColors.success : AppColors.warning,
                      fontWeight: FontWeight.w600,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.xs),

            // Content Preview
            Text(
              announcement['content'],
              style: AppTypography.bodySmall.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: AppSpacing.sm),

            // Target Audience
            Row(
              children: [
                Icon(Icons.people, size: 14, color: context.colorScheme.onSurfaceVariant),
                const SizedBox(width: AppSpacing.xxxs),
                Text(
                  announcement['target_audience'],
                  style: AppTypography.labelSmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.xxs),

            // Date
            Row(
              children: [
                Icon(
                  isSent ? Icons.check_circle : Icons.schedule,
                  size: 14,
                  color: context.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xxxs),
                Text(
                  isSent
                      ? 'Sent: ${announcement['sent_date']}'
                      : 'Scheduled: ${announcement['scheduled_date']}',
                  style: AppTypography.labelSmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),

            if (isSent) ...[
              const SizedBox(height: AppSpacing.sm),

              // Read Stats
              Container(
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Row(
                  children: [
                    Icon(Icons.visibility, size: 14, color: AppColors.info),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      '${announcement['read_count']} / ${announcement['total_recipients']} read',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.info,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${((announcement['read_count'] / announcement['total_recipients']) * 100).toStringAsFixed(0)}%',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.info,
                        fontWeight: FontWeight.bold,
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

  int _calculateAvgReadRate() {
    if (_announcements.isEmpty) return 0;

    final sentAnnouncements = _announcements.where(
      (a) => a['status'] == 'sent',
    );
    if (sentAnnouncements.isEmpty) return 0;

    double totalRate = 0;
    for (final announcement in sentAnnouncements) {
      final rate =
          (announcement['read_count'] / announcement['total_recipients']) * 100;
      totalRate += rate;
    }

    return (totalRate / sentAnnouncements.length).round();
  }
}

class AnnouncementComposerModal extends StatefulWidget {
  const AnnouncementComposerModal({super.key});

  @override
  State<AnnouncementComposerModal> createState() =>
      _AnnouncementComposerModalState();
}

class _AnnouncementComposerModalState extends State<AnnouncementComposerModal> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  String _selectedAudience = 'all';
  String _sendOption = 'now';
  DateTime? _scheduledDate;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(Icons.campaign, color: AppColors.adminPrimary),
              const SizedBox(width: AppSpacing.sm),
              Text('New Announcement', style: AppTypography.titleLarge),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      hintText: 'Enter announcement title',
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Content
                  TextField(
                    controller: _contentController,
                    decoration: const InputDecoration(
                      labelText: 'Content',
                      hintText: 'Enter announcement content',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 5,
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Target Audience
                  Text(
                    'Target Audience',
                    style: AppTypography.titleSmall.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      ChoiceChip(
                        label: const Text('All Residents'),
                        selected: _selectedAudience == 'all',
                        onSelected: (_) =>
                            setState(() => _selectedAudience = 'all'),
                      ),
                      ChoiceChip(
                        label: const Text('Main Street'),
                        selected: _selectedAudience == 'main_street',
                        onSelected: (_) =>
                            setState(() => _selectedAudience = 'main_street'),
                      ),
                      ChoiceChip(
                        label: const Text('Oak Avenue'),
                        selected: _selectedAudience == 'oak_avenue',
                        onSelected: (_) =>
                            setState(() => _selectedAudience = 'oak_avenue'),
                      ),
                      ChoiceChip(
                        label: const Text('Specific Units'),
                        selected: _selectedAudience == 'specific',
                        onSelected: (_) =>
                            setState(() => _selectedAudience = 'specific'),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.md),

                  // Send Option
                  Text(
                    'Send Option',
                    style: AppTypography.titleSmall.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      ChoiceChip(
                        label: const Text('Send Now'),
                        selected: _sendOption == 'now',
                        onSelected: (_) => setState(() {
                          _sendOption = 'now';
                          _scheduledDate = null;
                        }),
                      ),
                      ChoiceChip(
                        label: const Text('Schedule for Later'),
                        selected: _sendOption == 'schedule',
                        onSelected: (_) =>
                            setState(() => _sendOption = 'schedule'),
                      ),
                    ],
                  ),

                  if (_sendOption == 'schedule') ...[
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365),
                          ),
                        );
                        if (date != null) {
                          setState(() => _scheduledDate = date);
                        }
                      },
                      icon: const Icon(Icons.calendar_today),
                      label: Text(
                        _scheduledDate == null
                            ? 'Select Date & Time'
                            : 'Scheduled: ${_scheduledDate!.toString().split('.')[0]}',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    // TODO: Show preview
                  },
                  child: const Text('Preview'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: () {
                    // TODO: Send/Schedule announcement
                    Navigator.pop(context, true);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          _sendOption == 'now'
                              ? 'Announcement sent!'
                              : 'Announcement scheduled!',
                        ),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.adminPrimary,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(_sendOption == 'now' ? 'Send Now' : 'Schedule'),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}
