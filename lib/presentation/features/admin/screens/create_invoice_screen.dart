import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';

class CreateInvoiceScreen extends StatefulWidget {
  const CreateInvoiceScreen({super.key});

  @override
  State<CreateInvoiceScreen> createState() => _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends State<CreateInvoiceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _purposeController = TextEditingController();

  List<Map<String, dynamic>> _residents = [];
  String? _selectedResidentId;
  DateTime _dueDate = DateTime.now().add(const Duration(days: 30));
  bool _isLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadResidents();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _purposeController.dispose();
    super.dispose();
  }

  Future<void> _loadResidents() async {
    final residents = await SupabaseService().getAllResidents();
    if (mounted) {
      setState(() {
        _residents = residents;
        _isLoading = false;
      });
    }
  }

  String _getResidentLabel(Map<String, dynamic> resident) {
    final name = resident['full_name'] ?? 'Unknown';
    final houses = resident['houses'];
    if (houses != null && houses is Map && houses['house_number'] != null) {
      final streets = houses['streets'];
      final streetName = streets != null ? ' ${streets['name'] ?? ''} ${streets['type'] ?? ''}' : '';
      return '$name — House ${houses['house_number']}$streetName';
    }
    return name;
  }

  Future<void> _selectDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _submitInvoice() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedResidentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a resident'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      /* Invoice creation commented out
      final cleanedAmount = _amountController.text.replaceAll(',', '');
      await SupabaseService().createInvoice(
        residentId: _selectedResidentId!,
        amount: double.parse(cleanedAmount),
        purpose: _purposeController.text.trim(),
        dueDate: _dueDate,
      );
      */

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invoice created successfully!'), backgroundColor: AppColors.success),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Invoice'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Bill a Resident', style: AppTypography.headlineSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Create a new invoice for a resident. They will be notified immediately.',
                      style: AppTypography.bodyMedium.copyWith(color: context.colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Resident Dropdown
                    Text('Select Resident', style: AppTypography.labelLarge),
                    const SizedBox(height: AppSpacing.xs),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedResidentId,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
                        hintText: 'Choose a resident',
                        prefixIcon: const Icon(Icons.person),
                      ),
                      items: _residents.map((r) {
                        return DropdownMenuItem(
                          value: r['id'] as String,
                          child: Text(_getResidentLabel(r), overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (value) => setState(() => _selectedResidentId = value),
                      validator: (value) => value == null ? 'Required' : null,
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Purpose
                    Text('Purpose', style: AppTypography.labelLarge),
                    const SizedBox(height: AppSpacing.xs),
                    TextFormField(
                      controller: _purposeController,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
                        hintText: 'e.g. Monthly Service Charge - March',
                        prefixIcon: const Icon(Icons.description),
                      ),
                      validator: (value) => value == null || value.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Amount
                    Text('Amount (₦)', style: AppTypography.labelLarge),
                    const SizedBox(height: AppSpacing.xs),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
                        hintText: 'e.g. 50000',
                        prefixIcon: const Icon(Icons.payments),
                        prefixText: '₦ ',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Required';
                        final cleaned = value.replaceAll(',', '');
                        if (double.tryParse(cleaned) == null) return 'Enter a valid number';
                        if (double.parse(cleaned) <= 0) return 'Must be greater than 0';
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Due Date
                    Text('Due Date', style: AppTypography.labelLarge),
                    const SizedBox(height: AppSpacing.xs),
                    InkWell(
                      onTap: _selectDueDate,
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          border: Border.all(color: context.colorScheme.outline),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today),
                            const SizedBox(width: AppSpacing.sm),
                            Text(DateFormat('MMMM d, yyyy').format(_dueDate), style: AppTypography.bodyLarge),
                            const Spacer(),
                            Text('Change', style: TextStyle(color: AppColors.adminPrimary, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Submit Button
                    SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _submitInvoice,
                        icon: _isSubmitting
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.send),
                        label: Text(_isSubmitting ? 'Creating...' : 'Create Invoice'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.adminPrimary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
