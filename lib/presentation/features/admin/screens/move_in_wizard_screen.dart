import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';

class MoveInWizardScreen extends StatefulWidget {
  const MoveInWizardScreen({super.key});

  @override
  State<MoveInWizardScreen> createState() => _MoveInWizardScreenState();
}

class _MoveInWizardScreenState extends State<MoveInWizardScreen> {
  int _currentStep = 0;
  final _formKey = GlobalKey<FormState>();

  // Form data
  String? _selectedStreetId;
  String? _selectedHouseId; // Replaces unit number for ID
  String? _houseNumberDisplay; // To show in review

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  DateTime? _moveInDate;

  // Data Lists
  List<Map<String, dynamic>> _streets = [];
  List<Map<String, dynamic>> _houses = [];
  bool _isLoadingHouses = false;

  @override
  void initState() {
    super.initState();
    _loadStreets();
  }

  Future<void> _loadStreets() async {
    final streets = await SupabaseService().getStreets();
    if (mounted) {
      setState(() {
        _streets = streets;
      });
    }
  }

  Future<void> _loadHouses(String streetId) async {
    setState(() {
      _isLoadingHouses = true;
      _houses = [];
      _selectedHouseId = null;
      _houseNumberDisplay = null;
    });

    final houses = await SupabaseService().getHouses(streetId);

    if (mounted) {
      setState(() {
        _houses = houses;
        _isLoadingHouses = false;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _completeMoveIn() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedStreetId == null || _selectedHouseId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select address')));
      return;
    }

    try {
      final supabase = SupabaseService().client;

      // Create profile
      // Using UUID for ID mainly for testing until proper Admin SDK is used
      final userId = DateTime.now().millisecondsSinceEpoch.toString();

      await supabase.from('profiles').insert({
        'id': userId,
        'role': 'resident',
        'full_name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'email': _emailController.text.trim(),
        'house_id': _selectedHouseId, // Link to house
        'is_active': true,
        'created_at': (_moveInDate ?? DateTime.now()).toIso8601String(),
      });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Resident ${_nameController.text} added successfully',
            ),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('New Resident Move-In'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: Stepper(
          currentStep: _currentStep,
          onStepContinue: () {
            if (_currentStep < 3) {
              setState(() => _currentStep++);
            } else {
              _completeMoveIn();
            }
          },
          onStepCancel: () {
            if (_currentStep > 0) {
              setState(() => _currentStep--);
            } else {
              Navigator.pop(context);
            }
          },
          steps: [
            // Step 1: Address Selection (Street & House)
            Step(
              title: const Text('Select Address'),
              content: Column(
                children: [
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _selectedStreetId,
                    decoration: const InputDecoration(
                      labelText: 'Street',
                      prefixIcon: Icon(Icons.edit_road),
                    ),
                    items: _streets.map((street) {
                      return DropdownMenuItem<String>(
                        value: street['id'],
                        child: Text(
                          '${street['name']} ${street['type']}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedStreetId = value);
                        _loadHouses(value);
                      }
                    },
                    validator: (value) =>
                        value == null ? 'Please select a street' : null,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _selectedHouseId,
                    decoration: const InputDecoration(
                      labelText: 'House Number',
                      prefixIcon: Icon(Icons.home),
                    ),
                    items: _selectedStreetId == null || _isLoadingHouses
                        ? []
                        : _houses.map((house) {
                            return DropdownMenuItem<String>(
                              value: house['id'],
                              child: Text(house['house_number']),
                            );
                          }).toList(),
                    onChanged: _selectedStreetId == null
                        ? null
                        : (value) {
                            final house = _houses.firstWhere(
                              (h) => h['id'] == value,
                            );
                            setState(() {
                              _selectedHouseId = value;
                              _houseNumberDisplay = house['house_number'];
                            });
                          },
                    validator: (value) =>
                        value == null ? 'Please select a house number' : null,
                    hint: _isLoadingHouses
                        ? const Text('Loading...')
                        : const Text('Select House Number'),
                  ),
                ],
              ),
              isActive: _currentStep >= 0,
            ),

            // Step 2: Resident Details
            Step(
              title: const Text('Resident Details'),
              content: Column(
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Full name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Email is required';
                      }
                      if (!RegExp(
                        r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                      ).hasMatch(value)) {
                        return 'Enter a valid email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: Icon(Icons.phone),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Phone number is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ListTile(
                    leading: const Icon(Icons.calendar_today),
                    title: Text(
                      _moveInDate == null
                          ? 'Select Move-In Date'
                          : 'Move-In: ${_moveInDate!.day}/${_moveInDate!.month}/${_moveInDate!.year}',
                    ),
                    trailing: const Icon(Icons.arrow_drop_down),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                      );
                      if (date != null) {
                        setState(() => _moveInDate = date);
                      }
                    },
                  ),
                ],
              ),
              isActive: _currentStep >= 1,
            ),

            // Step 3: Documents (Placeholder)
            Step(
              title: const Text('Upload Documents'),
              content: Column(
                children: [
                  _buildUploadPlaceholder('ID Document', Icons.badge),
                  const SizedBox(height: AppSpacing.sm),
                  _buildUploadPlaceholder('Lease Agreement', Icons.description),
                ],
              ),
              isActive: _currentStep >= 2,
            ),

            // Step 4: Review & Confirm
            Step(
              title: const Text('Review'),
              content: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Review Details', style: AppTypography.titleMedium),
                      const SizedBox(height: AppSpacing.sm),
                      _buildReviewRow(
                        'Street',
                        _streets.firstWhere(
                              (s) => s['id'] == _selectedStreetId,
                              orElse: () => {'name': 'N/A', 'type': ''},
                            )['name'] ??
                            'N/A',
                      ),
                      _buildReviewRow(
                        'House Number',
                        _houseNumberDisplay ?? 'N/A',
                      ),
                      _buildReviewRow('Name', _nameController.text),
                      _buildReviewRow('Email', _emailController.text),
                      _buildReviewRow('Phone', _phoneController.text),
                      _buildReviewRow(
                        'Move-In Date',
                        _moveInDate != null
                            ? '${_moveInDate!.day}/${_moveInDate!.month}/${_moveInDate!.year}'
                            : 'Not selected',
                      ),
                    ],
                  ),
                ),
              ),
              isActive: _currentStep >= 3,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadPlaceholder(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.outline),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(icon, color: context.colorScheme.onSurfaceVariant),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(label)),
          TextButton.icon(
            onPressed: () {
              // TODO: Implement file picker
            },
            icon: const Icon(Icons.upload_file, size: 16),
            label: const Text('Upload'),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: AppTypography.labelMedium.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: Text(value, style: AppTypography.bodyMedium)),
        ],
      ),
    );
  }
}
