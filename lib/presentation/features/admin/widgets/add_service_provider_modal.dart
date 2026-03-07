import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class AddServiceProviderModal extends StatefulWidget {
  const AddServiceProviderModal({super.key});

  @override
  State<AddServiceProviderModal> createState() =>
      _AddServiceProviderModalState();
}

class _AddServiceProviderModalState extends State<AddServiceProviderModal> {
  final _formKey = GlobalKey<FormState>();
  final _supabase = Supabase.instance.client;

  String _companyName = '';
  String _category = 'Plumber';
  String _contactPerson = '';
  String _phone = '';
  String _email = '';
  bool _isLoading = false;

  final List<String> _categories = [
    'Plumber',
    'Electrician',
    'Carpenter',
    'Pest Control',
    'Cleaner',
    'Painter',
    'Other'
  ];

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() => _isLoading = true);

    try {
      await _supabase.from('service_providers').insert({
        'company_name': _companyName,
        'category': _category,
        'contact_person': _contactPerson.isNotEmpty ? _contactPerson : null,
        'phone': _phone,
        'email': _email.isNotEmpty ? _email : null,
        'is_active': true,
      });

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Maintenance Trader onboarded successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error onboarding trader: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: AppSpacing.lg,
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Onboard Maintenance Trader',
                style: AppTypography.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Company/Trader Name *',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Required field' : null,
                onSaved: (value) => _companyName = value ?? '',
              ),
              const SizedBox(height: AppSpacing.md),
              
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category *',
                  border: OutlineInputBorder(),
                ),
                items: _categories.map((cat) {
                  return DropdownMenuItem(
                    value: cat,
                    child: Text(cat),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _category = value);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Contact Person (Optional)',
                  border: OutlineInputBorder(),
                ),
                onSaved: (value) => _contactPerson = value ?? '',
              ),
              const SizedBox(height: AppSpacing.md),
              
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Phone Number *',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Required field' : null,
                onSaved: (value) => _phone = value ?? '',
              ),
              const SizedBox(height: AppSpacing.md),
              
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Email Address (Optional)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
                onSaved: (value) => _email = value ?? '',
              ),
              const SizedBox(height: AppSpacing.xl),
              
              ElevatedButton(
                onPressed: _isLoading ? null : _submitForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.adminPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Save & Onboard Trader'),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
