import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
// import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../widgets/buttons/app_button.dart';

class GuardScanScreen extends StatefulWidget {
  const GuardScanScreen({super.key});

  @override
  State<GuardScanScreen> createState() => _GuardScanScreenState();
}

class _GuardScanScreenState extends State<GuardScanScreen> {
  // final MobileScannerController _controller = MobileScannerController();
  /*
  bool _isTorchOn = false;
  */

  @override
  void dispose() {
    // _controller.dispose();
    super.dispose();
  }

  /*
  void _onDetect(BarcodeCapture capture) {
    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      debugPrint('Barcode found! ${barcode.rawValue}');
      if (barcode.rawValue != null) {
        _validateAndShowResult(barcode.rawValue!);
        break;
      }
    }
  }

  Future<void> _validateAndShowResult(String code) async {
    _controller.stop();
    try {
      final visitor = await SupabaseService().validateAccessCode(code);
      if (visitor != null) {
        if (mounted) _showScanSuccess(visitor);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invalid or expired code'),
              backgroundColor: AppColors.error,
            ),
          );
          _controller.start();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppColors.error,
          ),
        );
        _controller.start();
      }
    }
  }
  */

  void _showScanSuccess(Map<String, dynamic> visitor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ScanSuccessSheet(
        visitor: visitor,
        onDismiss: () {
          // _controller.start();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          /*
          MobileScanner(controller: _controller, onDetect: _onDetect),
          // Overlay
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
            ),
          ),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2),
                borderRadius: BorderRadius.circular(12),
                color: Colors.transparent, // Cutout effect simulated
              ),
              child: Stack(
                children: [
                  // Corner markers
                  Positioned(top: 0, left: 0, child: _CornerMarker()),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: RotatedBox(quarterTurns: 1, child: _CornerMarker()),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: RotatedBox(quarterTurns: 2, child: _CornerMarker()),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    child: RotatedBox(quarterTurns: 3, child: _CornerMarker()),
                  ),
                ],
              ),
            ),
          ),
          */
          // Clear center for scanner (Visual trick, actual scanner is behind)
          // Actually, standard overlay is tricky without ColorFiltered.
          // For now, simple border is enough.

          // Controls
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () {
                          // Navigate back to Dashboard or handle close
                          // Since this is a tab, maybe just stop scanning?
                        },
                      ),
                      /*
                      IconButton(
                        icon: Icon(
                          _isTorchOn ? Icons.flash_on : Icons.flash_off,
                          color: Colors.white,
                        ),
                        onPressed: () {
                          _controller.toggleTorch();
                          setState(() => _isTorchOn = !_isTorchOn);
                        },
                      ),
                      */
                    ],
                  ),
                ),
                const Spacer(),
                /*
                const Text(
                  'Align QR code within the frame',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: AppSpacing.xl),
                */
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: AppButton(
                    text: 'Type code instead',
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) => _ManualEntryDialog(
                          onSuccess: (visitor) {
                            debugPrint('Visitor validated: ${visitor['name']}');
                            // Show success sheet with visitor details
                            _showScanSuccess(visitor);
                          },
                        ),
                      );
                    },
                    variant: AppButtonVariant.outline,
                    backgroundColor: Colors.transparent,
                    textColor: Colors.white,
                    isFullWidth: true,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/*
class _CornerMarker extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.secondary500, width: 4),
          left: BorderSide(color: AppColors.secondary500, width: 4),
        ),
      ),
    );
  }
}
*/

class _ScanSuccessSheet extends StatefulWidget {
  final Map<String, dynamic> visitor;
  final VoidCallback onDismiss;

  const _ScanSuccessSheet({required this.visitor, required this.onDismiss});

  @override
  State<_ScanSuccessSheet> createState() => _ScanSuccessSheetState();
}

class _ScanSuccessSheetState extends State<_ScanSuccessSheet> {
  @override
  void initState() {
    super.initState();
    // Auto check-in when valid
    _autoCheckIn();
  }

  Future<void> _autoCheckIn() async {
    try {
      await SupabaseService().client
          .from('visitors')
          .update({
            'status': 'checked_in',
            'entry_time': DateTime.now().toIso8601String(),
          })
          .eq('id', widget.visitor['id']);
    } catch (e) {
      debugPrint('Auto check-in failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.visitor['name'] ?? 'Unknown';
    final code = widget.visitor['access_code'] ?? '---';

    final house = widget.visitor['profiles']?['houses'];
    final houseNumber = house?['house_number']?.toString() ?? '';
    final street = house?['streets'];
    final streetName = street != null
        ? '${street['name']} ${street['type']}'
        : '';
    final displayLocation = (houseNumber.isNotEmpty && streetName.isNotEmpty)
        ? '$houseNumber, $streetName'
        : (houseNumber.isNotEmpty ? 'Unit $houseNumber' : 'Unknown Location');

    final resident = widget.visitor['profiles'] != null
        ? widget.visitor['profiles']['full_name']
        : 'Unknown Resident';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.success,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check, color: Colors.white, size: 32),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Valid Passcode', style: AppTypography.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Visitor for $displayLocation',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          // Visitor Details Card
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primary100,
                  foregroundColor: AppColors.primary700,
                  child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?'),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: AppTypography.titleMedium),
                      Text('By: $resident', style: AppTypography.bodySmall),
                      Text('Code: $code', style: AppTypography.labelSmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            text: 'Done',
            onPressed: () {
              Navigator.pop(context);
              widget.onDismiss();
            },
            isFullWidth: true,
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _ManualEntryDialog extends StatefulWidget {
  final Function(Map<String, dynamic>) onSuccess;

  const _ManualEntryDialog({required this.onSuccess});

  @override
  State<_ManualEntryDialog> createState() => _ManualEntryDialogState();
}

class _ManualEntryDialogState extends State<_ManualEntryDialog> {
  final _codeController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _validateCode() async {
    final code = _codeController.text.trim().toUpperCase();
    if (code.length != 8) {
      setState(() => _error = 'Please enter an 8-character code');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final visitor = await SupabaseService().validateAccessCode(code);
      if (visitor != null) {
        if (mounted) {
          Navigator.pop(context); // Close dialog
          widget.onSuccess(visitor);
        }
      } else {
        if (mounted) {
          setState(() => _error = 'Invalid or expired code');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceAll('Exception: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Enter Passcode', style: AppTypography.titleLarge),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _codeController,
              keyboardType: TextInputType.text,
              maxLength: 8,
              textAlign: TextAlign.center,
              style: AppTypography.displaySmall.copyWith(
                letterSpacing: 8,
                fontWeight: FontWeight.bold,
              ),
              decoration: InputDecoration(
                counterText: '',
                hintText: 'ABCD1234',
                hintStyle: AppTypography.displaySmall.copyWith(
                  letterSpacing: 8,
                  color: context.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.3,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.md,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.primary600,
                    width: 2,
                  ),
                ),
                errorText: _error,
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              text: _isLoading ? 'Validating...' : 'Validate Code',
              onPressed: _isLoading ? null : _validateCode,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }
}
