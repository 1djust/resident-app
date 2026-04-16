import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';

class AddMaintenanceModal extends StatefulWidget {
  final Map<String, dynamic>? request;
  const AddMaintenanceModal({super.key, this.request});

  @override
  State<AddMaintenanceModal> createState() => _AddMaintenanceModalState();
}

class _AddMaintenanceModalState extends State<AddMaintenanceModal> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _assignedToController;

  late String _type;
  late String _priority;
  late DateTime _scheduledDate;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final req = widget.request;
    _titleController = TextEditingController(text: req?['title'] ?? '');
    _descriptionController = TextEditingController(text: req?['description'] ?? '');
    _assignedToController = TextEditingController(text: req?['assigned_to'] ?? '');
    _type = req?['type'] ?? 'preventive';
    _priority = req?['priority'] ?? 'medium';
    
    final dateStr = req?['scheduled_date'] ?? req?['date'];
    _scheduledDate = dateStr != null ? DateTime.tryParse(dateStr) ?? DateTime.now() : DateTime.now();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final supabase = SupabaseService().client;
      final user = supabase.auth.currentUser;

      if (user == null) throw Exception('User not logged in');

      final data = {
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'type': _type,
        'priority': _priority,
        'assigned_to': _assignedToController.text.trim(),
        'scheduled_date': _scheduledDate.toIso8601String().split('T')[0],
      };

      if (widget.request != null) {
        // Update existing
        await SupabaseService().updateMaintenanceRequest(widget.request!['id'], data);
      } else {
        // Insert new
        await supabase.from('maintenance_requests').insert({
          ...data,
          'status': 'scheduled',
          'reported_by': user.id,
        });
      }

      if (mounted) {
        Navigator.pop(context, true); // Return true to indicate success
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.request != null 
                ? 'Maintenance task updated successfully' 
                : 'Maintenance task scheduled successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _scheduledDate,
      firstDate: widget.request != null ? DateTime(2000) : DateTime.now(), // Allow past dates for editing
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(primary: AppColors.adminPrimary),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _scheduledDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.request != null;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(isEditing ? 'Edit Maintenance Task' : 'Schedule Maintenance', 
                style: AppTypography.headlineSmall),
            const SizedBox(height: AppSpacing.md),

            // Title
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
              validator: (v) => v?.isEmpty == true ? 'Required' : null,
            ),
            const SizedBox(height: AppSpacing.sm),

            // Description
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.sm),

            // Row for Type and Priority
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _type,
                    decoration: const InputDecoration(
                      labelText: 'Type',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'preventive',
                        child: Text('Preventive'),
                      ),
                      DropdownMenuItem(
                        value: 'resident_request',
                        child: Text('Request'),
                      ),
                      DropdownMenuItem(
                        value: 'emergency',
                        child: Text('Emergency'),
                      ),
                    ],
                    onChanged: (v) => setState(() => _type = v!),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _priority,
                    decoration: const InputDecoration(
                      labelText: 'Priority',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'low', child: Text('Low')),
                      DropdownMenuItem(value: 'medium', child: Text('Medium')),
                      DropdownMenuItem(value: 'high', child: Text('High')),
                      DropdownMenuItem(
                        value: 'critical',
                        child: Text('Critical'),
                      ),
                    ],
                    onChanged: (v) => setState(() => _priority = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Date Picker
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Scheduled Date',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(
                  _scheduledDate.toString().split(' ')[0],
                  style: AppTypography.bodyMedium,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Assigned To
            TextFormField(
              controller: _assignedToController,
              decoration: const InputDecoration(
                labelText: 'Assigned To (Vendor/Person)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Submit Button
            ElevatedButton(
              onPressed: _isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(isEditing ? 'Update Task' : 'Schedule Task'),
            ),
            SizedBox(height: MediaQuery.of(context).viewInsets.bottom),
          ],
        ),
      ),
    );
  }
}
