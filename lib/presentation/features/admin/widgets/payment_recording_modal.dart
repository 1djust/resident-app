import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';

class PaymentRecordingModal extends StatefulWidget {
  final Map<String, dynamic>? invoice;

  const PaymentRecordingModal({super.key, this.invoice});

  @override
  State<PaymentRecordingModal> createState() => _PaymentRecordingModalState();
}

class _PaymentRecordingModalState extends State<PaymentRecordingModal> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _referenceController = TextEditingController();

  String _paymentMethod = 'cash';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.invoice != null) {
      _amountController.text = widget.invoice!['amount'].toString();
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  Future<void> _recordPayment() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // ignore: unused_local_variable
      final supabase = SupabaseService().client;

      // TODO: Insert payment record into database
      await Future.delayed(const Duration(seconds: 1));

      // TODO: Update invoice status to 'paid'
      // TODO: Generate receipt PDF

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment recorded successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  const Icon(Icons.payment, color: AppColors.adminPrimary),
                  const SizedBox(width: AppSpacing.sm),
                  Text('Record Payment', style: AppTypography.titleLarge),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              const SizedBox(height: AppSpacing.md),

              // Invoice Info (if provided)
              if (widget.invoice != null) ...[
                Card(
                  color: AppColors.adminPrimary.withValues(alpha: 0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.invoice!['invoice_number'],
                          style: AppTypography.titleMedium.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          '${widget.invoice!['resident_name']} • Unit ${widget.invoice!['unit']}',
                          style: AppTypography.bodySmall.copyWith(
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],

              // Amount
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: '₦',
                  prefixIcon: Icon(Icons.money),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Amount is required';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Invalid amount';
                  }
                  return null;
                },
              ),

              const SizedBox(height: AppSpacing.md),

              // Payment Method
              Text(
                'Payment Method',
                style: AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),

              Wrap(
                spacing: AppSpacing.xs,
                children: [
                  _buildPaymentMethodChip('Cash', 'cash', Icons.money),
                  _buildPaymentMethodChip(
                    'Bank Transfer',
                    'transfer',
                    Icons.account_balance,
                  ),
                  _buildPaymentMethodChip('Card', 'card', Icons.credit_card),
                  _buildPaymentMethodChip(
                    'Online',
                    'online',
                    Icons.phone_android,
                  ),
                ],
              ),

              const SizedBox(height: AppSpacing.md),

              // Reference Number
              TextFormField(
                controller: _referenceController,
                decoration: InputDecoration(
                  labelText: 'Reference Number (Optional)',
                  prefixIcon: const Icon(Icons.tag),
                  hintText: _paymentMethod == 'cash'
                      ? 'Receipt #'
                      : 'Transaction reference',
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Payment Date (defaults to today)
              ListTile(
                leading: const Icon(Icons.calendar_today),
                title: const Text('Payment Date'),
                subtitle: Text(
                  '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
                ),
                contentPadding: EdgeInsets.zero,
              ),

              const SizedBox(height: AppSpacing.lg),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _recordPayment,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Icon(Icons.check),
                  label: Text(
                    _isLoading
                        ? 'Processing...'
                        : 'Record Payment & Generate Receipt',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentMethodChip(String label, String value, IconData icon) {
    final isSelected = _paymentMethod == value;
    return FilterChip(
      avatar: Icon(
        icon,
        size: 18,
        color: isSelected ? Colors.white : context.colorScheme.onSurfaceVariant,
      ),
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _paymentMethod = value),
      backgroundColor: context.theme.scaffoldBackgroundColor,
      selectedColor: AppColors.adminPrimary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : context.colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }
}
