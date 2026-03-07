import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/loading/skeleton_loader.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../widgets/feedback/empty_state.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String _selectedCategory = 'all';
  List<Map<String, dynamic>> _expenses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  Future<void> _loadExpenses() async {
    setState(() => _isLoading = true);

    try {
      final supabase = Supabase.instance.client;
      final response = await supabase
          .from('expenses')
          .select()
          .order('date', ascending: false);

      final List<Map<String, dynamic>> data = List<Map<String, dynamic>>.from(
        response,
      );

      setState(() {
        _expenses = data.map((expense) {
          return {
            'id': expense['id'],
            'date': expense['date'],
            'category': expense['category'],
            'description': expense['description'],
            'amount': expense['amount'],
            'status': expense['status'],
          };
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading expenses: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _createExpense(Map<String, dynamic> expenseData) async {
    try {
      final supabase = Supabase.instance.client;
      await supabase.from('expenses').insert(expenseData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Expense added successfully'),
            backgroundColor: AppColors.success,
          ),
        );
        _loadExpenses();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error adding expense: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredExpenses {
    if (_selectedCategory == 'all') return _expenses;
    return _expenses
        .where((exp) => exp['category'] == _selectedCategory)
        .toList();
  }

  void _showAddExpenseModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildAddExpenseModal(),
    ).then((result) {
      if (result == true) {
        _loadExpenses();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final totalExpenses = _filteredExpenses.fold<int>(
      0,
      (sum, exp) => sum + (exp['amount'] as int),
    );

    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Expenses'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Export Report',
            onPressed: () {
              // TODO: Export expenses report
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddExpenseModal,
        backgroundColor: AppColors.adminCTA,
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),
      body: Column(
        children: [
          // Category Chips
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildCategoryChip('All', 'all'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildCategoryChip('Maintenance', 'Maintenance'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildCategoryChip('Utilities', 'Utilities'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildCategoryChip('Security', 'Security'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildCategoryChip('Administrative', 'Administrative'),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildCategoryChip('Capital', 'Capital'),
                ],
              ),
            ),
          ),

          // Total Stats
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Text(
                      '${_filteredExpenses.length}',
                      style: AppTypography.titleLarge.copyWith(
                        color: AppColors.adminPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Expenses',
                      style: AppTypography.labelSmall.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    Text(
                      '₦${(totalExpenses / 1000).toStringAsFixed(0)}K',
                      style: AppTypography.titleLarge.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Total Amount',
                      style: AppTypography.labelSmall.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Expenses List
          Expanded(
            child: _isLoading
                ? const SkeletonListScreen(cardCount: 4, statCount: 0)
                : _filteredExpenses.isEmpty
                ? const EmptyStateWidget(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'No Expenses Recorded',
                    description: 'Add an expense to start tracking costs.',
                    iconColor: AppColors.warning,
                  )
                : RefreshIndicator(
                    onRefresh: _loadExpenses,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      itemCount: _filteredExpenses.length,
                      itemBuilder: (context, index) {
                        final expense = _filteredExpenses[index];
                        return _buildExpenseCard(expense);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String label, String value) {
    final isSelected = _selectedCategory == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedCategory = value),
      backgroundColor: context.theme.scaffoldBackgroundColor,
      selectedColor: AppColors.adminPrimary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : context.colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        fontSize: 12,
      ),
    );
  }

  Widget _buildExpenseCard(Map<String, dynamic> expense) {
    final amount = expense['amount'] as int;
    final status = expense['status'] as String;
    final isPending = status == 'pending';
    final requiresApproval = amount > 50000;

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
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xxs,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: _getCategoryColor(
                                expense['category'],
                              ).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: Text(
                              expense['category'],
                              style: AppTypography.labelSmall.copyWith(
                                color: _getCategoryColor(expense['category']),
                                fontWeight: FontWeight.w600,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          if (isPending) ...[
                            const SizedBox(width: AppSpacing.xxs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xxs,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warning.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm,
                                ),
                              ),
                              child: Text(
                                'PENDING APPROVAL',
                                style: AppTypography.labelSmall.copyWith(
                                  color: AppColors.warning,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        expense['description'],
                        style: AppTypography.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '₦${amount.toStringAsFixed(0)}',
                  style: AppTypography.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.error,
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.xs),

            Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 14,
                  color: context.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xxxs),
                Text(
                  expense['date'],
                  style: AppTypography.labelSmall.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (requiresApproval) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Icon(Icons.info_outline, size: 14, color: AppColors.warning),
                  const SizedBox(width: AppSpacing.xxxs),
                  Text(
                    'High value (>₦50K)',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.warning,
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

  Widget _buildAddExpenseModal() {
    final formKey = GlobalKey<FormState>();
    final descriptionController = TextEditingController();
    final amountController = TextEditingController();
    String selectedCategory = 'Maintenance';
    // ignore: unused_local_variable
    DateTime selectedDate = DateTime.now();

    return StatefulBuilder(
      builder: (context, setModalState) {
        return Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: AppSpacing.md,
            right: AppSpacing.md,
            top: AppSpacing.md,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppRadius.lg),
            ),
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Add Expense', style: AppTypography.titleLarge),
                  const SizedBox(height: AppSpacing.md),

                  DropdownButtonFormField<String>(
                    initialValue: selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Maintenance',
                        child: Text('Maintenance'),
                      ),
                      DropdownMenuItem(
                        value: 'Utilities',
                        child: Text('Utilities'),
                      ),
                      DropdownMenuItem(
                        value: 'Security',
                        child: Text('Security'),
                      ),
                      DropdownMenuItem(
                        value: 'Administrative',
                        child: Text('Administrative'),
                      ),
                      DropdownMenuItem(
                        value: 'Capital',
                        child: Text('Capital'),
                      ),
                    ],
                    onChanged: (value) =>
                        setModalState(() => selectedCategory = value!),
                  ),

                  const SizedBox(height: AppSpacing.sm),

                  TextFormField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      prefixIcon: Icon(Icons.description),
                    ),
                    validator: (value) =>
                        value?.isEmpty ?? true ? 'Required' : null,
                  ),

                  const SizedBox(height: AppSpacing.sm),

                  TextFormField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      prefixText: '₦',
                      prefixIcon: Icon(Icons.money),
                    ),
                    validator: (value) {
                      if (value?.isEmpty ?? true) return 'Required';
                      if (double.tryParse(value!) == null) {
                        return 'Invalid amount';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: AppSpacing.md),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (formKey.currentState!.validate()) {
                          final expenseData = {
                            'category': selectedCategory,
                            'description': descriptionController.text,
                            'amount': int.parse(amountController.text),
                            'date': DateTime.now().toIso8601String(),
                            'status': 'pending', // Default status
                          };

                          Navigator.pop(context); // Close modal first
                          _createExpense(expenseData);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.adminCTA,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Add Expense'),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.sm),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Maintenance':
        return AppColors.warning;
      case 'Utilities':
        return AppColors.adminPrimary;
      case 'Security':
        return AppColors.statusHigh;
      case 'Administrative':
        return AppColors.success;
      case 'Capital':
        return AppColors.statusCritical;
      default:
        return context.colorScheme.onSurfaceVariant;
    }
  }
}
