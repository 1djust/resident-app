import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/cards/app_card.dart';
import '../../../../widgets/buttons/app_button.dart';
import '../../../../core/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/receipt_widget.dart';
import '../../../../core/utils/share_utils.dart';

class PaymentVerificationScreen extends StatefulWidget {
  const PaymentVerificationScreen({super.key});

  @override
  State<PaymentVerificationScreen> createState() => _PaymentVerificationScreenState();
}

class _PaymentVerificationScreenState extends State<PaymentVerificationScreen> {
  bool _isLoading = true;
  bool _isLoadingHistory = true;
  List<Map<String, dynamic>> _pendingSubmissions = [];
  List<Map<String, dynamic>> _historySubmissions = [];
  RealtimeChannel? _subscription;

  // --- Filter state ---
  String? _statusFilter; // null = All, 'approved', 'rejected'
  DateTime? _startDate;
  DateTime? _endDate;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  List<Map<String, dynamic>> get _filteredHistory {
    if (_searchQuery.isEmpty) return _historySubmissions;

    final q = _searchQuery.toLowerCase();
    return _historySubmissions.where((s) {
      final id = (s['id'] as String?)?.toLowerCase() ?? '';
      final residentName = (s['resident']?['full_name'] as String?)?.toLowerCase() ?? '';
      final purpose = (s['purpose'] as String?)?.toLowerCase() ?? '';
      return id.startsWith(q) || residentName.contains(q) || purpose.contains(q);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _fetchPendingSubmissions();
    _fetchHistorySubmissions();
    _setupRealtimeSubscription();
  }

  void _setupRealtimeSubscription() {
    _subscription = SupabaseService().client.channel('public:payment_submissions')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'payment_submissions',
        callback: (payload) {
          debugPrint('Realtime payment submission change: ${payload.eventType}');
          _fetchPendingSubmissions();
          _fetchHistorySubmissions();
        },
      )
      .subscribe();
  }

  @override
  void dispose() {
    _subscription?.unsubscribe();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchPendingSubmissions() async {
    setState(() => _isLoading = true);
    try {
      final response = await SupabaseService().getAllPendingSubmissions();
      setState(() {
        _pendingSubmissions = response;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching pending payments: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchHistorySubmissions() async {
    setState(() => _isLoadingHistory = true);
    try {
      final response = await SupabaseService().getFilteredPaymentHistory(
        statusFilter: _statusFilter,
        startDate: _startDate,
        endDate: _endDate,
      );
      setState(() {
        _historySubmissions = response;
        _isLoadingHistory = false;
      });
    } catch (e) {
      debugPrint('Error fetching history payments: $e');
      if (mounted) setState(() => _isLoadingHistory = false);
    }
  }

  void _onStatusFilterChanged(String? filter) {
    setState(() => _statusFilter = filter);
    _fetchHistorySubmissions();
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: now,
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : DateTimeRange(start: now.subtract(const Duration(days: 30)), end: now),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: AppColors.adminPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
      _fetchHistorySubmissions();
    }
  }

  void _clearDateRange() {
    setState(() {
      _startDate = null;
      _endDate = null;
    });
    _fetchHistorySubmissions();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Payment Verification'),
          centerTitle: true,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Pending'),
              Tab(text: 'History'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Pending
            RefreshIndicator(
              onRefresh: () async {
                await _fetchPendingSubmissions();
                await _fetchHistorySubmissions();
              },
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _pendingSubmissions.isEmpty
                      ? _buildEmptyState('No pending payments to verify.')
                      : ListView.builder(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          itemCount: _pendingSubmissions.length,
                          itemBuilder: (context, index) {
                            return _buildSubmissionItem(_pendingSubmissions[index], isHistory: false);
                          },
                        ),
            ),
            // Tab 2: History with filters
            RefreshIndicator(
              onRefresh: () async {
                await _fetchPendingSubmissions();
                await _fetchHistorySubmissions();
              },
              child: Column(
                children: [
                  // --- Filter controls ---
                  _buildFilterBar(),
                  // --- Results ---
                  Expanded(
                    child: _isLoadingHistory
                        ? const Center(child: CircularProgressIndicator())
                        : _filteredHistory.isEmpty
                            ? _buildEmptyState('No matching payments found.')
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                                itemCount: _filteredHistory.length + 1, // +1 for count header
                                itemBuilder: (context, index) {
                                  if (index == 0) {
                                    return Padding(
                                      padding: const EdgeInsets.only(
                                        left: AppSpacing.sm,
                                        top: AppSpacing.xxs,
                                        bottom: AppSpacing.xxs,
                                      ),
                                      child: Text(
                                        'Showing ${_filteredHistory.length} result${_filteredHistory.length == 1 ? '' : 's'}',
                                        style: AppTypography.labelSmall.copyWith(
                                          color: AppColors.textTertiary,
                                        ),
                                      ),
                                    );
                                  }
                                  return _buildSubmissionItem(
                                    _filteredHistory[index - 1],
                                    isHistory: true,
                                  );
                                },
                              ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterBar() {
    final dateFormat = DateFormat('MMM d');

    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.xs, AppSpacing.sm, 0),
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search bar
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search by ID, name, or purpose...',
              hintStyle: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              filled: true,
              fillColor: AppColors.surfaceVariant,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (value) => setState(() => _searchQuery = value.trim()),
          ),
          const SizedBox(height: AppSpacing.xs),

          // Chips row + date range
          Row(
            children: [
              // Status chips
              _buildStatusChip('All', null),
              const SizedBox(width: AppSpacing.xxs),
              _buildStatusChip('Approved', 'approved'),
              const SizedBox(width: AppSpacing.xxs),
              _buildStatusChip('Rejected', 'rejected'),

              const Spacer(),

              // Date range button
              if (_startDate != null && _endDate != null)
                GestureDetector(
                  onTap: _clearDateRange,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.adminPrimary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${dateFormat.format(_startDate!)} – ${dateFormat.format(_endDate!)}',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.adminPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.close, size: 14, color: AppColors.adminPrimary),
                      ],
                    ),
                  ),
                )
              else
                IconButton(
                  icon: const Icon(Icons.date_range, size: 20),
                  tooltip: 'Filter by date range',
                  onPressed: _pickDateRange,
                  visualDensity: VisualDensity.compact,
                  color: AppColors.textSecondary,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String label, String? filterValue) {
    final isSelected = _statusFilter == filterValue;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => _onStatusFilterChanged(filterValue),
      selectedColor: AppColors.adminPrimary.withValues(alpha: 0.15),
      labelStyle: AppTypography.labelSmall.copyWith(
        color: isSelected ? AppColors.adminPrimary : AppColors.textSecondary,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.adminPrimary : AppColors.outline,
      ),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }

  Widget _buildEmptyState(String message) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.5,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, size: 64, color: AppColors.success.withValues(alpha: 0.5)),
            const SizedBox(height: AppSpacing.md),
            Text('All caught up!', style: AppTypography.titleMedium),
            Text(message, style: AppTypography.bodyMedium),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmissionItem(Map<String, dynamic> submission, {required bool isHistory}) {
    final resident = submission['resident'];
    final residentName = resident != null ? resident['full_name'] : 'Unknown Resident';
    final amount = (submission['amount'] as num).toDouble();
    final date = DateTime.parse(submission['created_at']);
    
    // Attempt to get receipt code if it's history
    String? receiptCode;
    if (isHistory && submission['receipts'] != null) {
      final receipts = submission['receipts'];
      if (receipts is List && receipts.isNotEmpty) {
        receiptCode = receipts[0]['verification_code'];
      } else if (receipts is Map) {
         receiptCode = receipts['verification_code'];
      }
    }

    // Payment ID (first 6 chars of UUID)
    final paymentId = (submission['id'] as String).substring(0, 6).toUpperCase();

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      onTap: isHistory 
          ? () {
             if (submission['status'] == 'rejected') {
               ScaffoldMessenger.of(context).showSnackBar(
                 SnackBar(content: Text('This payment was rejected: ${submission['rejection_reason'] ?? "N/A"}')),
               );
               return;
             }
             if (receiptCode != null) {
               final receiptData = {
                 ...submission,
                 'paid_date': submission['approved_at'] ?? submission['created_at'],
                 'invoice_number': submission['invoice_number'] ?? 'REC-${submission['id'].toString().substring(0, 8)}',
               };
               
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
                               heroTag: 'share_receipt',
                               onPressed: () => ShareUtils.shareWidget(
                                 boundaryKey,
                                 title: 'Receipt_${receiptData['invoice_number']}',
                               ),
                               label: const Text('Share Receipt'),
                               icon: const Icon(Icons.share),
                               backgroundColor: AppColors.adminPrimary,
                             ),
                           ],
                         ),
                       ],
                     ),
                   );
                 }
               );
             }
            }
          : () => _showVerificationDetails(submission),
      child: ListTile(
        title: Text(residentName, style: AppTypography.titleMedium),
        subtitle: Text(
          '${submission['purpose']}\n${DateFormat('MMM d, h:mm a').format(date)}',
          style: AppTypography.bodySmall,
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
             Text(
              '₦${NumberFormat('#,###').format(amount)}',
              style: AppTypography.titleSmall.copyWith(
                fontWeight: FontWeight.bold,
                color: isHistory 
                    ? (submission['status'] == 'rejected' ? AppColors.error : AppColors.success) 
                    : null,
              ),
            ),
            if (!isHistory) const Icon(Icons.chevron_right, size: 20),
            if (isHistory && submission['status'] == 'rejected')
              const Text('REJECTED', style: TextStyle(fontSize: 10, color: AppColors.error, fontWeight: FontWeight.bold)),
            if (isHistory && receiptCode != null && submission['status'] != 'rejected') 
              Text('Receipt: $receiptCode', style: const TextStyle(fontSize: 10, color: Colors.grey)),
            if (isHistory)
              Text('ID: $paymentId', style: TextStyle(fontSize: 9, color: AppColors.textTertiary)),
          ],
        ),
      ),
    );
  }

  void _showVerificationDetails(Map<String, dynamic> submission) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _VerificationDetailSheet(
        submission: submission,
        onProcessed: _fetchPendingSubmissions,
      ),
    );
  }
}

