import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import 'package:just_in/core/theme/theme_extension.dart';

class ReceiptWidget extends StatelessWidget {
  final Map<String, dynamic> data;

  const ReceiptWidget({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final amount = (data['amount'] as num).toDouble();
    final resident = data['resident'] ?? {};
    final residentName = resident['full_name'] ?? 'Unknown Resident';
    
    String addressText = 'N/A';
    if (data['house_address'] != null && data['house_address'].toString().isNotEmpty) {
      addressText = data['house_address'];
    } else if (resident['houses'] != null) {
      final houseNum = resident['houses']['house_number']?.toString();
      final streetData = resident['houses']['streets'];
      if (streetData != null) {
        addressText = '$houseNum, ${streetData['name']} ${streetData['type']}';
      } else {
        addressText = houseNum ?? 'N/A';
      }
    }

    final date = data['paid_date'] != null 
        ? DateTime.parse(data['paid_date']) 
        : (data['created_at'] != null ? DateTime.parse(data['created_at']) : DateTime.now());
    
    final receiptNo = data['invoice_number'] ?? 'REC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final alphanumericId = (data['id'] as String).substring(0, 6).toUpperCase();

    return Container(
      width: 350,
      constraints: const BoxConstraints(maxHeight: 600), // Limit height
      padding: const EdgeInsets.all(AppSpacing.lg), // Reduced from xl
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: SingleChildScrollView( // Add scroll view for safety
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Branding
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.adminPrimary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.verified, color: AppColors.adminPrimary, size: 40),
            ),
            const SizedBox(height: AppSpacing.sm), // Reduced from md
            Text(
              'JUSTIN ESTATE',
              style: AppTypography.titleLarge.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                color: AppColors.adminPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'OFFICIAL PAYMENT RECEIPT',
              style: AppTypography.labelSmall.copyWith(
                color: context.colorScheme.onSurfaceVariant,
                letterSpacing: 1.5,
              ),
            ),
            
            const SizedBox(height: AppSpacing.lg), // Reduced from xl
            const _DashedDivider(),
            const SizedBox(height: AppSpacing.lg), // Reduced from xl
  
            // Amount
            Text(
              '₦${NumberFormat('#,###.00').format(amount)}',
              style: AppTypography.displaySmall.copyWith(
                fontWeight: FontWeight.bold,
                color: context.colorScheme.onSurface,
              ),
            ),
            Text(
              'Amount Paid',
              style: AppTypography.bodySmall.copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
  
            const SizedBox(height: AppSpacing.lg), // Reduced from xl
  
            // Details
            _buildDetailRow(context, 'Receipt No', receiptNo),
            _buildDetailRow(context, 'Payment ID', alphanumericId),
            _buildDetailRow(context, 'Date', DateFormat('MMM dd, yyyy • hh:mm a').format(date)),
            const Divider(height: AppSpacing.md), // Reduced from lg
            _buildDetailRow(context, 'Resident', residentName),
            _buildDetailRow(context, 'Address', addressText),
            _buildDetailRow(context, 'Purpose', data['purpose'] ?? 'Estate Fee'),
            _buildDetailRow(context, 'Method', (data['payment_method'] ?? 'Online').toString().toUpperCase()),
            _buildDetailRow(context, 'Ref', data['reference'] ?? 'N/A'),
  
            const SizedBox(height: AppSpacing.lg), // Reduced from xl
            const _DashedDivider(),
            const SizedBox(height: AppSpacing.lg), // Reduced from xl
  
            // Footer
            Text(
              'Verified by JUSTIN',
              style: AppTypography.labelMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'This is a digitally generated receipt.\nThank you for your prompt payment.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                color: context.colorScheme.onSurfaceVariant,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(color: context.colorScheme.onSurfaceVariant),
          ),
          Text(
            value,
            style: AppTypography.bodySmall.copyWith(
              fontWeight: FontWeight.bold,
              color: context.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(
        30,
        (index) => Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 2),
            height: 1,
            color: Colors.grey.withValues(alpha: 0.3),
          ),
        ),
      ),
    );
  }
}
