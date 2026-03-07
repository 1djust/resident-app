import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';
import '../widgets/kpi_card.dart';
import '../../../../widgets/loading/skeleton_loader.dart';
import '../../../../core/utils/share_utils.dart';
import '../../../../core/utils/responsive_helper.dart';
import 'invoices_screen.dart';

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
  final GlobalKey _reportBoundaryKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadBillingStats();
  }

  Future<void> _loadBillingStats() async {
    setState(() => _isLoading = true);

    try {
      // ignore: unused_local_variable
      final supabase = SupabaseService().client;

      // TODO: Replace with actual billing queries
      // This is placeholder data
      await Future.delayed(const Duration(seconds: 1));

      setState(() {
        _stats = {
          'total_billed': 5000000,
          'collected': 4200000,
          'outstanding': 800000,
          'overdue': 150000,
        };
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Monthly bills generated successfully'),
            backgroundColor: AppColors.success,
          ),
        );
        _loadBillingStats();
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

                      // Stats Cards
                      GridView.count(
                        crossAxisCount: isTablet ? 2 : 1,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: AppSpacing.sm,
                        mainAxisSpacing: AppSpacing.sm,
                        childAspectRatio: isTablet ? 2.5 : 2.0,
                        children: [
                          KPICard(
                            title: 'Total Billed',
                            value:
                                '₦${(_stats['total_billed'] / 1000000).toStringAsFixed(2)}M',
                            icon: Icons.receipt_long,
                            iconColor: AppColors.adminPrimary,
                          ),
                          KPICard(
                            title: 'Collected',
                            value:
                                '₦${(_stats['collected'] / 1000000).toStringAsFixed(2)}M',
                            subtitle:
                                '${((_stats['collected'] / _stats['total_billed']) * 100).toInt()}% collection rate',
                            icon: Icons.check_circle,
                            iconColor: AppColors.success,
                            trendText: '+12% from last month',
                            trendPositive: true,
                          ),
                          KPICard(
                            title: 'Outstanding',
                            value:
                                '₦${(_stats['outstanding'] / 1000).toStringAsFixed(0)}K',
                            icon: Icons.pending,
                            iconColor: AppColors.warning,
                          ),
                          KPICard(
                            title: 'Overdue',
                            value:
                                '₦${(_stats['overdue'] / 1000).toStringAsFixed(0)}K',
                            subtitle: 'Requires follow-up',
                            icon: Icons.warning,
                            iconColor: AppColors.error,
                          ),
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
                          ElevatedButton.icon(
                            onPressed: _generateMonthlyBills,
                            icon: const Icon(Icons.auto_awesome),
                            label: const Text('Generate Monthly Bills'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.adminCTA,
                              foregroundColor: Colors.white,
                            ),
                          ),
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
                          OutlinedButton.icon(
                            onPressed: () {
                              // TODO: Navigate to payment recording
                            },
                            icon: const Icon(Icons.payment),
                            label: const Text('Record Payment'),
                          ),
                        ],
                      ),

                      const SizedBox(height: AppSpacing.lg),

                      // Recent Invoices
                      Text('Recent Invoices', style: AppTypography.titleMedium),
                      const SizedBox(height: AppSpacing.sm),

                      _buildRecentInvoicesList(),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildRecentInvoicesList() {
    // Placeholder data
    final recentInvoices = [
      {
        'invoice_number': 'INV-2024-001',
        'resident': 'John Doe',
        'unit': 'A-101',
        'amount': 50000,
        'status': 'paid',
        'due_date': '2024-02-15',
      },
      {
        'invoice_number': 'INV-2024-002',
        'resident': 'Jane Smith',
        'unit': 'B-203',
        'amount': 55000,
        'status': 'pending',
        'due_date': '2024-02-20',
      },
      {
        'invoice_number': 'INV-2024-003',
        'resident': 'Mike Johnson',
        'unit': 'A-305',
        'amount': 50000,
        'status': 'overdue',
        'due_date': '2024-02-10',
      },
    ];

    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: recentInvoices.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final invoice = recentInvoices[index];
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
              '${invoice['invoice_number']} - ${invoice['resident']}',
              style: AppTypography.bodyMedium,
            ),
            subtitle: Text(
              'Unit ${invoice['unit']} • Due: ${invoice['due_date']}',
              style: AppTypography.labelSmall.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₦${(invoice['amount'] as int).toStringAsFixed(0)}',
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
              // TODO: Navigate to invoice detail
            },
          );
        },
      ),
    );
  }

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
}
