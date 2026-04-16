import 'dart:io' show File;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_in/core/theme/theme_extension.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../widgets/buttons/app_button.dart';
import '../../../../core/services/supabase_service.dart';

class SubmitPaymentProofScreen extends StatefulWidget {
  // final String? paymentId;
  final String? prefillPurpose;
  final double? prefillAmount;

  const SubmitPaymentProofScreen({
    super.key,
    // this.invoiceId,
    this.prefillPurpose,
    this.prefillAmount,
  });

  @override
  State<SubmitPaymentProofScreen> createState() => _SubmitPaymentProofScreenState();
}

class _SubmitPaymentProofScreenState extends State<SubmitPaymentProofScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _addressController = TextEditingController();
  final _purposeController = TextEditingController();
  
  XFile? _proofImage;
  bool _isLoading = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadDefaultAddress();
    if (widget.prefillPurpose != null) {
      _purposeController.text = widget.prefillPurpose!;
    }
    if (widget.prefillAmount != null) {
      _amountController.text = widget.prefillAmount!.toStringAsFixed(0);
    }
  }

  Future<void> _loadDefaultAddress() async {
    final profile = await SupabaseService().getProfile();
    if (profile != null && profile['houses'] != null) {
      final house = profile['houses'];
      final street = house['streets'];
      final address = '${house['house_number']}, ${street['name']} ${street['type']}';
      setState(() {
        _addressController.text = address;
      });
    }
  }

  Future<void> _pickImage() async {
    debugPrint('Picking image...');
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
      );
      if (image != null) {
        debugPrint('Image picked: ${image.path}');
        setState(() {
          _proofImage = image;
        });
      } else {
        debugPrint('Image picking cancelled');
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e')),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_proofImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload a proof of payment image')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final bytes = await _proofImage!.readAsBytes();
      final proofUrl = await SupabaseService().uploadPaymentProof(
        bytes,
        _proofImage!.name,
      );

      await SupabaseService().submitPaymentProof(
        amount: double.parse(_amountController.text.replaceAll(',', '')),
        purpose: _purposeController.text.trim(),
        houseAddress: _addressController.text.trim(),
        proofUrl: proofUrl,
        paymentId: null, // widget.paymentId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment proof submitted successfully! Admin will verify soon.'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error submitting proof: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Submit Payment Proof'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Upload your bank transfer receipt or proof of payment below.',
                style: AppTypography.bodyMedium.copyWith(
                  color: context.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              
              _buildImagePicker(),
              
              const SizedBox(height: AppSpacing.xl),
              
              Text('Payment Details', style: AppTypography.titleMedium),
              const SizedBox(height: AppSpacing.md),
              
              TextFormField(
                controller: _amountController,
                decoration: const InputDecoration(
                  labelText: 'Amount Paid (NGN)',
                  prefixText: '₦ ',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Please enter the amount';
                  final cleanValue = value.replaceAll(',', '');
                  if (double.tryParse(cleanValue) == null) return 'Please enter a valid number';
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: 'House Address',
                  hintText: 'House 4, Palm Street',
                ),
                validator: (value) => value == null || value.isEmpty ? 'Please enter address' : null,
              ),
              const SizedBox(height: AppSpacing.md),
              
              TextFormField(
                controller: _purposeController,
                decoration: const InputDecoration(
                  labelText: 'Purpose of Payment',
                  hintText: 'e.g. March Service Charge',
                ),
                validator: (value) => value == null || value.isEmpty ? 'Please enter purpose' : null,
              ),
              
              const SizedBox(height: AppSpacing.xxl),
              
              AppButton(
                text: 'Submit Proof',
                isLoading: _isLoading,
                isFullWidth: true,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        color: context.theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: context.colorScheme.outline.withValues(alpha: 0.3),
        ),
      ),
      child: InkWell(
        onTap: _pickImage,
        borderRadius: BorderRadius.circular(12),
        child: _proofImage != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: kIsWeb
                        ? Image.network(
                            _proofImage!.path,
                            fit: BoxFit.cover,
                          )
                        : Image.file(
                            File(_proofImage!.path),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => const Center(
                              child: Icon(Icons.receipt_long, size: 48, color: AppColors.primary500),
                            ),
                          ),
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: CircleAvatar(
                      backgroundColor: Colors.black54,
                      child: IconButton(
                        icon: const Icon(Icons.edit, color: Colors.white),
                        onPressed: _pickImage,
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.add_a_photo_outlined,
                    size: 48,
                    color: AppColors.primary500,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Tap to upload receipt',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.primary500,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
