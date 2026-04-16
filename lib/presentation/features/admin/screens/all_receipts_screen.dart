import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:just_in/core/theme/theme_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../widgets/loading/skeleton_loader.dart';
import '../../../../widgets/feedback/empty_state.dart';
import '../widgets/receipt_widget.dart';

class AllReceiptsScreen extends StatefulWidget {
  const AllReceiptsScreen({super.key});

  @override
  State<AllReceiptsScreen> createState() => _AllReceiptsScreenState();
}

class _AllReceiptsScreenState extends State<AllReceiptsScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _receipts = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadReceipts();
  }

  Future<void> _loadReceipts() async {
    setState(() => _isLoading = true);
    try {
      final receipts = await SupabaseService().getAllReceipts();
      if (mounted) {
        setState(() {
          _receipts = receipts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading receipts: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredReceipts {
    if (_searchQuery.isEmpty) return _receipts;
    
    final query = _searchQuery.toLowerCase();
    return _receipts.where((r) {
      final verificationCode = r['verification_code']?.toString().toLowerCase() ?? '';
      final resident = r['resident'];
      final residentName = resident != null ? resident['full_name']?.toString().toLowerCase() ?? '' : '';
      
      return verificationCode.contains(query) || residentName.contains(query);
    }).toList();
  }

  void _showReceipt(Map<String, dynamic> receipt) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
        child: ReceiptWidget(data: receipt),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Receipt History'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            color: context.theme.cardColor,
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Search by resident or receipt code...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: context.theme.scaffoldBackgroundColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          
          Expanded(
            child: _isLoading
                ? const SkeletonListScreen(cardCount: 5)
                : _filteredReceipts.isEmpty
                    ? EmptyStateWidget.searchResults()
                    : RefreshIndicator(
                        onRefresh: _loadReceipts,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          itemCount: _filteredReceipts.length,
                          itemBuilder: (context, index) {
                            final receipt = _filteredReceipts[index];
                            final resident = receipt['resident'];
                            final submission = receipt['payment_submissions'] ?? {};
                            
                            return Card(
                              margin: const EdgeInsets.only(bottom: AppSpacing.md),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: context.colorScheme.outline.withValues(alpha: 0.1)),
                              ),
                              child: ListTile(
                                onTap: () => _showReceipt(receipt),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.success.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.verified, color: AppColors.success),
                                ),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        resident?['full_name'] ?? 'Unknown Resident',
                                        style: AppTypography.titleSmall.copyWith(fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    Text(
                                      '₦${NumberFormat('#,###').format(submission['amount'] ?? 0)}',
                                      style: AppTypography.titleSmall.copyWith(color: AppColors.adminPrimary),
                                    ),
                                  ],
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(
                                      'Code: ${receipt['verification_code']}',
                                      style: AppTypography.labelSmall.copyWith(color: AppColors.primary500),
                                    ),
                                    Text(
                                      DateFormat('MMM dd, yyyy • hh:mm a').format(DateTime.parse(receipt['generated_at'])),
                                      style: AppTypography.bodySmall,
                                    ),
                                  ],
                                ),
                                trailing: const Icon(Icons.chevron_right, size: 20),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
