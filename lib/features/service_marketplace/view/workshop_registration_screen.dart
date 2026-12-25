import 'package:flutter/material.dart';

import 'package:automate/core/constants/app_constants.dart';
import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/core/widgets/common_widgets.dart';
import 'package:automate/features/service_marketplace/constants/service_marketplace_constants.dart';
import 'package:automate/features/service_marketplace/model/workshop_model.dart';
import 'package:automate/features/service_marketplace/repository/workshop_repository.dart';
import 'package:automate/features/service_marketplace/view/widgets/working_days_selector.dart';
import 'package:automate/features/service_marketplace/view/widgets/working_hours_picker.dart';
import 'package:automate/features/service_marketplace/viewmodel/workshop_registration_viewmodel.dart';

/// Screen for registering a new workshop profile (US-M3-25 A/B) or editing
/// an existing workshop profile (US-M3-25 D).
class WorkshopRegistrationScreen extends StatefulWidget {
  final WorkshopModel? existingWorkshop;
  final WorkshopRepository? repository;

  const WorkshopRegistrationScreen({
    super.key,
    this.existingWorkshop,
    this.repository,
  });

  @override
  State<WorkshopRegistrationScreen> createState() =>
      _WorkshopRegistrationScreenState();
}

class _WorkshopRegistrationScreenState
    extends State<WorkshopRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _phoneController;
  late final WorkshopRegistrationViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingWorkshop;
    _nameController = TextEditingController(text: existing?.workshopName ?? '');
    _addressController = TextEditingController(text: existing?.address ?? '');
    _phoneController = TextEditingController(text: existing?.phoneNumber ?? '');

    _viewModel = WorkshopRegistrationViewModel(
      repository: widget.repository,
      existingWorkshop: existing,
    );
    _viewModel.checkAuthorization();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool isOpening}) async {
    final initial = isOpening
        ? (_viewModel.openingTime ?? const TimeOfDay(hour: 9, minute: 0))
        : (_viewModel.closingTime ?? const TimeOfDay(hour: 18, minute: 0));

    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) {
        return Theme(
          data: AppTheme.light().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primaryBlue,
              onPrimary: AppTheme.textPrimary,
              surface: AppTheme.surface,
              onSurface: AppTheme.textPrimary,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked == null || !mounted) return;
    if (isOpening) {
      _viewModel.selectOpeningTime(picked);
    } else {
      _viewModel.selectClosingTime(picked);
    }
  }

  Future<void> _handleSubmit() async {
    final formValid = _formKey.currentState?.validate() ?? false;
    final scheduleValid = _viewModel.validateScheduleFields();
    if (!formValid || !scheduleValid) return;

    final outcome = await _viewModel.submit(
      workshopName: _nameController.text,
      address: _addressController.text,
      phoneNumber: _phoneController.text,
    );

    if (!mounted) return;

    if (outcome == WorkshopSubmissionOutcome.success) {
      final message =
          _viewModel.successMessage ??
          (_viewModel.isEditMode
              ? 'Workshop profile updated!'
              : 'Workshop registered successfully!');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: AppTheme.successGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );

      if (_viewModel.isEditMode) {
        Navigator.pop(context, _viewModel.savedWorkshop ?? true);
      } else {
        Navigator.pushReplacementNamed(
          context,
          AppConstants.workshopProfile,
          arguments: _viewModel.savedWorkshop,
        );
      }
      return;
    }

    if (_viewModel.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_viewModel.errorMessage!),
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

  @override
  Widget build(BuildContext context) {
    final title = widget.existingWorkshop != null
        ? 'Edit Workshop'
        : 'Register Workshop';

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppHeader(title: title, showBack: true),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            if (_viewModel.isCheckingAuthorization) {
              return const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryBlue),
              );
            }

            if (_viewModel.isAuthorizedWorkshopOwner == false) {
              return _buildBlockedState(
                icon: _viewModel.isAuthenticated
                    ? Icons.admin_panel_settings_outlined
                    : Icons.lock_outline,
                iconColor: AppTheme.accentOrange,
                title: _viewModel.isAuthenticated
                    ? 'Workshop Owner Role Required'
                    : 'Sign In Required',
                message: _viewModel.errorMessage ?? 'Only authenticated Workshop Owners can register or manage a workshop profile.',
                buttonText: _viewModel.isAuthenticated
                    ? 'Browse Workshops'
                    : 'Sign In',
                onPressed: () {
                  Navigator.pushReplacementNamed(
                    context,
                    _viewModel.isAuthenticated
                        ? AppConstants.workshopBrowse
                        : AppConstants.login,
                  );
                },
              );
            }

            if (!_viewModel.isEditMode && _viewModel.hasExistingWorkshop) {
              return _buildBlockedState(
                icon: Icons.storefront_outlined,
                iconColor: AppTheme.primaryBlue,
                title: 'Workshop Already Registered',
                message: 'You already have a registered workshop profile. Open your profile to view, edit, or manage service packages.',
                buttonText: 'Go to Workshop Profile',
                onPressed: () {
                  Navigator.pushReplacementNamed(
                    context,
                    AppConstants.workshopProfile,
                    arguments: _viewModel.savedWorkshop,
                  );
                },
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _viewModel.isEditMode
                          ? 'Update your workshop details'
                          : 'Set up your workshop profile',
                      style: AppTheme.headline2,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Customers will see these details when browsing trusted service workshops.',
                      style: AppTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),

                    _FormField(
                      label: 'Workshop Name',
                      hint: 'e.g. Himalayan Auto Care',
                      controller: _nameController,
                      prefixIcon: Icons.storefront_outlined,
                      enabled: !_viewModel.isSubmitting,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Workshop name is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    _FormField(
                      label: 'Address',
                      hint: 'e.g. Kupondole, Lalitpur',
                      controller: _addressController,
                      prefixIcon: Icons.location_on_outlined,
                      enabled: !_viewModel.isSubmitting,
                      maxLines: 2,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Address is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    _FormField(
                      label: 'Phone Number',
                      hint: '+977 9812345678',
                      controller: _phoneController,
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      enabled: !_viewModel.isSubmitting,
                      validator: ServiceMarketplaceConstants.validatePhone,
                    ),
                    const SizedBox(height: 20),

                    WorkingDaysSelector(
                      selectedDays: _viewModel.selectedDays,
                      onToggleDay: _viewModel.toggleDay,
                      onSelectPreset: _viewModel.setPresetDays,
                      errorText: _viewModel.daysError,
                      enabled: !_viewModel.isSubmitting,
                    ),
                    const SizedBox(height: 16),

                    WorkingHoursPicker(
                      openingTime: _viewModel.openingTime,
                      closingTime: _viewModel.closingTime,
                      onPickOpeningTime: _viewModel.isSubmitting
                          ? null
                          : () => _pickTime(isOpening: true),
                      onPickClosingTime: _viewModel.isSubmitting
                          ? null
                          : () => _pickTime(isOpening: false),
                      errorText: _viewModel.hoursError,
                    ),

                    if (_viewModel.errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.errorRed.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMd,
                          ),
                          border: Border.all(
                            color: AppTheme.errorRed.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: AppTheme.errorRed,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _viewModel.errorMessage!,
                                style: const TextStyle(
                                  color: AppTheme.errorRed,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 28),
                    PrimaryButton(
                      text: _viewModel.isEditMode
                          ? 'Save Workshop Changes'
                          : 'Register Workshop',
                      onPressed: _viewModel.isSubmitting ? null : _handleSubmit,
                      isLoading: _viewModel.isSubmitting,
                      icon: _viewModel.isEditMode
                          ? Icons.save_outlined
                          : Icons.check_circle_outline,
                    ),
                    const SizedBox(height: 36),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBlockedState({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String message,
    required String buttonText,
    required VoidCallback onPressed,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 36),
            ),
            const SizedBox(height: 18),
            Text(title, style: AppTheme.headline2, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            PrimaryButton(text: buttonText, onPressed: onPressed),
          ],
        ),
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final IconData prefixIcon;
  final TextInputType keyboardType;
  final int maxLines;
  final bool enabled;
  final String? Function(String?)? validator;

  const _FormField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.prefixIcon,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.enabled = true,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          enabled: enabled,
          validator: validator,
          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
            filled: true,
            fillColor: AppTheme.surface,
            prefixIcon: Icon(
              prefixIcon,
              color: const Color(0xFF64748B),
              size: 20,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              borderSide: const BorderSide(color: AppTheme.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              borderSide: const BorderSide(color: AppTheme.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              borderSide: const BorderSide(
                color: AppTheme.primaryBlue,
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              borderSide: const BorderSide(color: AppTheme.errorRed),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              borderSide: const BorderSide(
                color: AppTheme.errorRed,
                width: 1.5,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }
}
