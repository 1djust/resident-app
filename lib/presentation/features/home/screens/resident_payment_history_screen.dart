import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/cards/app_card.dart';
import '../../../../widgets/data_display/app_badge.dart';
import '../../../../core/services/supabase_service.dart';
import 'submit_payment_proof_screen.dart';
// import '../../admin/screens/invoice_detail_screen.dart';
import '../../admin/widgets/receipt_widget.dart';
import '../../../../core/utils/share_utils.dart';
import 'dart:math';

class ResidentPaymentHistoryScreen extends StatefulWidget {
  const ResidentPaymentHistoryScreen({super.key});

  @override
  State<ResidentPaymentHistoryScreen> createState() =>
      _ResidentPaymentHistoryScreenState();
}

class _ResidentPaymentHistoryScreenState
    extends State<ResidentPaymentHistoryScreen> {
  // List<Map<String, dynamic>> _myInvoices = [];
  Map<String, dynamic>? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await SupabaseService().getProfile();
    if (mounted) {
      setState(() {
        _profile = profile;
      });
    }
  }

  Future<void> _refreshData() async {
    // This method is now mostly for the RefreshIndicator to work, 
    // although the stream will update automatically.
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 1, // Changed from 2 to 1
      child: Scaffold(
        backgroundColor: context.theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: const Text('Payments & Receipts'),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _refreshData,
            ),
          ],
          bottom: const TabBar(
            tabs: [
              // Tab(icon: Icon(Icons.description), text: 'Invoices'),
              Tab(icon: Icon(Icons.receipt_long), text: 'My Payments'),
            ],
          ),
        ),
        body: StreamBuilder<List<Map<String, dynamic>>>(
          stream: SupabaseService().streamPaymentSubmissions(),
          builder: (context, submissionSnapshot) {
            return StreamBuilder<List<Map<String, dynamic>>>(
              stream: SupabaseService().streamReceipts(),
              builder: (context, receiptSnapshot) {
                if (submissionSnapshot.connectionState == ConnectionState.waiting ||
                    receiptSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final submissions = submissionSnapshot.data ?? [];
                final receipts = receiptSnapshot.data ?? [];

                return TabBarView(
                  children: [
                    _buildPaymentsTab(submissions, receipts),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildPaymentsTab(List<Map<String, dynamic>> submissions, List<Map<String, dynamic>> receipts) {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
// _buildBalanceHero(),
                  const SizedBox(height: AppSpacing.lg),
                  _buildQuickActions(),
                  const SizedBox(height: AppSpacing.xl),
                  if (submissions.any((s) => s['status'] == 'pending')) ...[
                    Text('Pending Verification', style: AppTypography.titleMedium),
                    const SizedBox(height: AppSpacing.md),
                    ...submissions
                        .where((s) => s['status'] == 'pending')
                        .map((s) => _buildSubmissionCard(s)),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  Text('Recent History', style: AppTypography.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            ),
          ),
          ..._buildHistorySliver(context, submissions, receipts),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
        ],
      ),
    );
  }

  List<Widget> _buildHistorySliver(
    BuildContext context,
    List<Map<String, dynamic>> submissions,
    List<Map<String, dynamic>> receipts,
  ) {
    final items = <Map<String, dynamic>>[
      ...receipts.map((r) {
        final submission = submissions.firstWhere(
          (s) => s['id'] == r['payment_id'],
          orElse: () => <String, dynamic>{},
        );
        return {
          'type': 'receipt',
          'data': {
            ...r,
            'payment_submissions': submission.isNotEmpty ? submission : null,
          },
        };
      }),
      ...submissions
          .where((s) => s['status'] == 'rejected')
          .map((s) => {'type': 'submission', 'data': s}),
      ...submissions
          .where((s) =>
              s['status'] == 'approved' &&
              !receipts.any((r) => r['payment_id'] == s['id']))
          .map((s) => {
                'type': 'receipt',
                'data': {
                  'generated_at': s['updated_at'] ?? s['created_at'],
                  'verification_code': s['invoice_number']
                          ?.toString()
                          .replaceAll('INV-', '') ??
                      s['id']
                          .toString()
                          .substring(
                              0, min(8, s['id'].toString().length))
                          .toUpperCase(),
                  'payment_submissions': s,
                },
              }),
    ];

    items.sort((a, b) {
      final dataA = a['data'] as Map<String, dynamic>;
      final dataB = b['data'] as Map<String, dynamic>;
      final dateA = DateTime.parse(
          a['type'] == 'receipt' ? dataA['generated_at'] : dataA['created_at']);
      final dateB = DateTime.parse(
          b['type'] == 'receipt' ? dataB['generated_at'] : dataB['created_at']);
      return dateB.compareTo(dateA);
    });

    if (items.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.receipt_long_outlined,
                    size: 48, color: context.colorScheme.outline),
                const SizedBox(height: AppSpacing.md),
                Text('No payment history found',
                    style: TextStyle(
                        color: context.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        ),
      ];
    }

    return [
      SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final item = items[index];
            if (item['type'] == 'receipt') {
              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: _buildReceiptCard(
                    item['data'] as Map<String, dynamic>),
              );
            } else {
              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: _buildSubmissionCard(
                    item['data'] as Map<String, dynamic>),
              );
            }
          },
          childCount: items.length,
        ),
      ),
    ];
  }

