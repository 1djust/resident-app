import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/buttons/app_button.dart';
import '../../../../widgets/inputs/app_text_field.dart';
import '../../../../widgets/cards/app_card.dart';
import '../../../../widgets/data_display/app_badge.dart';
import '../../../../core/services/supabase_service.dart';

class VisitorsScreen extends StatefulWidget {
  const VisitorsScreen({super.key});

  @override
  State<VisitorsScreen> createState() => _VisitorsScreenState();
}

class _VisitorsScreenState extends State<VisitorsScreen> {
  int _selectedSegment = 0; // 0: Pre-approve, 1: Active, 2: History
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _purposeController = TextEditingController();
  bool _isLoading = false;

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _purposeController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _submitVisitor() async {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter visitor name')),
      );
      return;
    }
    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select date and time')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await SupabaseService().createVisitor({
        'name': _nameController.text,
        'phone': _phoneController.text,
        'purpose': _purposeController.text,
        'arrival_date': _selectedDate!.toIso8601String().split('T')[0],
        'arrival_time': _selectedTime!.format(context),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Visitor pass generated!')),
        );
        _clearForm();
        setState(() => _selectedSegment = 1); // Switch to Active tab
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _clearForm() {
    _nameController.clear();
    _phoneController.clear();
    _purposeController.clear();
    setState(() {
      _selectedDate = null;
      _selectedTime = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Visitors'), centerTitle: true),
      body: Column(
        children: [
          _buildSegmentedControl(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: _buildContent(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentedControl() {
    return Container(
      margin: const EdgeInsets.all(AppSpacing.lg),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          _buildSegmentItem('Pre-approve', 0),
          _buildSegmentItem('Active', 1),
          _buildSegmentItem('History', 2),
        ],
      ),
    );
  }

  Widget _buildSegmentItem(String text, int index) {
    final isSelected = _selectedSegment == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedSegment = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary600 : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: AppTypography.labelMedium.copyWith(
              color: isSelected ? Colors.white : AppColors.primary600,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    switch (_selectedSegment) {
      case 0:
        return _buildPreApproveForm();
      case 1:
        return _buildActiveVisitors();
      default:
        return _buildHistory();
    }
  }

  Widget _buildPreApproveForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: 'Visitor Name',
          hint: 'Enter full name',
          controller: _nameController,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Phone Number',
          hint: 'e.g. 08012345678',
          keyboardType: TextInputType.phone,
          controller: _phoneController,
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: _pickDate,
                child: AbsorbPointer(
                  child: AppTextField(
                    label: 'Date',
                    hint: _selectedDate == null
                        ? 'Select Date'
                        : _selectedDate!.toIso8601String().split('T')[0],
                    suffixIcon: const Icon(Icons.calendar_today_rounded),
                    // enabled: false, // Removed to allow tap detection on GestureDetector
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: GestureDetector(
                onTap: _pickTime,
                child: AbsorbPointer(
                  child: AppTextField(
                    label: 'Time',
                    hint: _selectedTime == null
                        ? 'Select Time'
                        : _selectedTime!.format(context),
                    suffixIcon: const Icon(Icons.access_time_rounded),
                    // enabled: false,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: 'Purpose',
          hint: 'Personal, Delivery, etc.',
          suffixIcon: Icon(Icons.arrow_drop_down),
          controller: _purposeController,
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Add to frequent visitors', style: AppTypography.bodyMedium),
            Switch(
              value: false,
              onChanged: (val) {},
              activeThumbColor: AppColors.primary600,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        AppButton(
          text: _isLoading ? 'Generating...' : 'Generate Pass',
          onPressed: _isLoading ? null : _submitVisitor,
          isFullWidth: true,
        ),
      ],
    );
  }

  Widget _buildActiveVisitors() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: SupabaseService().streamVisitors(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        final allVisitors = snapshot.data ?? [];
        final visitors =
            allVisitors.where((v) => v['status'] == 'pre_approved').toList();

        if (visitors.isEmpty) {
          return const Center(child: Text('No active visitors'));
        }
        return Column(
          children: visitors
              .map(
                (v) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: _buildVisitorCard(
                    name: v['name'] ?? 'Unknown',
                    status: 'Expected: ${v['arrival_date']}',
                    badgeVariant: AppBadgeVariant.info,
                    badgeText: 'Expected',
                    accessCode: v['access_code'],
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _buildHistory() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: SupabaseService().streamVisitors(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        final allVisitors = snapshot.data ?? [];
        final visitors =
            allVisitors.where((v) => v['status'] != 'pre_approved').toList();

        if (visitors.isEmpty) {
          return const Center(child: Text('No history'));
        }
        return Column(
          children: visitors
              .map(
                (v) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: _buildVisitorCard(
                    name: v['name'] ?? 'Unknown',
                    status: 'Visited: ${v['arrival_date']}',
                    badgeVariant: AppBadgeVariant.neutral,
                    badgeText: v['status'] == 'checked_in'
                        ? 'Checked In'
                        : 'Completed',
                    showAction: v['status'] == 'completed' ||
                        v['status'] == 'checked_out',
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }

  Widget _buildVisitorCard({
    required String name,
    required String status,
    required AppBadgeVariant badgeVariant,
    required String badgeText,
    String? accessCode,
    bool showAction = false,
  }) {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary100,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                name[0],
                style: AppTypography.titleLarge.copyWith(
                  color: AppColors.primary700,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(name, style: AppTypography.titleMedium),
                    AppBadge(
                      text: badgeText,
                      variant: badgeVariant,
                      isSmall: true,
                    ),
                  ],
                ),
                if (accessCode != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary100,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppColors.primary200),
                    ),
                    child: Text(
                      'Code: $accessCode',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.primary700,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                Text(
                  status,
                  style: AppTypography.bodySmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (showAction) ...[
                  const SizedBox(height: AppSpacing.sm),
                  GestureDetector(
                    onTap: () {},
                    child: Text(
                      'Pre-approve again',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.primary600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
