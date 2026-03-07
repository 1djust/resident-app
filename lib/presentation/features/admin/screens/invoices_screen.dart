import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/loading/skeleton_loader.dart';
import '../../../../widgets/feedback/empty_state.dart';
import '../widgets/payment_recording_modal.dart';

class InvoicesScreen extends StatefulWidget {
  const InvoicesScreen({super.key});

  @override
  State<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends State<InvoicesScreen> {
  String _selectedFilter = 'all';
  String _searchQuery = '';
  List<Map<String, dynamic>> _invoices = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInvoices();
  }

  Future<void> _loadInvoices() async {
    setState(() => _isLoading = true);

    try {
      // TODO: Replace with actual Supabase query
      await Future.delayed(const Duration(seconds: 1));

      // Placeholder data
      setState(() {
        _invoices = [
          {
            'id': '1',
            'invoice_number': 'INV-2024-001',
            'resident_name': 'John Doe',
            'unit': 'A-101',
            'amount': 50000,
            'due_date': '2024-02-15',
            'status': 'paid',
            'paid_date': '2024-02-12',
          },
          {
            'id': '2',
            'invoice_number': 'INV-2024-002',
            'resident_name': 'Jane Smith',
            'unit': 'B-203',
            'amount': 55000,
            'due_date': '2024-02-20',
            'status': 'pending',
          },
          {
            'id': '3',
            'invoice_number': 'INV-2024-003',
            'resident_name': 'Mike Johnson',
            'unit': 'A-305',
            'amount': 50000,
            'due_date': '2024-02-10',
            'status': 'overdue',
          },
          {
            'id': '4',
            'invoice_number': 'INV-2024-004',
            'resident_name': 'Sarah Williams',
            'unit': 'C-102',
            'amount': 52000,
            'due_date': '2024-02-25',
            'status': 'pending',
          },
        ];
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading invoices: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredInvoices {
    var filtered = _invoices;

    // Status filter
    if (_selectedFilter != 'all') {
      filtered = filtered
          .where((inv) => inv['status'] == _selectedFilter)
          .toList();
    }

    // Search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((inv) {
        final invoiceNumber =
            inv['invoice_number']?.toString().toLowerCase() ?? '';
        final residentName =
            inv['resident_name']?.toString().toLowerCase() ?? '';
        final unit = inv['unit']?.toString().toLowerCase() ?? '';
        final query = _searchQuery.toLowerCase();

        return invoiceNumber.contains(query) ||
            residentName.contains(query) ||
            unit.contains(query);
      }).toList();
    }

    return filtered;
  }

  Future<void> _sendReminder(Map<String, dynamic> invoice) async {
    try {
      // TODO: Send reminder via email or push notification
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Reminder sent to ${invoice['resident_name']}'),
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
    }
  }

  void _showPaymentModal(Map<String, dynamic> invoice) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PaymentRecordingModal(invoice: invoice),
    ).then((result) {
      if (result == true) {
        _loadInvoices(); // Reload invoices
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Invoices'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              // TODO: Show advanced filters
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by invoice #, resident, or unit',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: context.theme.scaffoldBackgroundColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),

          // Filter Chips
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xxs,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All', 'all'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildFilterChip('Paid', 'paid'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildFilterChip('Pending', 'pending'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildFilterChip('Overdue', 'overdue'),
                ],
              ),
            ),
          ),

          // Stats Summary
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  'Total',
                  '${_filteredInvoices.length}',
                  AppColors.adminPrimary,
                ),
                _buildStatItem(
                  'Amount',
                  '₦${(_filteredInvoices.fold(0, (sum, inv) => sum + (inv['amount'] as int)) / 1000).toStringAsFixed(0)}K',
                  AppColors.success,
                ),
              ],
            ),
          ),

          // Invoices List
          Expanded(
            child: _isLoading
                ? const SkeletonListScreen(cardCount: 4, statCount: 0)
                : _filteredInvoices.isEmpty
                ? (_searchQuery.isNotEmpty
                      ? EmptyStateWidget.searchResults()
                      : EmptyStateWidget.invoices())
                : RefreshIndicator(
                    onRefresh: _loadInvoices,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      itemCount: _filteredInvoices.length,
                      itemBuilder: (context, index) {
                        final invoice = _filteredInvoices[index];
                        return _buildInvoiceCard(invoice);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        setState(() => _selectedFilter = value);
      },
      backgroundColor: context.theme.scaffoldBackgroundColor,
      selectedColor: AppColors.adminPrimary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : context.colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        fontSize: 12,
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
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

  Widget _buildInvoiceCard(Map<String, dynamic> invoice) {
    final status = invoice['status'] as String;
    final isOverdue = status == 'overdue';
    final isPaid = status == 'paid';

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        invoice['invoice_number'],
                        style: AppTypography.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxxs),
                      Text(
                        '${invoice['resident_name']} • Unit ${invoice['unit']}',
                        style: AppTypography.bodySmall.copyWith(
                          color: context.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxxs,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(status).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: AppTypography.labelSmall.copyWith(
                      color: _getStatusColor(status),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.sm),

            Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 14,
                  color: context.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xxxs),
                Text(
                  'Due: ${invoice['due_date']}',
                  style: AppTypography.labelSmall.copyWith(
                    color: isOverdue
                        ? AppColors.error
                        : context.colorScheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                Text(
                  '₦${(invoice['amount'] as int).toStringAsFixed(0)}',
                  style: AppTypography.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.adminPrimary,
                  ),
                ),
              ],
            ),

            if (isPaid && invoice['paid_date'] != null) ...[
              const SizedBox(height: AppSpacing.xxs),
              Row(
                children: [
                  Icon(Icons.check_circle, size: 14, color: AppColors.success),
                  const SizedBox(width: AppSpacing.xxxs),
                  Text(
                    'Paid on ${invoice['paid_date']}',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: AppSpacing.sm),

            // Actions
            Wrap(
              spacing: AppSpacing.xxs,
              runSpacing: AppSpacing.xxs,
              children: [
                TextButton.icon(
                  onPressed: () {
                    // TODO: View PDF
                  },
                  icon: const Icon(Icons.picture_as_pdf, size: 16),
                  label: const Text('View PDF'),
                ),
                if (!isPaid) ...[
                  TextButton.icon(
                    onPressed: () => _sendReminder(invoice),
                    icon: const Icon(Icons.send, size: 16),
                    label: const Text('Send Reminder'),
                  ),
                  TextButton.icon(
                    onPressed: () => _showPaymentModal(invoice),
                    icon: const Icon(Icons.payment, size: 16),
                    label: const Text('Record Payment'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.success,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'paid':
        return AppColors.statusPaid;
      case 'pending':
        return AppColors.statusPending;
      case 'overdue':
        return AppColors.statusOverdue;
      default:
        return context.colorScheme.onSurfaceVariant;
    }
  }
}
