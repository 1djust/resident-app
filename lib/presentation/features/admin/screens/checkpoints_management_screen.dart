import 'package:flutter/material.dart';
import '../../../../core/theme/theme_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';


class CheckpointsManagementScreen extends StatefulWidget {
  const CheckpointsManagementScreen({super.key});

  @override
  State<CheckpointsManagementScreen> createState() => _CheckpointsManagementScreenState();
}

class _CheckpointsManagementScreenState extends State<CheckpointsManagementScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _checkpoints = [];

  @override
  void initState() {
    super.initState();
    _loadCheckpoints();
  }

  Future<void> _loadCheckpoints() async {
    setState(() => _isLoading = true);
    try {
      // final data = await _supabase.getCheckpoints();
      setState(() {
        _checkpoints = [];
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading checkpoints: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteCheckpoint(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Checkpoint'),
        content: const Text('Are you sure you want to delete this checkpoint? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      // await _supabase.deleteCheckpoint(id);
      // await _loadCheckpoints();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Checkpoint feature disabled'), backgroundColor: AppColors.error),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting checkpoint: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  void _showAddCheckpointDialog() {
    final formKey = GlobalKey<FormState>();
    // String name = '';
    // String location = '';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Checkpoint'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Checkpoint Name',
                  hintText: 'e.g. Lobby Entrance',
                  border: OutlineInputBorder(),
                ),
                validator: (val) => val == null || val.isEmpty ? 'Name is required' : null,
                // onSaved: (val) => location = val ?? '',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                formKey.currentState!.save();
                Navigator.pop(context);
                
                setState(() => _isLoading = true);
                try {
                  // await _supabase.addCheckpoint(name, location);
                  // await _loadCheckpoints();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Checkpoint feature disabled'), backgroundColor: AppColors.error),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    setState(() => _isLoading = false);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error adding checkpoint: $e'), backgroundColor: AppColors.error),
                    );
                  }
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.adminPrimary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Manage Checkpoints'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddCheckpointDialog,
        backgroundColor: AppColors.adminPrimary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadCheckpoints,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Total Active Checkpoints',
                                  style: AppTypography.titleMedium,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  '${_checkpoints.length}',
                                  style: AppTypography.headlineMedium.copyWith(
                                    color: AppColors.adminPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            Icon(Icons.location_on, size: 48, color: AppColors.adminPrimary.withValues(alpha: 0.2)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Expanded(
                      child: _checkpoints.isEmpty
                          ? Center(
                              child: Text(
                                'No checkpoints found. Add one above.',
                                style: AppTypography.bodyLarge.copyWith(color: AppColors.textSecondary),
                              ),
                            )
                          : ListView.builder(
                              itemCount: _checkpoints.length,
                              itemBuilder: (context, index) {
                                final cp = _checkpoints[index];
                                return Card(
                                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                                  child: ListTile(
                                    leading: const CircleAvatar(
                                      backgroundColor: AppColors.adminPrimary,
                                      child: Icon(Icons.qr_code_scanner, color: Colors.white, size: 20),
                                    ),
                                    title: Text(cp['name'] ?? '', style: AppTypography.titleSmall),
                                    subtitle: Text(cp['location'] ?? ''),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.delete_outline, color: AppColors.error),
                                      onPressed: () => _deleteCheckpoint(cp['id']),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