/*
  Widget _buildInvoicesTab() {
    if (_myInvoices.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.description_outlined, size: 64, color: context.colorScheme.outline),
            const SizedBox(height: AppSpacing.md),
            Text('No invoices yet', style: AppTypography.titleMedium.copyWith(color: context.colorScheme.onSurfaceVariant)),
            const SizedBox(height: AppSpacing.xs),
            Text('Your bills will appear here', style: AppTypography.bodySmall.copyWith(color: context.colorScheme.outline)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshData,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: _myInvoices.length,
        itemBuilder: (context, index) => _buildInvoiceCard(_myInvoices[index]),
      ),
    );
  }
*/

/*
  Widget _buildInvoiceCard(Map<String, dynamic> invoice) {
    final status = invoice['status'] as String;
    final amount = (invoice['amount'] as num).toDouble();
    final purpose = invoice['purpose'] ?? 'Invoice';
    final dueDate = invoice['due_date'] ?? '';
    final isPaid = status == 'paid';
    final isOverdue = status == 'overdue';

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => InvoiceDetailScreen(
                invoiceId: invoice['id'],
                initialData: invoice,
              ),
            ),
          ).then((_) => _refreshData());
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                   Expanded(
                    child: Text(purpose, style: AppTypography.titleSmall.copyWith(fontWeight: FontWeight.bold)),
                  ),
                  AppBadge(
                    text: status.toUpperCase(),
                    variant: isPaid ? AppBadgeVariant.success : (isOverdue ? AppBadgeVariant.error : AppBadgeVariant.warning),
                    isSmall: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Icon(Icons.calendar_today, size: 14, color: context.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(
                    'Due: $dueDate',
                    style: AppTypography.bodySmall.copyWith(
                      color: isOverdue ? AppColors.error : context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '₦${NumberFormat('#,###').format(amount)}',
                    style: AppTypography.titleMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isPaid ? AppColors.success : AppColors.primary700,
                    ),
                  ),
                ],
              ),
              if (!isPaid) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Icon(Icons.touch_app, size: 14, color: AppColors.primary500),
                    const SizedBox(width: 4),
                    Text(
                      'Tap to pay',
                      style: AppTypography.labelSmall.copyWith(color: AppColors.primary500, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
              if (isPaid && invoice['paid_date'] != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    const Icon(Icons.check_circle, size: 14, color: AppColors.success),
                    const SizedBox(width: 4),
                    Text(
                      'Paid on ${invoice['paid_date']}',
                      style: AppTypography.labelSmall.copyWith(color: AppColors.success),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
*/

