import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/loading/skeleton_loader.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/services/supabase_service.dart';

class IncidentsScreen extends StatefulWidget {
  const IncidentsScreen({super.key});

  @override
  State<IncidentsScreen> createState() => _IncidentsScreenState();
}

class _IncidentsScreenState extends State<IncidentsScreen> {
  String _selectedSeverity = 'all';
  List<Map<String, dynamic>> _incidents = [];
  bool _isLoading = true;
  RealtimeChannel? _incidentsChannel;

  @override
  void initState() {
    super.initState();
    _loadIncidents();
    _setupRealtimeSubscription();
  }

  @override
  void dispose() {
    if (_incidentsChannel != null) {
      Supabase.instance.client.removeChannel(_incidentsChannel!);
    }
    super.dispose();
  }

  void _setupRealtimeSubscription() {
    debugPrint('[ADMIN] Setting up incidents realtime subscription...');
    _incidentsChannel = Supabase.instance.client
        .channel('admin_incidents_realtime')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'incidents',
          callback: (payload) {
            debugPrint('[ADMIN] INCIDENTS REALTIME: ${payload.eventType}');
            if (mounted) {
              if (payload.eventType == PostgresChangeEvent.insert) {
                final newIncident = payload.newRecord;
                final title = newIncident['title'] ?? 'New Incident';
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('ALERT: $title'),
                    backgroundColor: AppColors.error,
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 8),
                  ),
                );
              }
              _loadIncidents();
            }
          },
        )
      ..subscribe((status, error) {
        debugPrint('[ADMIN] Incidents subscription status: $status');
        if (error != null) debugPrint('[ADMIN] Incidents subscription error: $error');
      });
  }

  Future<void> _loadIncidents() async {
    setState(() => _isLoading = true);

    try {
      final supabase = Supabase.instance.client;
      final response = await supabase
          .from('incidents')
          .select(
            '*, profiles:reported_by(full_name, email)',
          )
          .order('created_at', ascending: false);

      final List<Map<String, dynamic>> data = List<Map<String, dynamic>>.from(
        response,
      );

      setState(() {
        _incidents = data.map((incident) {
          final profile = incident['profiles'] as Map<String, dynamic>?;
          final reporterName = profile != null
              ? (profile['full_name'] ?? profile['email'] ?? 'Unknown')
              : 'Unknown';

          return {
            'id': incident['id'],
            'title': incident['title'],
            'description': incident['description'] ?? '',
            'severity': incident['severity'],
            'status': incident['status'],
            'reported_by': reporterName,
            'reported_by_id': incident['reported_by'],
            'created_at': incident['created_at'],
          };
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading incidents: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> _getIncidentsByStatus(String status) {
    var filtered = _incidents.where((inc) => inc['status'] == status);

    if (_selectedSeverity != 'all') {
      filtered = filtered.where((inc) => inc['severity'] == _selectedSeverity);
    }

    return filtered.toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Security Incidents'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_alert),
            tooltip: 'Report Incident',
            onPressed: () {
              _showReportIncidentModal();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Severity Filter
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildSeverityChip('All', 'all'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildSeverityChip('Critical', 'critical'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildSeverityChip('High', 'high'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildSeverityChip('Medium', 'medium'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildSeverityChip('Low', 'low'),
                ],
              ),
            ),
          ),

          // Stats Summary
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  'New',
                  _getIncidentsByStatus('new').length,
                  AppColors.error,
                ),
                _buildStatItem(
                  'Active',
                  _getIncidentsByStatus('acknowledged').length +
                      _getIncidentsByStatus('in_progress').length,
                  AppColors.warning,
                ),
                _buildStatItem(
                  'Resolved',
                  _getIncidentsByStatus('resolved').length,
                  AppColors.success,
                ),
              ],
            ),
          ),

          // Kanban Board
          Expanded(
            child: _isLoading
                ? const SkeletonListScreen(cardCount: 3, statCount: 0)
                : RefreshIndicator(
                    onRefresh: _loadIncidents,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        height: MediaQuery.of(context).size.height * 0.65,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildKanbanColumn(
                              'New',
                              'new',
                              AppColors.error,
                              _getIncidentsByStatus('new'),
                            ),
                            _buildKanbanColumn(
                              'Acknowledged',
                              'acknowledged',
                              AppColors.warning,
                              _getIncidentsByStatus('acknowledged'),
                            ),
                            _buildKanbanColumn(
                              'In Progress',
                              'in_progress',
                              AppColors.adminPrimary,
                              _getIncidentsByStatus('in_progress'),
                            ),
                            _buildKanbanColumn(
                              'Resolved',
                              'resolved',
                              AppColors.success,
                              _getIncidentsByStatus('resolved'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeverityChip(String label, String value) {
    final isSelected = _selectedSeverity == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedSeverity = value),
      backgroundColor: context.theme.scaffoldBackgroundColor,
      selectedColor: _getSeverityColor(value),
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : context.colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        fontSize: 12,
      ),
    );
  }

  Widget _buildStatItem(String label, int count, Color color) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: AppTypography.titleLarge.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildKanbanColumn(
    String title,
    String status,
    Color color,
    List<Map<String, dynamic>> incidents,
  ) {
    return Container(
      width: 300,
      margin: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Column Header
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 20,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  title,
                  style: AppTypography.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    incidents.length.toString(),
                    style: AppTypography.labelSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.sm),

          // Incident Cards - scrollable list
          Expanded(
            child: ListView.builder(
              itemCount: incidents.length,
              itemBuilder: (context, index) =>
                  _buildIncidentCard(incidents[index], status),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIncidentCard(
    Map<String, dynamic> incident,
    String columnStatus,
  ) {
    final severity = incident['severity'] as String;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: _getSeverityColor(severity), width: 2),
      ),
      child: InkWell(
        onTap: () {
          _showIncidentDetail(incident);
        },
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Severity Badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: _getSeverityColor(severity),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  severity.toUpperCase(),
                  style: AppTypography.labelSmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.xs),

              // Title
              Text(
                incident['title'],
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: AppSpacing.xxs),

              // Description
              Text(
                incident['description'],
                style: AppTypography.bodySmall.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: AppSpacing.xs),

              // Footer
              Row(
                children: [
                  Icon(Icons.person, size: 12, color: context.colorScheme.outline),
                  const SizedBox(width: AppSpacing.xxxs),
                  Expanded(
                    child: Text(
                      incident['reported_by'],
                      style: AppTypography.labelSmall.copyWith(
                        color: context.colorScheme.outline,
                        fontSize: 10,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppSpacing.xxxs),

              Text(
                _formatTime(incident['created_at']),
                style: AppTypography.labelSmall.copyWith(
                  color: context.colorScheme.outline,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showIncidentDetail(Map<String, dynamic> incident) {
    String currentStatus = incident['status'] ?? 'pending';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(incident['title'] ?? 'No Title'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Severity: ${incident['severity'].toString().toUpperCase()}',
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      const Text('Status: '),
                      DropdownButton<String>(
                        value: currentStatus,
                        items: const [
                          DropdownMenuItem(value: 'new', child: Text('New')),
                          DropdownMenuItem(
                            value: 'acknowledged',
                            child: Text('Acknowledged'),
                          ),
                          DropdownMenuItem(
                            value: 'in_progress',
                            child: Text('In Progress'),
                          ),
                          DropdownMenuItem(
                            value: 'resolved',
                            child: Text('Resolved'),
                          ),
                          DropdownMenuItem(
                            value: 'closed',
                            child: Text('Closed'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => currentStatus = value);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text('Description: ${incident['description'] ?? 'No description'}'),
                  const SizedBox(height: AppSpacing.xs),
                  Text('Reported by: ${incident['reported_by'] ?? 'Unknown'}'),
                  const SizedBox(height: AppSpacing.xs),
                  Text('Time: ${_formatTime(incident['created_at'])}'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
              ElevatedButton(
                onPressed: () {
                  _updateIncidentStatus(incident['id'], currentStatus);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Update Status'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _updateIncidentStatus(String id, String newStatus) async {
    final index = _incidents.indexWhere((i) => i['id'] == id);
    if (index == -1) return;

    final oldStatus = _incidents[index]['status'];
    final incidentTitle = _incidents[index]['title'] ?? 'Incident';
    final reportedById = _incidents[index]['reported_by_id'] as String?;

    setState(() {
      _incidents[index]['status'] = newStatus;
    });

    try {
      final supabase = Supabase.instance.client;
      await supabase
          .from('incidents')
          .update({'status': newStatus})
          .eq('id', id);

      // Notify the resident who reported this incident
      if (reportedById != null) {
        final statusLabel = newStatus.replaceAll('_', ' ').toUpperCase();
        try {
          await SupabaseService().createNotification(
            title: 'SOS Update: $statusLabel',
            message: 'Your emergency alert "$incidentTitle" has been updated to $statusLabel.',
            userId: reportedById,
            type: 'info',
          ).timeout(const Duration(seconds: 5));
          debugPrint('[ADMIN] ✅ Resident notification sent');
        } catch (notifErr) {
          debugPrint('[ADMIN] ❌ Resident notification failed: $notifErr');
        }

        // Also notify all on-duty guards
        try {
          final guards = await supabase
              .from('profiles')
              .select('id')
              .eq('role', 'guard');
          final guardList = List<Map<String, dynamic>>.from(guards);
          for (final guard in guardList) {
            await SupabaseService().createNotification(
              title: 'SOS Update: $statusLabel',
              message: 'Emergency alert "$incidentTitle" has been updated to $statusLabel by Admin.',
              userId: guard['id'] as String,
              type: 'alert',
            ).timeout(const Duration(seconds: 5));
          }
          debugPrint('[ADMIN] ✅ Guard notifications sent to ${guardList.length} guards');
        } catch (guardErr) {
          debugPrint('[ADMIN] ❌ Guard notifications failed: $guardErr');
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Status updated successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _incidents[index]['status'] = oldStatus;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating status: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _createIncident(Map<String, dynamic> incidentData) async {
    try {
      final supabase = Supabase.instance.client;
      await supabase.from('incidents').insert(incidentData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Incident reported successfully'),
            backgroundColor: AppColors.success,
          ),
        );
        _loadIncidents();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error reporting incident: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showReportIncidentModal() {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    String selectedSeverity = 'medium';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: AppSpacing.md,
              right: AppSpacing.md,
              top: AppSpacing.md,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppRadius.lg),
              ),
            ),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Report Incident', style: AppTypography.titleLarge),
                    const SizedBox(height: AppSpacing.md),

                    TextFormField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                        prefixIcon: Icon(Icons.title),
                      ),
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Required' : null,
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    TextFormField(
                      controller: descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        prefixIcon: Icon(Icons.description),
                      ),
                      maxLines: 3,
                      validator: (value) =>
                          value?.isEmpty ?? true ? 'Required' : null,
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    DropdownButtonFormField<String>(
                      initialValue: selectedSeverity,
                      decoration: const InputDecoration(
                        labelText: 'Severity',
                        prefixIcon: Icon(Icons.warning),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'low', child: Text('Low')),
                        DropdownMenuItem(
                          value: 'medium',
                          child: Text('Medium'),
                        ),
                        DropdownMenuItem(value: 'high', child: Text('High')),
                        DropdownMenuItem(
                          value: 'critical',
                          child: Text('Critical'),
                        ),
                      ],
                      onChanged: (value) =>
                          setModalState(() => selectedSeverity = value!),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          if (formKey.currentState!.validate()) {
                            final incidentData = {
                              'title': titleController.text,
                              'description': descriptionController.text,
                              'severity': selectedSeverity,
                              'status': 'new',
                              'created_at': DateTime.now().toUtc().toIso8601String(),
                              'reported_by':
                                  Supabase.instance.client.auth.currentUser?.id,
                            };

                            Navigator.pop(context);
                            _createIncident(incidentData);
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.adminCTA,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Report Incident'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Color _getSeverityColor(String severity) {
    switch (severity) {
      case 'critical':
        return AppColors.statusCritical;
      case 'high':
        return AppColors.statusHigh;
      case 'medium':
        return AppColors.statusMedium;
      case 'low':
        return AppColors.statusLow;
      default:
        return context.colorScheme.onSurfaceVariant;
    }
  }

  String _formatTime(String? dateStr) {
    if (dateStr == null) return 'N/A';
    try {
      final date = DateTime.tryParse(dateStr);
      if (date == null) return dateStr;
      final now = DateTime.now().toUtc();
      final utcDate = date.isUtc ? date : date.toUtc();
      final diff = now.difference(utcDate);

      if (diff.inMinutes < 60) {
        return '${diff.inMinutes}m ago';
      } else if (diff.inHours < 24) {
        return '${diff.inHours}h ago';
      } else {
        return '${diff.inDays}d ago';
      }
    } catch (e) {
      return dateStr;
    }
  }
}