class _VerificationDetailSheet extends StatefulWidget {
  final Map<String, dynamic> submission;
  final VoidCallback onProcessed;

  const _VerificationDetailSheet({
    required this.submission,
    required this.onProcessed,
  });

  @override
  State<_VerificationDetailSheet> createState() => _VerificationDetailSheetState();
}

class _VerificationDetailSheetState extends State<_VerificationDetailSheet> {
  bool _isProcessing = false;
  final _rejectionController = TextEditingController();

  Future<void> _approve() async {
    setState(() => _isProcessing = true);
    
    final submissionId = widget.submission['id'];
    final onProcessed = widget.onProcessed;
    
    if (mounted) {
      Navigator.pop(context);
    }
    
    try {
      debugPrint('[UI-APPROVE] Starting approval for: $submissionId');
      await SupabaseService().approvePayment(submissionId);
      debugPrint('[UI-APPROVE] Approval succeeded!');
      onProcessed();
    } catch (e) {
      debugPrint('[UI-APPROVE] ERROR: $e');
    }
  }

  Future<void> _reject() async {
    if (_rejectionController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a reason for rejection')),
      );
      return;
    }

    setState(() => _isProcessing = true);
    try {
      await SupabaseService().rejectPayment(
        widget.submission['id'],
        _rejectionController.text.trim(),
      );
      if (mounted) {
        Navigator.pop(context);
        widget.onProcessed();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment submission rejected.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error rejecting payment: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final resident = widget.submission['resident'];
    final amount = (widget.submission['amount'] as num).toDouble();

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Verify Payment', style: AppTypography.headlineSmall),
            const SizedBox(height: AppSpacing.md),
            
            _buildInfoRow('Resident', resident != null ? resident['full_name'] : 'N/A'),
            _buildInfoRow('Amount', '₦${NumberFormat('#,###').format(amount)}'),
            _buildInfoRow('Purpose', widget.submission['purpose'] ?? 'N/A'),
            _buildInfoRow('Address', widget.submission['house_address'] ?? 'N/A'),
            
            const SizedBox(height: AppSpacing.lg),
            Text('Proof of Payment', style: AppTypography.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            AppCard(
              padding: EdgeInsets.zero,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: GestureDetector(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => Dialog(
                        backgroundColor: Colors.transparent,
                        insetPadding: const EdgeInsets.all(AppSpacing.sm),
                        child: Stack(
                          alignment: Alignment.topRight,
                          children: [
                            InteractiveViewer(
                              panEnabled: true,
                              boundaryMargin: const EdgeInsets.all(20),
                              minScale: 0.5,
                              maxScale: 4,
                              child: Image.network(
                                widget.submission['proof_url'],
                                fit: BoxFit.contain,
                                width: double.infinity,
                                height: double.infinity,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.white, size: 30),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  child: Image.network(
                    widget.submission['proof_url'],
                    height: 250,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const SizedBox(height: 250, child: Center(child: CircularProgressIndicator()));
                    },
                    errorBuilder: (context, error, stackTrace) => const SizedBox(
                      height: 250,
                      child: Center(child: Icon(Icons.broken_image, size: 48, color: Colors.grey)),
                    ),
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: AppSpacing.xl),
            TextField(
              controller: _rejectionController,
              decoration: const InputDecoration(
                labelText: 'Rejection Reason (if rejecting)',
                hintText: 'e.g. Image blurry, amount mismatch...',
              ),
              maxLines: 2,
            ),
            
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    text: 'Reject',
                    variant: AppButtonVariant.outline,
                    onPressed: _isProcessing ? null : _reject,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppButton(
                    text: 'Approve',
                    isLoading: _isProcessing,
                    onPressed: _isProcessing ? null : _approve,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTypography.bodyMedium.copyWith(color: Colors.grey[600])),
          Text(value, style: AppTypography.titleSmall),
        ],
      ),
    );
  }
}
