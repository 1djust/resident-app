import 'package:flutter/material.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

class AddressManagementScreen extends StatefulWidget {
  const AddressManagementScreen({super.key});

  @override
  State<AddressManagementScreen> createState() =>
      _AddressManagementScreenState();
}

class _AddressManagementScreenState extends State<AddressManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final SupabaseService _supabaseService = SupabaseService();

  // Streets Data
  List<Map<String, dynamic>> _streets = [];
  bool _isLoadingStreets = true;

  // Houses Data
  List<Map<String, dynamic>> _houses = [];
  bool _isLoadingHouses = false;
  String? _selectedStreetId;
  String? _selectedStreetName; // For display

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadStreets();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadStreets() async {
    setState(() => _isLoadingStreets = true);
    final streets = await _supabaseService.getStreets(onlyActive: false);
    if (mounted) {
      setState(() {
        _streets = streets;
        _isLoadingStreets = false;
      });
    }
  }

  Future<void> _loadHouses(String streetId) async {
    setState(() {
      _isLoadingHouses = true;
      _houses = []; // Clear previous houses while loading
    });
    final houses = await _supabaseService.getHouses(
      streetId,
      onlyActive: false,
    );
    if (mounted) {
      setState(() {
        _houses = houses;
        _isLoadingHouses = false;
      });
    }
  }

  // --- Street Actions ---

  Future<void> _addOrEditStreet({Map<String, dynamic>? street}) async {
    final isEditing = street != null;
    final nameController = TextEditingController(text: street?['name']);
    final houseNumberController = TextEditingController();

    // Simple types dropdown could be good, but text for now is flexible
    final types = [
      'Road',
      'Street',
      'Close',
      'Lane',
      'Drive',
      'Avenue',
      'Crescent',
    ];
    String selectedType = types.contains(street?['type'])
        ? street!['type']
        : 'Road';

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isEditing ? 'Edit Street' : 'Add New Street'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Street Name'),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: selectedType,
              decoration: const InputDecoration(labelText: 'Type'),
              items: types
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (val) => selectedType = val!,
            ),
            if (!isEditing) ...[
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: houseNumberController,
                decoration: const InputDecoration(
                  labelText: 'Initial House Number (Optional)',
                  hintText: 'e.g., 1',
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isNotEmpty) {
                Navigator.pop(dialogContext);
                try {
                  if (isEditing) {
                    await _supabaseService.updateStreet(
                      street['id'],
                      nameController.text.trim(),
                      selectedType,
                    );
                  } else {
                    final newStreetId = await _supabaseService.addStreet(
                      nameController.text.trim(),
                      selectedType,
                    );

                    // Add initial house if provided
                    if (houseNumberController.text.isNotEmpty) {
                      await _supabaseService.addHouse(
                        newStreetId,
                        houseNumberController.text.trim(),
                      );
                    }
                  }
                  _loadStreets();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Street ${isEditing ? 'updated' : 'added'} successfully',
                      ),
                      backgroundColor: AppColors.success,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.adminPrimary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleStreet(String id, bool currentStatus) async {
    try {
      await _supabaseService.toggleStreetStatus(id, !currentStatus);
      _loadStreets();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
      );
    }
  }

  // --- House Actions ---

  Future<void> _addOrEditHouse({Map<String, dynamic>? house}) async {
    if (_selectedStreetId == null) return;

    final isEditing = house != null;
    final numberController = TextEditingController(
      text: house?['house_number'],
    );

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isEditing ? 'Edit House Number' : 'Add House Number'),
        content: TextField(
          controller: numberController,
          decoration: const InputDecoration(
            labelText: 'House Number (e.g., 12A)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (numberController.text.isNotEmpty) {
                Navigator.pop(dialogContext);
                try {
                  if (isEditing) {
                    await _supabaseService.updateHouse(
                      house['id'],
                      numberController.text.trim(),
                    );
                  } else {
                    await _supabaseService.addHouse(
                      _selectedStreetId!,
                      numberController.text.trim(),
                    );
                  }
                  _loadHouses(_selectedStreetId!);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'House ${isEditing ? 'updated' : 'added'} successfully',
                      ),
                      backgroundColor: AppColors.success,
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.adminPrimary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleHouse(String id, bool currentStatus) async {
    if (_selectedStreetId == null) return;
    try {
      await _supabaseService.toggleHouseStatus(id, !currentStatus);
      _loadHouses(_selectedStreetId!);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Address Management'),
        backgroundColor: AppColors.adminPrimary,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Streets'),
            Tab(text: 'Houses'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildStreetsTab(), _buildHousesTab()],
      ),
    );
  }

  Widget _buildStreetsTab() {
    if (_isLoadingStreets) {
      return const Center(child: CircularProgressIndicator());
    }

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          ElevatedButton.icon(
            onPressed: () => _addOrEditStreet(),
            icon: const Icon(Icons.add),
            label: const Text('Add New Street'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.adminPrimary,
              foregroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: ListView.separated(
              itemCount: _streets.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final street = _streets[index];
                final isActive = street['is_active'] as bool;
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.edit_road),
                    title: Text(
                      '${street['name']} ${street['type']}',
                      style: AppTypography.titleMedium.copyWith(
                        color: isActive ? null : AppColors.textTertiary,
                        decoration: isActive
                            ? null
                            : TextDecoration.lineThrough,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            isActive ? Icons.visibility : Icons.visibility_off,
                            color: isActive
                                ? AppColors.success
                                : AppColors.textTertiary,
                          ),
                          onPressed: () =>
                              _toggleStreet(street['id'], isActive),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.edit,
                            color: AppColors.adminPrimary,
                          ),
                          onPressed: () => _addOrEditStreet(street: street),
                        ),
                        IconButton(
                          icon: const Icon(Icons.arrow_forward_ios, size: 16),
                          onPressed: () {
                            setState(() {
                              _selectedStreetId = street['id'];
                              _selectedStreetName =
                                  '${street['name']} ${street['type']}';
                            });
                            _tabController.animateTo(1); // Switch to Houses tab
                            _loadHouses(street['id']);
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHousesTab() {
    if (_selectedStreetId == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.arrow_back,
              size: 64,
              color: AppColors.textTertiary,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Select a Street from the Streets tab first',
              style: AppTypography.titleMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ElevatedButton(
              onPressed: () => _tabController.animateTo(0),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.adminPrimary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Go to Streets'),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => _tabController.animateTo(0),
              ),
              Expanded(
                child: Text(
                  'Managing: $_selectedStreetName',
                  style: AppTypography.titleLarge,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const Divider(),
          ElevatedButton.icon(
            onPressed: () => _addOrEditHouse(),
            icon: const Icon(Icons.add),
            label: const Text('Add House Number'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.adminPrimary,
              foregroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _isLoadingHouses
              ? const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              : Expanded(
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3, // 3 columns for house numbers
                          childAspectRatio: 2,
                          crossAxisSpacing: AppSpacing.sm,
                          mainAxisSpacing: AppSpacing.sm,
                        ),
                    itemCount: _houses.length,
                    itemBuilder: (context, index) {
                      final house = _houses[index];
                      final isActive = house['is_active'] as bool;
                      return InkWell(
                        onTap: () => _addOrEditHouse(house: house),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isActive
                                ? Colors.white
                                : AppColors.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isActive
                                  ? AppColors.outline
                                  : AppColors.textTertiary,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Stack(
                            children: [
                              Center(
                                child: Text(
                                  house['house_number'],
                                  style: AppTypography.titleMedium.copyWith(
                                    decoration: isActive
                                        ? null
                                        : TextDecoration.lineThrough,
                                    color: isActive
                                        ? AppColors.textPrimary
                                        : AppColors.textTertiary,
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 0,
                                top: 0,
                                child: IconButton(
                                  iconSize: 16,
                                  padding: EdgeInsets.zero,
                                  icon: Icon(
                                    isActive
                                        ? Icons.visibility
                                        : Icons.visibility_off,
                                    color: isActive
                                        ? AppColors.textSecondary
                                        : AppColors.textTertiary,
                                  ),
                                  onPressed: () =>
                                      _toggleHouse(house['id'], isActive),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ],
      ),
    );
  }
}
