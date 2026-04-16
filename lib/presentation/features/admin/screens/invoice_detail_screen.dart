import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:just_in/core/theme/theme_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../widgets/loading/skeleton_loader.dart';
import '../widgets/payment_recording_modal.dart';
// import '../../home/screens/submit_payment_proof_screen.dart';
import '../widgets/receipt_widget.dart';
import '../../../../core/utils/share_utils.dart';

class InvoiceDetailScreen extends StatefulWidget {
  final String paymentId;
  final Map<String, dynamic>? initialData;

  const InvoiceDetailScreen({
    super.key,
    required this.paymentId,
    this.initialData,
  });

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _invoice;

  @override
  void initState() {
    super.initState();
    _invoice = widget.initialData;
    _loadInvoiceDetails();
  }

  Future<void> _loadInvoiceDetails() async {
    setState(() => _isLoading = true);
    try {
      // getInvoice commented out - invoice features disabled
      // final data = await SupabaseService().getInvoice(widget.paymentId);
      final data = widget.initialData;
      if (mounted) {
        setState(() {
          _invoice = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _invoice == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Invoice Details')),
        body: const SkeletonListScreen(cardCount: 2, statCount: 0),
      );
    }

    if (_invoice == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Invoice Details')),
        body: const Center(child: Text('Payment not found')),
      );
    }

    final status = _invoice!['status'] as String;
    final isPaid = status == 'paid';
    final isOverdue = status == 'overdue';
    final amount = (_invoice!['amount'] as num).toDouble();
    final resident = _invoice!['resident'];
    final residentName = resident?['full_name'] ?? 'Unknown';
    
    // Check if current user is admin
    final currentUserRole = SupabaseService().client.auth.currentUser?.userMetadata?['role'];
    final isAdmin = currentUserRole == 'admin' || currentUserRole == 'estate_manager';

    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(_invoice!['invoice_number'] ?? _invoice!['payment_number'] ?? 'Payment'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              // TODO: Share PDF
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadInvoiceDetails,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Status Badge & Title
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _invoice!['purpose'] ?? 'Payment Detail',
                    style: AppTypography.headlineSmall.copyWith(fontWeight: FontWeight.bold),
                  ),
                  _buildStatusBadge(status),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Amount Card (Premium Gradient)
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.adminPrimary, Color(0xFF4A90E2)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.adminPrimary.withValues(alpha: 0.2),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      'TOTAL AMOUNT',
                      style: AppTypography.labelMedium.copyWith(
                        color: Colors.white.withValues(alpha: 0.8),
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '₦${NumberFormat('#,###.00').format(amount)}',
                      style: AppTypography.displaySmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.xl),

              // Info Grid
              _buildSectionTitle('Payment Info'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    children: [
                      _buildInfoRow('Payment Date', _formatDate(_invoice!['created_at'])),
                      const Divider(),
                      _buildInfoRow('Due Date', _formatDate(_invoice!['due_date']), 
                        valueColor: isOverdue && !isPaid ? AppColors.error : null),
                      if (isPaid) ...[
                        const Divider(),
                        _buildInfoRow('Paid Date', _formatDate(_invoice!['paid_date']), 
                          valueColor: AppColors.success),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.xl),

              // Resident Info
              _buildSectionTitle('Resident Info'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    children: [
                      _buildInfoRow('Name', residentName),
                      const Divider(),
                      _buildInfoRow('Address', _getFormattedAddress(resident)),
                      if (resident?['email'] != null) ...[
                        const Divider(),
                        _buildInfoRow('Email', resident!['email']),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.xl),

              // Actions
              if (!isPaid) ...[
                if (isAdmin) 
                  ElevatedButton.icon(
                    onPressed: () => _showPaymentModal(),
                    icon: const Icon(Icons.payment),
                    label: const Text('Record Offline Payment'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  )
                else
                  /*
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SubmitPaymentProofScreen(
                            invoiceId: widget.invoiceId,
                            prefillPurpose: _invoice!['purpose'],
                            prefillAmount: amount,
                          ),
                        ),
                      ).then((_) => _loadInvoiceDetails());
                    },
                    icon: const Icon(Icons.account_balance_wallet),
                    label: const Text('Submit Payment Proof'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary500,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  */
                  const SizedBox.shrink(),
              ] else ...[
                OutlinedButton.icon(
                  onPressed: () => _shareReceipt(),
                  icon: const Icon(Icons.download),
                  label: const Text('Download Receipt'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
              
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.sm),
      child: Text(
        title,
        style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTypography.bodyMedium.copyWith(color: context.colorScheme.onSurfaceVariant)),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: valueColor ?? context.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    switch (status) {
      case 'paid': color = AppColors.success; break;
      case 'pending': color = AppColors.warning; break;
      case 'overdue': color = AppColors.error; break;
      default: color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        status.toUpperCase(),
        style: AppTypography.labelSmall.copyWith(color: color, fontWeight: FontWeight.bold),
      ),
    );
  }

  String _getFormattedAddress(Map<String, dynamic>? resident) {
    if (resident == null || resident['houses'] == null) return 'N/A';
    final house = resident['houses'];
    final houseNumber = house['house_number'] ?? '';
    final street = house['streets'];
    final streetName = street != null ? '${street['name']} ${street['type']}' : '';
    return 'Unit $houseNumber, $streetName';
  }

  String _formatDate(dynamic date) {
    if (date == null) return 'N/A';
    try {
      final dateTime = date is String ? DateTime.parse(date) : date as DateTime;
      return DateFormat('MMM dd, yyyy').format(dateTime);
    } catch (_) {
      return date.toString();
    }
  }

  Future<void> _showPaymentModal() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PaymentRecordingModal(invoice: _invoice),
    );

    if (result == true) {
      _loadInvoiceDetails();
    }
  }

  Future<void> _shareReceipt() async {
    if (_invoice == null) return;
    
    final boundaryKey = GlobalKey();
    
    // We need to show the widget in the tree to capture it
    // Using a dialog for verification before sharing is a good UX
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.transparent,
        contentPadding: EdgeInsets.zero,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RepaintBoundary(
              key: boundaryKey,
              child: ReceiptWidget(data: _invoice!),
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
                  heroTag: 'share_receipt',
                  onPressed: () => ShareUtils.shareWidget(
                    boundaryKey,
                    title: 'Receipt_${_invoice!['payment_number'] ?? _invoice!['invoice_number']}',
                  ),
                  label: const Text('Share Receipt'),
                  icon: const Icon(Icons.share),
                  backgroundColor: AppColors.adminPrimary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