/*
  Widget _buildBalanceHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary700, AppColors.primary500],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary500.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Outstanding Balance',
            style: AppTypography.labelMedium.copyWith(color: Colors.white.withValues(alpha: 0.8)),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '₦${NumberFormat('#,###.00').format(_outstandingBalance)}',
            style: AppTypography.headlineMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.calendar_today, size: 14, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  'Next Due: April 1, 2026',
                  style: AppTypography.labelSmall.copyWith(color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
*/

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: AppCard(
            onTap: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SubmitPaymentProofScreen()),
              );
              if (result == true) _refreshData();
            },
            backgroundColor: context.theme.cardColor,
            child: Column(
              children: [
                Icon(Icons.file_upload_outlined, color: AppColors.primary500),
                const SizedBox(height: 8),
                Text('Submit Proof', style: AppTypography.labelMedium),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: AppCard(
            onTap: () {
              // Future: Link to support
            },
            backgroundColor: context.theme.cardColor,
            child: Column(
              children: [
                Icon(Icons.help_outline, color: context.colorScheme.onSurfaceVariant),
                const SizedBox(height: 8),
                Text('Get Help', style: AppTypography.labelMedium),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubmissionCard(Map<String, dynamic> submission) {
    final status = submission['status'] as String;
    final amount = (submission['amount'] as num).toDouble();
    final date = DateTime.parse(submission['created_at']);
    final purpose = submission['purpose'] ?? 'General Payment';

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ListTile(
        isThreeLine: true,
        onTap: () {
          if (status == 'rejected') {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('This payment was rejected: ${submission['rejection_reason'] ?? "N/A"}')),
            );
            return;
          }
          if (status == 'pending') {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('This payment is currently pending admin verification.')),
            );
            return;
          }

          final receiptData = {
            ...submission,
            'resident': _profile,
            'paid_date': date.toIso8601String(),
            'invoice_number': submission['invoice_number'] ?? 'PENDING',
          };
          _showReceiptDialog(context, receiptData, isClickable: false);
        },
        title: Text(purpose, style: AppTypography.titleSmall),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(DateFormat('MMM d, yyyy • h:mm a').format(date), style: AppTypography.bodySmall),
            if (status == 'rejected') ...[
              const SizedBox(height: 4),
              Text(
                'Reason: ${submission['rejection_reason'] ?? "N/A"}',
                style: AppTypography.bodySmall.copyWith(color: AppColors.error),
              ),
            ],
          ],
        ),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '₦${NumberFormat('#,###').format(amount)}',
              style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            AppBadge(
              text: status.toUpperCase(),
              variant: status == 'pending' ? AppBadgeVariant.warning : AppBadgeVariant.error,
              isSmall: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptCard(Map<String, dynamic> receipt) {
    final submission = receipt['payment_submissions'];
    final amount = submission != null ? (submission['amount'] as num).toDouble() : 0.0;
    final date = DateTime.parse(receipt['generated_at']);
    final code = receipt['verification_code'] ?? 'N/A';
    final purpose = submission != null ? submission['purpose'] : 'Verified Payment';

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ListTile(
        isThreeLine: true,
        onTap: () {
          final verificationCode = receipt['verification_code'] ?? 'N/A';
          final receiptData = {
            ...Map<String, dynamic>.from(receipt),
            ...Map<String, dynamic>.from(submission),
            'resident': _profile,
            'paid_date': date.toIso8601String(),
            'invoice_number': submission['invoice_number'] ?? 'REC-$verificationCode',
          };
          _showReceiptDialog(context, receiptData);
        },
        contentPadding: const EdgeInsets.all(AppSpacing.md),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_circle, color: AppColors.success, size: 24),
        ),
        title: Text(purpose, style: AppTypography.titleSmall),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(DateFormat('MMM d, yyyy').format(date), style: AppTypography.bodySmall),
            Text('Ref: $code', style: AppTypography.labelSmall.copyWith(color: AppColors.primary500)),
          ],
        ),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '₦${NumberFormat('#,###').format(amount)}',
              style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold, color: AppColors.success),
            ),
            const SizedBox(height: 4),
            InkWell(
              onTap: () {
                Map<String, dynamic> receiptData = {
                  ...Map<String, dynamic>.from(receipt),
                  ...Map<String, dynamic>.from(submission),
                  'paid_date': date.toIso8601String(),
                  'invoice_number': submission['invoice_number'] ?? 'REC-$code',
                };
                _showReceiptDialog(context, receiptData);
              },
              borderRadius: BorderRadius.circular(16),
              child: const Padding(
                padding: EdgeInsets.all(4.0),
                child: Icon(Icons.download_rounded, color: AppColors.primary500, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showReceiptDialog(BuildContext context, Map<String, dynamic> data, {bool isClickable = true}) {
    showDialog(
      context: context,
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
                child: ReceiptWidget(data: data),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  FloatingActionButton.extended(
                    heroTag: 'close_receipt_${data['id']}',
                    onPressed: () => Navigator.pop(context),
                    label: const Text('Close'),
                    icon: const Icon(Icons.close),
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                  ),
                  if (isClickable)
                    FloatingActionButton.extended(
                      heroTag: 'download_receipt_${data['id']}',
                      onPressed: () => ShareUtils.shareWidget(
                        boundaryKey,
                        title: 'Receipt_${data['invoice_number']}',
                      ),
                      label: const Text('Download'),
                      icon: const Icon(Icons.download),
                      backgroundColor: AppColors.primary500,
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
