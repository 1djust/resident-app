import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/cards/app_card.dart';
import '../../../../widgets/data_display/app_badge.dart';

class ResidentPaymentHistoryScreen extends StatefulWidget {
  const ResidentPaymentHistoryScreen({super.key});

  @override
  State<ResidentPaymentHistoryScreen> createState() =>
      _ResidentPaymentHistoryScreenState();
}

class _ResidentPaymentHistoryScreenState
    extends State<ResidentPaymentHistoryScreen> {
  late Future<List<Map<String, dynamic>>> _paymentsFuture;

  @override
  void initState() {
    super.initState();
    _paymentsFuture = _fetchPayments();
  }

  Future<List<Map<String, dynamic>>> _fetchPayments() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return [];

    try {
      final response = await Supabase.instance.client
          .from('payments')
          .select()
          .eq('resident_id', user.id)
          .order('payment_date', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching payments: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(title: const Text('Payment History'), centerTitle: true),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _paymentsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final payments = snapshot.data ?? [];

          if (payments.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 48,
                    color: context.colorScheme.outline,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'No payment history found',
                    style: TextStyle(color: context.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: payments.length,
            itemBuilder: (context, index) {
              final payment = payments[index];
              return _buildPaymentCard(payment);
            },
          );
        },
      ),
    );
  }

  Widget _buildPaymentCard(Map<String, dynamic> payment) {
    final amount = payment['amount'];
    final currency = payment['currency'] ?? 'NGN';
    final status = payment['status'] ?? 'pending';
    final date = DateTime.tryParse(payment['payment_date'] ?? '');
    final description = payment['description'] ?? 'Payment';

    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(description, style: AppTypography.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      date != null
                          ? DateFormat('MMM d, yyyy • h:mm a').format(date)
                          : 'Unknown Date',
                      style: AppTypography.bodySmall.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$currency ${amount.toString()}',
                      style: AppTypography.titleMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    AppBadge(
                      text: status.toUpperCase(),
                      variant: _getStatusVariant(status),
                      isSmall: true,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  AppBadgeVariant _getStatusVariant(String status) {
    switch (status.toLowerCase()) {
      case 'successful':
      case 'completed':
      case 'paid':
        return AppBadgeVariant.success;
      case 'pending':
        return AppBadgeVariant.warning;
      case 'failed':
        return AppBadgeVariant.error;
      default:
        return AppBadgeVariant.neutral;
    }
  }
}
