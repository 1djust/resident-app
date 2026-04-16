import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';
import '../widgets/kpi_card.dart';
import '../../../../widgets/loading/skeleton_loader.dart';
import '../../../../core/utils/share_utils.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'payment_verification_screen.dart';
// import 'create_invoice_screen.dart';
// import 'invoice_detail_screen.dart';
import 'all_receipts_screen.dart';

class BillingDashboardScreen extends StatefulWidget {
  const BillingDashboardScreen({super.key});

  @override
  State<BillingDashboardScreen> createState() => _BillingDashboardScreenState();
}

class _BillingDashboardScreenState extends State<BillingDashboardScreen> {
  String _selectedMonth = DateTime.now().month.toString();
  String _selectedYear = DateTime.now().year.toString();
  bool _isLoading = true;
  Map<String, dynamic> _stats = {};
  // List<Map<String, dynamic>> _recentInvoices = [];
  final GlobalKey _reportBoundaryKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadBillingStats();
  }

  Future<void> _loadBillingStats() async {
    setState(() => _isLoading = true);

    try {
      final monthInt = int.parse(_selectedMonth);
      final yearInt = int.parse(_selectedYear);

      // Fetch stats
      final stats = await SupabaseService().getDashboardBillingStats(monthInt, yearInt);
      
      // Fetch recent invoices (commented out)
      // final invoices = await SupabaseService().getAllInvoices(limit: 5);

      setState(() {
        _stats = stats;
        // _recentInvoices = invoices;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading stats: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  /*
  Future<void> _generateMonthlyBills() async {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      // TODO: Call Supabase Edge Function to generate bills
      await Future.delayed(const Duration(seconds: 2));

      if (mounted) {
        Navigator.pop(context); // Close loading
        // Navigate to Create Invoice screen
        final result = await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const CreateInvoiceScreen()),
        );
        if (result == true) _loadBillingStats();
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
  */

  @override
  Widget build(BuildContext context) {
    final isTablet = ResponsiveHelper.isTablet(context);

    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Billing & Collections'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share Report',
            onPressed: () {
              ShareUtils.shareWidget(
                _reportBoundaryKey,
                title:
                    'Billing Report - ${_getMonthName(int.parse(_selectedMonth))} $_selectedYear',
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const SkeletonKpiRow(count: 4)
          : RefreshIndicator(
              onRefresh: _loadBillingStats,
              child: RepaintBoundary(
                key: _reportBoundaryKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Month Selector
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_month, size: 20),
                              const SizedBox(width: AppSpacing.sm),
                              Text('Period:', style: AppTypography.labelLarge),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: DropdownButton<String>(
                                  value: _selectedMonth,
                                  isExpanded: true,
                                  items: List.generate(12, (index) {
                                    final month = (index + 1).toString();
                                    final monthName = _getMonthName(index + 1);
                                    return DropdownMenuItem(
                                      value: month,
                                      child: Text(monthName),
                                    );
                                  }),
                                  onChanged: (value) {
                                    setState(() => _selectedMonth = value!);
                                    _loadBillingStats();
                                  },
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              SizedBox(
                                width: 100,
                                child: DropdownButton<String>(
                                  value: _selectedYear,
                                  isExpanded: true,
                                  items: List.generate(3, (index) {
                                    final year = (DateTime.now().year - index)
                                        .toString();
                                    return DropdownMenuItem(
                                      value: year,
                                      child: Text(year),
                                    );
                                  }),
                                  onChanged: (value) {
                                    setState(() => _selectedYear = value!);
                                    _loadBillingStats();
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: AppSpacing.md),

                      GridView(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: isTablet ? 2 : 1,
                          crossAxisSpacing: AppSpacing.sm,
                          mainAxisSpacing: AppSpacing.sm,
                          mainAxisExtent: 160,
                        ),
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          KPICard(
                            title: 'Total Billed',
                            value: '₦${(_stats['total_billed'] / 1000000).toStringAsFixed(2)}M',
                            icon: Icons.receipt_long,
                            iconColor: AppColors.adminPrimary,
                          ),
                          KPICard(
                            title: 'Collected',
                            value: '₦${(_stats['collected'] / 1000000).toStringAsFixed(2)}M',
                            subtitle: _stats['total_billed'] > 0 
                                ? '${((_stats['collected'] / _stats['total_billed']) * 100).toInt()}% collection rate'
                                : '0% collection rate',
                            icon: Icons.check_circle,
                            iconColor: AppColors.success,
                            trendText: '+12% from last month',
                            trendPositive: true,
                          ),
                          // KPICard(
                          //   title: 'Outstanding',
                          //   value: '₦${(_stats['outstanding'] / 1000).toStringAsFixed(0)}K',
                          //   icon: Icons.pending,
                          //   iconColor: AppColors.warning,
                          // ),
                          // KPICard(
                          //   title: 'Overdue',
                          //   value: '₦${(_stats['overdue'] / 1000).toStringAsFixed(0)}K',
                          //   subtitle: 'Requires follow-up',
                          //   icon: Icons.warning,
                          //   iconColor: AppColors.error,
                          // ),
                        ],
                      ),

                      const SizedBox(height: AppSpacing.lg),

                      // Quick Actions
                      Text('Quick Actions', style: AppTypography.titleMedium),
                      const SizedBox(height: AppSpacing.sm),

                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          /*
                          ElevatedButton.icon(
                            onPressed: _generateMonthlyBills,
                            icon: const Icon(Icons.auto_awesome),
                            label: const Text('Generate Monthly Bills'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.adminCTA,
                              foregroundColor: Colors.white,
                            ),
                          ),
                          */
/*
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const InvoicesScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.list),
                            label: const Text('View All Invoices'),
                          ),
*/
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const PaymentVerificationScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.verified_user_outlined),
                            label: const Text('Verify Payments'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const AllReceiptsScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.receipt_long),
                            label: const Text('View All Receipts'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _showValidateInvoiceDialog,
                            icon: const Icon(Icons.qr_code_scanner),
                            label: const Text('Validate Payment'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () {
                              // TODO: Navigate to payment recording
                            },
                            icon: const Icon(Icons.payment),
                            label: const Text('Record Payment'),
                          ),
                        ],
                      ),

                      // const SizedBox(height: AppSpacing.lg),

                      // Recent Invoices (commented out)
                      // Text('Recent Invoices', style: AppTypography.titleMedium),
                      // const SizedBox(height: AppSpacing.sm),

                      // _buildRecentInvoicesList(),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  /*
  Widget _buildRecentInvoicesList() {
    if (_recentInvoices.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.md),
          child: Text('No recent invoices found.'),
        ),
      );
    }

    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _recentInvoices.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final invoice = _recentInvoices[index];
          final resident = invoice['resident'];
          final residentName = resident != null ? resident['full_name'] : 'Unknown';
          String unit = 'N/A';
          if (resident != null && resident['houses'] != null) {
            final houses = resident['houses'];
            if (houses is Map && houses['house_number'] != null) {
              unit = houses['house_number'].toString();
            }
          }

          return ListTile(
            leading: CircleAvatar(
              backgroundColor: _getStatusColor(
                invoice['status'] as String,
              ).withValues(alpha: 0.2),
              child: Icon(
                _getStatusIcon(invoice['status'] as String),
                color: _getStatusColor(invoice['status'] as String),
                size: 20,
              ),
            ),
            title: Text(
              '${invoice['invoice_number']} - $residentName',
              style: AppTypography.bodyMedium,
            ),
            subtitle: Text(
              'Unit $unit • Due: ${invoice['due_date']}',
              style: AppTypography.labelSmall.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₦${(invoice['amount'] as num).toInt().toStringAsFixed(0)}',
                  style: AppTypography.titleSmall,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xxs,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(
                      invoice['status'] as String,
                    ).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    invoice['status'].toString().toUpperCase(),
                    style: AppTypography.labelSmall.copyWith(
                      color: _getStatusColor(invoice['status'] as String),
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => InvoiceDetailScreen(
                    paymentId: invoice['id'],
                    initialData: invoice,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
  */

  String _getMonthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }

  /*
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

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'paid':
        return Icons.check_circle;
      case 'pending':
        return Icons.pending;
      case 'overdue':
        return Icons.warning;
      default:
        return Icons.receipt;
    }
  }
  */

  void _showValidateInvoiceDialog() {
    final controller = TextEditingController();
    Map<String, dynamic>? result;
    bool isValidating = false;
    String? error;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.verified_user, color: AppColors.adminPrimary),
              const SizedBox(width: AppSpacing.sm),
              const Text('Validate Payment'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Enter Payment ID or Receipt Number to verify its authenticity.'),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: controller,
                  decoration: InputDecoration(
                    labelText: 'Payment ID / Receipt No',
                    hintText: 'e.g. 6D2F1B or REC-12345',
                    errorText: error,
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (_) {
                    if (error != null) setDialogState(() => error = null);
                  },
                ),
                if (result != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.check_circle, color: AppColors.success, size: 20),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              'Valid Payment ID',
                              style: AppTypography.titleSmall.copyWith(color: AppColors.success),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _buildInfoRow('Resident', result!['resident']?['full_name'] ?? 'Unknown'),
                        _buildInfoRow('Address', _getFormattedAddress(result!['resident'])),
                        _buildInfoRow('Amount', '₦${NumberFormat('#,###').format(result!['amount'])}'),
                        _buildInfoRow('Paid on', _formatPaymentDate(result!)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            if (result == null)
              ElevatedButton(
                onPressed: isValidating
                    ? null
                    : () async {
                        final query = controller.text.trim();
                        if (query.isEmpty) {
                          setDialogState(() => error = 'Please enter an ID');
                          return;
                        }
                        
                        setDialogState(() => isValidating = true);
                        final invoice = await SupabaseService().validateInvoice(query);
                        setDialogState(() {
                          isValidating = false;
                          if (invoice != null) {
                            result = invoice;
                            debugPrint('Validation result keys: ${invoice.keys.toList()}');
                            debugPrint('Validation result: $invoice');
                          } else {
                            error = 'Invalid Payment ID';
                          }
                        });
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                ),
                child: isValidating 
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text('Validate'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Text(
              '$label:',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.adminPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: AppTypography.bodySmall),
          ),
        ],
      ),
    );
  }

  String _getFormattedAddress(Map<String, dynamic>? resident) {
    if (resident == null || resident['houses'] == null) return 'N/A';
    final house = resident['houses'];
    final street = house['streets'];
    if (street != null) {
      return '${house['house_number']}, ${street['name']} ${street['type']}';
    }
    return house['house_number']?.toString() ?? 'N/A';
  }

  String _formatPaymentDate(Map<String, dynamic> data) {
    // Check multiple possible date fields
    final dateStr = data['created_at'] ?? data['paid_date'] ?? data['generated_at'];
    if (dateStr == null) {
      debugPrint('Payment validation date is null. Keys: ${data.keys.toList()}');
      return 'N/A';
    }
    try {
      return DateFormat('MMM dd, yyyy • hh:mm a').format(DateTime.parse(dateStr.toString()));
    } catch (e) {
      return dateStr.toString();
    }
  }
}
