import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';
import 'receipt_widget.dart';
import '../../../../core/utils/share_utils.dart';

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
      final amount = widget.invoice!['amount'];
      _amountController.text = (amount is num) ? amount.toDouble().toStringAsFixed(2) : amount.toString();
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
      if (widget.invoice == null) throw Exception('No invoice selected');

      await SupabaseService().recordOfflinePayment(
        paymentId: widget.invoice!['id'],
        amount: double.parse(_amountController.text),
        paymentMethod: _paymentMethod,
        reference: _referenceController.text.isNotEmpty ? _referenceController.text : null,
      );

      if (mounted) {
        // Prepare data for receipt
        final receiptData = {
          ...widget.invoice!,
          'amount': double.parse(_amountController.text),
          'payment_method': _paymentMethod,
          'reference': _referenceController.text.isNotEmpty ? _referenceController.text : 'N/A',
          'paid_date': DateTime.now().toIso8601String(),
        };

        // Close modal first
        Navigator.pop(context, true);

        // Show receipt dialog for immediate sharing
        showDialog(
          context: Navigator.of(context).context, // Use root context since modal is closed
          builder: (context) {
            final boundaryKey = GlobalKey();
            return AlertDialog(
              backgroundColor: Colors.transparent,
              contentPadding: EdgeInsets.zero,
              insetPadding: const EdgeInsets.symmetric(horizontal: 20),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RepaintBoundary(
                    key: boundaryKey,
                    child: ReceiptWidget(data: receiptData),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      FloatingActionButton.extended(
                        heroTag: 'close_receipt',
                        onPressed: () => Navigator.pop(context),
                        label: const Text('Close'),
                        icon: const Icon(Icons.close),
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                      ),
                      FloatingActionButton.extended(
                        heroTag: 'send_receipt_to_resident',
                        onPressed: () {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Receipt successfully sent to resident'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        },
                        label: const Text('Send Receipt'),
                        icon: const Icon(Icons.send),
                        backgroundColor: AppColors.adminPrimary,
                      ),
                      IconButton(
                        onPressed: () => ShareUtils.shareWidget(
                          boundaryKey,
                          title: 'Receipt_${receiptData['payment_number'] ?? receiptData['invoice_number']}',
                        ),
                        icon: const Icon(Icons.share),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.adminPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );

        ScaffoldMessenger.of(Navigator.of(context).context).showSnackBar(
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
                          widget.invoice!['invoice_number'] ?? 'N/A',
                          style: AppTypography.titleMedium.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          '${widget.invoice!['resident']?['full_name'] ?? 'Unknown'} • Unit ${widget.invoice!['resident']?['houses']?['house_number'] ?? 'N/A'}',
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
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
                  DateFormat('dd/MM/yyyy').format(DateTime.now()),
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
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
