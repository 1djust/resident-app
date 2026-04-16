import 'package:just_in/core/theme/theme_extension.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../widgets/buttons/app_button.dart';
import '../../../../widgets/cards/app_card.dart';
import '../../../../core/services/supabase_service.dart';
import '../../onboarding/screens/role_selection_screen.dart';
import 'emergency_contacts_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _profile;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    Map<String, dynamic>? profile = await SupabaseService().getProfile();
    
    // Auto-correct the admin's name in the database if it's wrong
    final email = profile?['email'] ?? SupabaseService().client.auth.currentUser?.email;
    if (email == 'justusolawole@gmail.com' && profile?['full_name'] != 'Justus') {
      try {
        await SupabaseService().updateProfile('Justus');
        profile = await SupabaseService().getProfile(); // Fetch updated profile
      } catch (e) {
        debugPrint('Failed to auto-correct admin name: $e');
      }
    }

    if (mounted) {
      setState(() {
        _profile = profile;
        _isLoading = false;
      });
    }
  }

  Future<void> _handleLogout(BuildContext context) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Log Out'),
          content: const Text('Are you sure you want to leave the application?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Log Out', style: TextStyle(color: AppColors.error)),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await SupabaseService().signOut();
      if (!context.mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const RoleSelectionScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
    }
  }

  Future<void> _showEditNameDialog() async {
    final role = _profile?['role']?.toString() ?? 'resident';
    final isAdmin = role == 'admin' || role == 'estate_manager' || role == 'property_manager';

    if (isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Administrators cannot change their registered name.')),
      );
      return;
    }

    final nameController = TextEditingController(text: _profile?['full_name']);

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Name'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Full Name',
            hintText: 'Enter your full name',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      final newName = nameController.text.trim();
      if (newName.isEmpty) return;

      setState(() => _isLoading = true);
      try {
        await SupabaseService().updateProfile(newName);
        await _fetchProfile();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error updating name: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final role = _profile?['role']?.toString() ?? 'resident';
    final isAdmin = role == 'admin' ||
        role == 'estate_manager' ||
        role == 'property_manager';

    return Scaffold(
      appBar: AppBar(title: const Text('Profile'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            _buildProfileHeader(isAdmin),
            const SizedBox(height: AppSpacing.xl),
            _buildSectionTitle('Account'),
            if (!isAdmin) // Hide Personal Information for admins
              _buildSettingsItem(
                icon: Icons.person_outline,
                title: 'Personal Information',
                onTap: _showEditNameDialog,
              ),
            if (!isAdmin)
              _buildSettingsItem(
                icon: Icons.contact_emergency_outlined,
                title: 'Emergency Contacts',
                subtitle: 'Manage contacts to notify',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (context) => const EmergencyContactsScreen()),
                  );
                },
              ),
            _buildSettingsItem(
              icon: Icons.settings_outlined,
              title: 'Preferences',
              onTap: () {},
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildSectionTitle('Support'),
            _buildSettingsItem(
              icon: Icons.help_outline,
              title: 'Help Center',
              onTap: () {},
            ),
            _buildSettingsItem(
              icon: Icons.info_outline,
              title: 'About JustIn',
              onTap: () {},
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              text: 'Log Out',
              variant: AppButtonVariant.outline,
              isFullWidth: true,
              icon: const Icon(Icons.logout_rounded, color: AppColors.error),
              textColor: AppColors.error,
              onPressed: () => _handleLogout(context),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Version 1.0.0',
              style: AppTypography.labelSmall.copyWith(
                color: context.colorScheme.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader(bool isAdmin) {
    final fullName = _profile?['full_name'] ?? 'User';
    final email = _profile?['email'] ?? SupabaseService().client.auth.currentUser?.email ?? '';
    final house = _profile?['houses'];
    final houseNumber = house?['house_number'] ?? '';
    final street = house?['streets'];
    final streetName = street != null ? '${street['name']} ${street['type']}' : '';

    final rawRole = _profile?['role']?.toString().replaceAll('_', ' ') ?? 'User';
    final capitalizedRole = rawRole
        .split(' ')
        .map((word) => word.isNotEmpty ? word[0].toUpperCase() + word.substring(1) : '')
        .join(' ');

    // Prioritize Role for Admins, Address for Residents
    final location = (houseNumber.isNotEmpty && streetName.isNotEmpty && !isAdmin)
        ? '$houseNumber, $streetName'
        : capitalizedRole;

    final initials = fullName.isNotEmpty ? fullName.substring(0, 1).toUpperCase() : 'U';

    return Column(
      children: [
        Stack(
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.primary100,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  initials,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary700,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(fullName, style: AppTypography.headlineSmall),
        if (email.isNotEmpty) ...[
          Text(
            email,
            style: AppTypography.bodySmall.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        Text(
          location,
          style: AppTypography.bodyMedium.copyWith(
            color: context.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          Text(
            title.toUpperCase(),
            style: AppTypography.labelSmall.copyWith(
              fontWeight: FontWeight.bold,
              color: context.colorScheme.outline,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: context.theme.scaffoldBackgroundColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: context.colorScheme.onSurfaceVariant, size: 20),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTypography.bodyLarge),
                      if (subtitle != null)
                        Text(
                          subtitle,
                          style: AppTypography.bodySmall.copyWith(
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: context.colorScheme.outline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
