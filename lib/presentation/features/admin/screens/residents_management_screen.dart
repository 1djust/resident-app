import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../widgets/loading/skeleton_loader.dart';
import '../../../../widgets/feedback/empty_state.dart';
import 'resident_detail_screen.dart';
import 'move_in_wizard_screen.dart';

class ResidentsManagementScreen extends StatefulWidget {
  const ResidentsManagementScreen({super.key});

  @override
  State<ResidentsManagementScreen> createState() =>
      _ResidentsManagementScreenState();
}

class _ResidentsManagementScreenState extends State<ResidentsManagementScreen> {
  String _searchQuery = '';
  String _selectedStreetId = 'all'; // Changed from _selectedBuilding
  String _selectedStatus = 'all';
  List<Map<String, dynamic>> _residents = [];
  List<Map<String, dynamic>> _streets = []; // For filtering
  bool _isLoading = true;
  int _loadedCount = 25;

  @override
  void initState() {
    super.initState();
    _loadStreets();
    _loadResidents();
  }

  Future<void> _loadStreets() async {
    final streets = await SupabaseService().getStreets();
    if (mounted) {
      setState(() => _streets = streets);
    }
  }

  Future<void> _loadResidents() async {
    setState(() => _isLoading = true);

    try {
      final supabase = SupabaseService().client;
      var query = supabase
          .from('profiles')
          .select(
            '*, houses(house_number, streets(id, name, type))',
          ) // Updated query
          .eq('role', 'resident');

      // Apply filters
      if (_selectedStatus == 'active') {
        query = query.eq('is_active', true);
      } else if (_selectedStatus == 'inactive') {
        query = query.eq('is_active', false);
      }

      final response = await query
          .order('created_at', ascending: false)
          .limit(_loadedCount);

      setState(() {
        _residents = List<Map<String, dynamic>>.from(response);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading residents: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredResidents {
    var filtered = _residents;

    // Search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((resident) {
        final name = resident['full_name']?.toString().toLowerCase() ?? '';
        final email = resident['email']?.toString().toLowerCase() ?? '';
        final phone = resident['phone']?.toString().toLowerCase() ?? '';
        final query = _searchQuery.toLowerCase();

        return name.contains(query) ||
            email.contains(query) ||
            phone.contains(query);
      }).toList();
    }

    // Street filter
    if (_selectedStreetId != 'all') {
      filtered = filtered.where((resident) {
        final house = resident['houses'];
        if (house == null) return false;
        final street = house['streets'];
        if (street == null) return false;
        return street['id'] == _selectedStreetId;
      }).toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Residents'),
        backgroundColor: AppColors.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download),
            tooltip: 'Export to CSV',
            onPressed: () async {
              try {
                // 1. Prepare Data
                List<List<dynamic>> rows = [];
                // Header
                rows.add([
                  'Full Name',
                  'Email',
                  'Phone',
                  'Address',
                  'Status',
                  'Move In Date',
                ]);

                // Rows
                for (var resident in _filteredResidents) {
                  final house = resident['houses'];
                  final street = house?['streets'];
                  final address = house != null
                      ? '${house['house_number']} ${street?['name'] ?? ''} ${street?['type'] ?? ''}'
                      : 'N/A';

                  rows.add([
                    resident['full_name'] ?? '',
                    resident['email'] ?? '',
                    resident['phone'] ?? '',
                    address,
                    resident['is_active'] == true ? 'Active' : 'Inactive',
                    resident['created_at'] ?? '',
                  ]);
                }

                // 2. Convert to CSV
                String csvData = const ListToCsvConverter().convert(rows);

                // 3. Save to File
                final directory = await getTemporaryDirectory();
                final path = '${directory.path}/residents_export.csv';
                final file = File(path);
                await file.writeAsString(csvData);

                // 4. Share File
                await Share.shareXFiles([
                  XFile(path),
                ], text: 'Residents List Export');
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error exporting CSV: $e'),
                    backgroundColor: AppColors.error,
                  ),
                );
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const MoveInWizardScreen()),
          ).then((_) => _loadResidents());
        },
        backgroundColor: AppColors.adminCTA,
        icon: const Icon(Icons.person_add),
        label: const Text('New Resident'),
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by name, email, or phone',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: context.theme.scaffoldBackgroundColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),

          // Filter Chips
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xxs,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All Streets', 'all', _selectedStreetId, (
                    value,
                  ) {
                    setState(() => _selectedStreetId = value);
                  }),
                  const SizedBox(width: AppSpacing.xxs),
                  // Dynamic Street Chips
                  ..._streets.map((street) {
                    return Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xxs),
                      child: _buildFilterChip(
                        '${street['name']}',
                        street['id'],
                        _selectedStreetId,
                        (value) => setState(() => _selectedStreetId = value),
                      ),
                    );
                  }),
                  const SizedBox(width: AppSpacing.sm), // Separator
                  _buildFilterChip('All Status', 'all', _selectedStatus, (
                    value,
                  ) {
                    setState(() => _selectedStatus = value);
                    _loadResidents();
                  }),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildFilterChip('Active', 'active', _selectedStatus, (
                    value,
                  ) {
                    setState(() => _selectedStatus = value);
                    _loadResidents();
                  }),
                  const SizedBox(width: AppSpacing.xxs),
                  _buildFilterChip('Inactive', 'inactive', _selectedStatus, (
                    value,
                  ) {
                    setState(() => _selectedStatus = value);
                    _loadResidents();
                  }),
                ],
              ),
            ),
          ),

          // Stats Bar
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  'Total',
                  '${_residents.length}',
                  AppColors.adminPrimary,
                ),
                _buildStatItem(
                  'Active',
                  '${_residents.where((r) => r['is_active'] == true).length}',
                  AppColors.success,
                ),
                _buildStatItem(
                  'Filtered',
                  '${_filteredResidents.length}',
                  context.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),

          // Residents List
          Expanded(
            child: _isLoading
                ? const SkeletonListScreen(cardCount: 5, statCount: 0)
                : _filteredResidents.isEmpty
                ? (_searchQuery.isNotEmpty
                      ? EmptyStateWidget.searchResults()
                      : EmptyStateWidget.residents())
                : RefreshIndicator(
                    onRefresh: _loadResidents,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      itemCount: _filteredResidents.length + 1,
                      itemBuilder: (context, index) {
                        if (index == _filteredResidents.length) {
                          return _buildLoadMoreButton();
                        }
                        final resident = _filteredResidents[index];
                        return _buildResidentCard(resident);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    String value,
    String currentValue,
    Function(String) onSelected,
  ) {
    final isSelected = currentValue == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(value),
      backgroundColor: context.theme.scaffoldBackgroundColor,
      selectedColor: AppColors.adminPrimary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : context.colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        fontSize: 12,
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: AppTypography.titleLarge.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildResidentCard(Map<String, dynamic> resident) {
    final isActive = resident['is_active'] == true;
    final house = resident['houses'];
    final street = house?['streets'];

    final houseNumber = house?['house_number'] ?? 'N/A';
    final streetName = street != null
        ? '${street['name']} ${street['type']}'
        : 'No Address';

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  ResidentDetailScreen(residentId: resident['id']),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: isActive
                        ? AppColors.adminPrimary
                        : context.colorScheme.outline,
                    child: Text(
                      (resident['full_name'] ?? 'R')[0].toUpperCase(),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                resident['full_name'] ?? 'Unknown',
                                style: AppTypography.titleMedium,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xxs,
                                vertical: AppSpacing.xxxs,
                              ),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? AppColors.success.withValues(alpha: 0.1)
                                    : AppColors.error.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm,
                                ),
                              ),
                              child: Text(
                                isActive ? 'Active' : 'Inactive',
                                style: AppTypography.labelSmall.copyWith(
                                  color: isActive
                                      ? AppColors.success
                                      : AppColors.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxxs),
                        Text(
                          '$houseNumber, $streetName',
                          style: AppTypography.bodySmall.copyWith(
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Icon(Icons.email, size: 14, color: context.colorScheme.onSurfaceVariant),
                  const SizedBox(width: AppSpacing.xxxs),
                  Expanded(
                    child: Text(
                      resident['email'] ?? 'No email',
                      style: AppTypography.labelSmall.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(Icons.phone, size: 14, color: context.colorScheme.onSurfaceVariant),
                  const SizedBox(width: AppSpacing.xxxs),
                  Text(
                    resident['phone'] ?? 'No phone',
                    style: AppTypography.labelSmall.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadMoreButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: TextButton(
        onPressed: () {
          setState(() => _loadedCount += 25);
          _loadResidents();
        },
        child: const Text('Load More'),
      ),
    );
  }
}
