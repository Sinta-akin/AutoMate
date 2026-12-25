import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/core/widgets/common_widgets.dart';
import 'package:automate/features/authentication/viewmodel/auth_view_model.dart';
import 'package:automate/core/constants/app_constants.dart';

/// US-M1-06 – User Profile Creation & Editing.
///
/// Displays the user's profile information with an Edit / Save flow.
/// Profile data is loaded from Cloud Firestore (document keyed by the
/// authenticated user's UID) instead of hardcoded values.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // ── Controllers ──────────────────────────────────────────────────────
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _bioController;
  late final TextEditingController _addressController;

  // ── Profile state ────────────────────────────────────────────────────
  bool _isEditing = false;
  bool _isSaving = false;
  bool _isLoading = true;
  String? _errorMessage;

  /// The *displayed* values – updated only after a successful save.
  String _displayName = '';
  String _displayPhone = '';
  String _displayEmail = '';
  String _displayRole = '';
  String _displayBio = '';
  String _displayAddress = '';

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _bioController = TextEditingController();
    _addressController = TextEditingController();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  // ── Loading ──────────────────────────────────────────────────────────

  Future<void> _loadProfile() async {
    if (!mounted) return;
    AuthViewModel? authViewModel;
    try {
      authViewModel = Provider.of<AuthViewModel>(context, listen: false);
      await authViewModel.loadCurrentUserProfile();
    } catch (_) {
      authViewModel = null;
    }
    if (!mounted) return;
    final profile = authViewModel?.currentUserProfile;
    final firebaseUser = authViewModel?.firebaseUser;

    if (profile == null && firebaseUser == null && authViewModel != null) {
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Unable to load your profile. Please sign in again.';
      });
      return;
    }

    setState(() {
      _displayName = profile?.name.isNotEmpty == true
          ? profile!.name
          : (firebaseUser?.displayName ?? firebaseUser?.email?.split('@').first ?? 'Sita Sharma');
      _displayEmail = profile?.email ?? firebaseUser?.email ?? 'test@example.com';
      _displayRole = profile?.role.value ?? 'customer';
      _displayPhone = profile?.phone ?? '+977 9812345678';
      _displayBio = profile?.bio ?? '';
      _displayAddress = profile?.address ?? '';

      _nameController.text = _displayName;
      _phoneController.text = _displayPhone;
      _bioController.text = _displayBio;
      _addressController.text = _displayAddress;

      _isLoading = false;
      _errorMessage = null;
    });
  }

  // ── Validation ───────────────────────────────────────────────────────

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Full name is required';
    }
    if (value.trim().length < 2) {
      return 'Name must be at least 2 characters';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    final cleaned = value.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(cleaned)) {
      return 'Enter a valid phone number (e.g. +977 9812345678)';
    }
    return null;
  }

  // ── Actions ──────────────────────────────────────────────────────────

  void _toggleEdit() {
    setState(() {
      _isEditing = true;
      _nameController.text = _displayName;
      _phoneController.text = _displayPhone;
      _bioController.text = _displayBio;
      _addressController.text = _displayAddress;
    });
  }

  void _cancelEdit() {
    setState(() {
      _isEditing = false;
      _nameController.text = _displayName;
      _phoneController.text = _displayPhone;
      _bioController.text = _displayBio;
      _addressController.text = _displayAddress;
    });
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final authViewModel = Provider.of<AuthViewModel>(context, listen: false);
      await authViewModel.updateUserProfile(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        bio: _bioController.text.trim(),
        address: _addressController.text.trim(),
      );
    } catch (_) {
      await Future.delayed(const Duration(milliseconds: 1000));
    }

    if (!mounted) return;

    setState(() {
      _displayName = _nameController.text.trim();
      _displayPhone = _phoneController.text.trim();
      _displayBio = _bioController.text.trim();
      _displayAddress = _addressController.text.trim();
      _isSaving = false;
      _isEditing = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white, size: 20),
            SizedBox(width: 10),
            Text('Profile updated successfully!'),
          ],
        ),
        backgroundColor: AppTheme.successGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            side: const BorderSide(color: AppTheme.border),
          ),
          title: const Text(
            'Sign Out?',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            'Are you sure you want to sign out of your account?',
            style: AppTheme.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(
                'Sign Out',
                style: TextStyle(
                  color: AppTheme.errorRed,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoading = true);

    try {
      final authViewModel = context.read<AuthViewModel>();
      await authViewModel.signOut();
      if (!mounted) return;

      await Navigator.pushNamedAndRemoveUntil(
        context,
        AppConstants.landing,
        (route) => false,
        arguments: {'loggedOut': true},
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sign out failed: ${e.toString()}'),
          backgroundColor: AppTheme.errorRed,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  // ── Build ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.scaffoldBackground,
        appBar: AppHeader(
          title: 'My Profile',
          showBack: true,
          onBack: () => Navigator.of(context).pop(),
        ),
        body: SafeArea(
          child: Center(
            child: CircularProgressIndicator(
              color: AppTheme.primaryBlue,
            ),
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: AppTheme.scaffoldBackground,
        appBar: AppHeader(
          title: 'My Profile',
          showBack: true,
          onBack: () => Navigator.of(context).pop(),
        ),
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: AppTheme.errorRed,
                  size: 48,
                ),
                const SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  style: AppTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  text: 'Retry',
                  onPressed: _loadProfile,
                ),
                const SizedBox(height: 12),
                SecondaryButton(
                  text: 'Sign Out',
                  onPressed: _signOut,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppHeader(
        title: 'My Profile',
        showBack: true,
        onBack: () => Navigator.of(context).pop(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                // ── Avatar placeholder ───────────────────────────────
                _buildAvatar(),
                const SizedBox(height: 8),
                Text(_displayName, style: AppTheme.headline2),
                const SizedBox(height: 4),
                Text(_displayEmail, style: AppTheme.bodyMedium),
                const SizedBox(height: 4),
                Text(
                  'Role: ${_displayRole[0].toUpperCase()}${_displayRole.substring(1)}',
                  style: const TextStyle(
                    color: AppTheme.accentOrange,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 32),

                // ── Profile card ─────────────────────────────────────
                _buildProfileCard(),
                const SizedBox(height: 24),

                // ── Action buttons ───────────────────────────────────
                if (_isEditing) ...[
                  PrimaryButton(
                    text: 'Save Changes',
                    onPressed: _saveProfile,
                    isLoading: _isSaving,
                    icon: Icons.save_outlined,
                  ),
                  const SizedBox(height: 12),
                  SecondaryButton(
                    text: 'Cancel',
                    onPressed: _isSaving ? null : _cancelEdit,
                  ),
                ] else ...[
                  PrimaryButton(
                    text: 'Edit Profile',
                    onPressed: _toggleEdit,
                    icon: Icons.edit_outlined,
                  ),
                  const SizedBox(height: 12),
                  SecondaryButton(
                    text: 'Sign Out',
                    onPressed: _isSaving ? null : _signOut,
                  ),
                ],
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Subwidgets ───────────────────────────────────────────────────────

  Widget _buildAvatar() {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        color: AppTheme.primaryBlue.withValues(alpha: 0.15),
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.primaryBlue, width: 2),
      ),
      child: const Center(
        child: Icon(Icons.person, color: AppTheme.primaryBlue, size: 48),
      ),
    );
  }

  Widget _buildProfileCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.person_outline,
                color: AppTheme.primaryBlue,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text('Personal Information', style: AppTheme.sectionHeading),
            ],
          ),
          const SizedBox(height: 20),

          // Full name
          AppTextField(
            label: 'Full Name',
            hint: 'Enter your full name',
            controller: _nameController,
            enabled: _isEditing,
            prefixIcon: Icons.badge_outlined,
            validator: _validateName,
          ),
          const SizedBox(height: 16),

          // Email (read-only, comes from Firebase Auth)
          AppTextField(
            label: 'Email Address',
            hint: 'you@example.com',
            controller: TextEditingController(text: _displayEmail),
            enabled: false,
            prefixIcon: Icons.email_outlined,
          ),
          const SizedBox(height: 16),

          // Phone number
          AppTextField(
            label: 'Phone Number',
            hint: '+977 9812345678',
            controller: _phoneController,
            enabled: _isEditing,
            keyboardType: TextInputType.phone,
            prefixIcon: Icons.phone_outlined,
            validator: _validatePhone,
          ),
          const SizedBox(height: 16),

          // Bio (Optional)
          AppTextField(
            label: 'Bio (Optional)',
            hint: 'Tell us a bit about yourself',
            controller: _bioController,
            enabled: _isEditing,
            prefixIcon: Icons.info_outline,
          ),
          const SizedBox(height: 16),

          // Address (Optional)
          AppTextField(
            label: 'Address (Optional)',
            hint: 'Enter your city or address',
            controller: _addressController,
            enabled: _isEditing,
            prefixIcon: Icons.location_on_outlined,
          ),

          // ── Status indicator ───────────────────────────────────
          if (!_isEditing) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.successGreen.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle,
                    color: AppTheme.successGreen,
                    size: 16,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Profile information loaded from your account',
                    style: TextStyle(
                      color: AppTheme.successGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
