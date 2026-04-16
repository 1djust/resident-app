import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/buttons/app_button.dart';
import '../../../../widgets/inputs/app_text_field.dart';
import '../../../../core/services/supabase_service.dart';

import 'role_selection_screen.dart';
import 'pending_approval_screen.dart';

class UnitVerificationScreen extends StatefulWidget {
  final String? firstName;
  final String? lastName;
  final String? phone;
  final String? userId;
  final String? email;

  const UnitVerificationScreen({
    super.key,
    this.firstName,
    this.lastName,
    this.phone,
    this.userId,
    this.email,
  });

  @override
  State<UnitVerificationScreen> createState() => _UnitVerificationScreenState();
}

class _UnitVerificationScreenState extends State<UnitVerificationScreen> {
  final _nameController = TextEditingController();

  // Selection State
  String? _selectedStreetId;
  String? _selectedHouseId;

  // Data Lists
  List<Map<String, dynamic>> _streets = [];
  List<Map<String, dynamic>> _houses = []; // Dependent on street

  bool _isLoading = false;
  bool _isLoadingHouses = false;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    if (widget.firstName != null && widget.lastName != null) {
      _nameController.text = '${widget.firstName} ${widget.lastName}';
    }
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
      _selectedHouseId = null; // Reset house selection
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
    super.dispose();
  }

  Future<void> _verifyUnit() async {
    if (_selectedStreetId == null ||
        _selectedHouseId == null ||
        _nameController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please fill all fields')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      await SupabaseService().createProfile(
        {
          'full_name': _nameController.text.trim(),
          'house_id': _selectedHouseId, // Save house_id relation
          'role': 'resident', // Explicitly set role
          if (widget.phone != null) 'phone': widget.phone, // Save phone number
        },
        userId: widget.userId,
        email: widget.email,
      );

      // Create notification for admins
      await SupabaseService().notifyUsersByRoles(
        roles: ['property_manager', 'admin', 'estate_manager'],
        title: 'New Resident Request',
        message:
            '${_nameController.text.trim()} has requested access for a unit.',
        type: 'info',
      );

      setState(() {
        _isLoading = false;
        _isSuccess = true;
      });

      if (!mounted) return;

      // Delay to show success state before navigation
      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;

      // Navigate to PendingApprovalScreen
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const PendingApprovalScreen()),
      );
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isSuccess) return _buildSuccessView();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () async {
            final bool? confirm = await showDialog<bool>(
              context: context,
              builder: (BuildContext context) {
                return AlertDialog(
                  title: const Text('Sign Out'),
                  content: const Text('Are you sure you want to leave the application?'),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Sign Out', style: TextStyle(color: AppColors.error)),
                    ),
                  ],
                );
              },
            );

            if (confirm != true) return;

            await SupabaseService().client.auth.signOut();
            if (context.mounted) {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => const RoleSelectionScreen(),
                ),
              );
            }
          },
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Find your home',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Select your street and house number',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppTextField(
                        controller: _nameController,
                        label: 'Full Name',
                        hint: 'e.g. John Doe',
                        keyboardType: TextInputType.name,
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Street Dropdown
                      DropdownButtonFormField<String>(
                        decoration: InputDecoration(
                          labelText: 'Select Street',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(
                              color: AppColors.outline,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.md,
                          ),
                        ),
                        initialValue: _selectedStreetId,
                        items: _streets.map((street) {
                          return DropdownMenuItem<String>(
                            value: street['id'],
                            child: Text('${street['name']} ${street['type']}'),
                          );
                        }).toList(),
                        onChanged: (newValue) {
                          if (newValue != null) {
                            setState(() => _selectedStreetId = newValue);
                            _loadHouses(newValue);
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // House Dropdown
                      DropdownButtonFormField<String>(
                        decoration: InputDecoration(
                          labelText: 'Select House Number',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(
                              color: AppColors.outline,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.md,
                          ),
                        ),
                        initialValue: _selectedHouseId,
                        // Disable if no street selected or loading houses
                        items: _selectedStreetId == null || _isLoadingHouses
                            ? []
                            : _houses.map((house) {
                                return DropdownMenuItem<String>(
                                  value: house['id'],
                                  child: Text(house['house_number'] ?? ''),
                                );
                              }).toList(),
                        onChanged: _selectedStreetId == null
                            ? null
                            : (newValue) {
                                setState(() => _selectedHouseId = newValue);
                              },
                        hint: _isLoadingHouses
                            ? const Text('Loading houses...')
                            : const Text('Select House Number'),
                      ),

                      const Spacer(),
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        text: 'Verify Address',
                        onPressed: _verifyUnit,
                        isLoading: _isLoading,
                        isFullWidth: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSuccessView() {
    // Helper to get display names for success message
    final street = _streets.firstWhere(
      (s) => s['id'] == _selectedStreetId,
      orElse: () => {'name': '', 'type': ''},
    );
    final house = _houses.firstWhere(
      (h) => h['id'] == _selectedHouseId,
      orElse: () => {'house_number': ''},
    );

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: const BoxDecoration(
                  color: AppColors.warning,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.hourglass_top,
                  color: Colors.white,
                  size: 64,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Verification Pending',
                style: Theme.of(context).textTheme.headlineLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Your request for House ${house['house_number']}, ${street['name']} ${street['type']} has been sent for approval.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'You will have limited access until a property manager approves your request.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
