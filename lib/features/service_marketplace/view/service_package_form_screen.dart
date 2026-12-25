import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:automate/core/constants/app_constants.dart';
import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/core/widgets/common_widgets.dart';
import 'package:automate/features/service_marketplace/constants/service_marketplace_constants.dart';
import 'package:automate/features/service_marketplace/model/service_package_model.dart';
import 'package:automate/features/service_marketplace/model/workshop_model.dart';
import 'package:automate/features/service_marketplace/repository/service_package_repository.dart';
import 'package:automate/features/service_marketplace/repository/workshop_repository.dart';
import 'package:automate/features/service_marketplace/viewmodel/service_package_form_viewmodel.dart';

/// Screen for creating a new service package (US-M3-26) or editing an
/// existing service package (US-M3-27 A).
class ServicePackageFormScreen extends StatefulWidget {
  final WorkshopModel? workshop;
  final ServicePackageModel? existingPackage;
  final WorkshopRepository? workshopRepository;
  final ServicePackageRepository? packageRepository;

  const ServicePackageFormScreen({
    super.key,
    this.workshop,
    this.existingPackage,
    this.workshopRepository,
    this.packageRepository,
  });

  @override
  State<ServicePackageFormScreen> createState() =>
      _ServicePackageFormScreenState();
}

class _ServicePackageFormScreenState extends State<ServicePackageFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _durationController;
  late final ServicePackageFormViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    final pkg = widget.existingPackage;
    _nameController = TextEditingController(text: pkg?.packageName ?? '');
    _descriptionController = TextEditingController(
      text: pkg?.description ?? '',
    );
    _priceController = TextEditingController(
      text: pkg != null
          ? (pkg.fixedPrice == pkg.fixedPrice.roundToDouble()
                ? pkg.fixedPrice.round().toString()
                : pkg.fixedPrice.toString())
          : '',
    );
    _durationController = TextEditingController(
      text: pkg != null ? pkg.estimatedDurationMinutes.toString() : '',
    );

    _viewModel = ServicePackageFormViewModel(
      workshopRepository: widget.workshopRepository,
      packageRepository: widget.packageRepository,
      initialWorkshop: widget.workshop,
      existingPackage: pkg,
    );
    _viewModel.initialize();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _onSelectPresetDuration(int minutes) {
    _durationController.text = minutes.toString();
    _viewModel.selectDurationPreset(minutes);
  }

  Future<void> _handleSubmit() async {
    final formValid = _formKey.currentState?.validate() ?? false;
    if (!formValid) return;

    final outcome = await _viewModel.submit(
      packageName: _nameController.text,
      description: _descriptionController.text,
      fixedPriceText: _priceController.text,
      durationMinutesText: _durationController.text,
    );

    if (!mounted) return;

    if (outcome == PackageSubmissionOutcome.success) {
      final msg =
          _viewModel.successMessage ??
          (_viewModel.isEditMode
              ? 'Service package updated!'
              : 'Service package created!');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(msg)),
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
      Navigator.pop(context, _viewModel.savedPackage ?? true);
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
    final isEdit = widget.existingPackage != null;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppHeader(
        title: isEdit ? 'Edit Service Package' : 'Add Service Package',
        showBack: true,
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            if (_viewModel.isInitializing) {
              return const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryBlue),
              );
            }

            if (!_viewModel.isAuthorized) {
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
                          color: AppTheme.accentOrange.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock_outline,
                          color: AppTheme.accentOrange,
                          size: 34,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Action Not Authorized',
                        style: AppTheme.headline2,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _viewModel.errorMessage ?? 'You must be the registered Workshop Owner to manage packages.',
                        style: AppTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      if (_viewModel.ownerWorkshop == null)
                        PrimaryButton(
                          text: 'Register Workshop',
                          onPressed: () => Navigator.pushReplacementNamed(
                            context,
                            AppConstants.workshopRegistration,
                          ),
                        )
                      else
                        SecondaryButton(
                          text: 'Go Back',
                          onPressed: () => Navigator.pop(context),
                        ),
                    ],
                  ),
                ),
              );
            }

            final durationMinutes = int.tryParse(
              _durationController.text.trim(),
            );

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_viewModel.ownerWorkshop != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMd,
                          ),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.storefront_outlined,
                              color: AppTheme.primaryBlue,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Workshop',
                                    style: AppTheme.labelMedium,
                                  ),
                                  Text(
                                    _viewModel.ownerWorkshop!.workshopName,
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    _PackageField(
                      label: 'Package Name',
                      hint: 'e.g. Full Engine Service',
                      controller: _nameController,
                      prefixIcon: Icons.build_outlined,
                      enabled: !_viewModel.isSubmitting,
                      validator:
                          ServicePackageFormViewModel.validatePackageName,
                    ),
                    const SizedBox(height: 16),

                    _PackageField(
                      label: 'Description',
                      hint: 'Describe what is included in this fixed-price package...',
                      controller: _descriptionController,
                      prefixIcon: Icons.description_outlined,
                      maxLines: 4,
                      enabled: !_viewModel.isSubmitting,
                      validator:
                          ServicePackageFormViewModel.validateDescription,
                    ),
                    const SizedBox(height: 16),

                    _PackageField(
                      label: 'Fixed Price (NPR)',
                      hint: 'e.g. 5000',
                      controller: _priceController,
                      prefixIcon: Icons.currency_rupee,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      enabled: !_viewModel.isSubmitting,
                      validator: ServicePackageFormViewModel.validatePrice,
                    ),
                    const SizedBox(height: 20),

                    // Duration selector + custom minutes input
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.timer_outlined,
                                    size: 18,
                                    color: AppTheme.accentOrange,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Estimated Duration',
                                    style: AppTheme.sectionHeading,
                                  ),
                                ],
                              ),
                              if (durationMinutes != null &&
                                  durationMinutes > 0)
                                Text(
                                  ServiceMarketplaceConstants.formatDuration(
                                    durationMinutes,
                                  ),
                                  style: const TextStyle(
                                    color: AppTheme.primaryBlue,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: ServiceMarketplaceConstants
                                .durationPresetsMinutes
                                .map((mins) {
                                  final selected =
                                      _viewModel
                                          .selectedDurationPresetMinutes ==
                                      mins;
                                  return ChoiceChip(
                                    label: Text(
                                      ServiceMarketplaceConstants.formatDuration(
                                        mins,
                                      ),
                                    ),
                                    selected: selected,
                                    onSelected: _viewModel.isSubmitting
                                        ? null
                                        : (_) => _onSelectPresetDuration(mins),
                                    backgroundColor:
                                        AppTheme.scaffoldBackground,
                                    selectedColor: AppTheme.primaryBlue,
                                    side: BorderSide(
                                      color: selected
                                          ? AppTheme.primaryBlue
                                          : AppTheme.border,
                                    ),
                                    labelStyle: TextStyle(
                                      color: selected
                                          ? Colors.white
                                          : AppTheme.textSecondary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  );
                                })
                                .toList(),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _durationController,
                            enabled: !_viewModel.isSubmitting,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onChanged: (_) =>
                                _viewModel.clearDurationPresetSelection(),
                            validator: ServicePackageFormViewModel
                                .validateDurationMinutes,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 15,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Duration (minutes)',
                              labelStyle: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 13,
                              ),
                              hintText: 'e.g. 90',
                              hintStyle: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 14,
                              ),
                              filled: true,
                              fillColor: AppTheme.scaffoldBackground,
                              prefixIcon: const Icon(
                                Icons.schedule,
                                color: Color(0xFF64748B),
                                size: 20,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusMd,
                                ),
                                borderSide: const BorderSide(
                                  color: AppTheme.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusMd,
                                ),
                                borderSide: const BorderSide(
                                  color: AppTheme.border,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusMd,
                                ),
                                borderSide: const BorderSide(
                                  color: AppTheme.primaryBlue,
                                  width: 1.5,
                                ),
                              ),
                              errorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusMd,
                                ),
                                borderSide: const BorderSide(
                                  color: AppTheme.errorRed,
                                ),
                              ),
                              focusedErrorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusMd,
                                ),
                                borderSide: const BorderSide(
                                  color: AppTheme.errorRed,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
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
                      text: isEdit ? 'Save Package Changes' : 'Create Package',
                      onPressed: _viewModel.isSubmitting ? null : _handleSubmit,
                      isLoading: _viewModel.isSubmitting,
                      icon: isEdit
                          ? Icons.save_outlined
                          : Icons.add_circle_outline,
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
}

/// Dedicated wrapper route for editing an existing service package (US-M3-27 A).
class EditServicePackageScreen extends StatelessWidget {
  final ServicePackageModel package;
  final WorkshopModel? workshop;
  final WorkshopRepository? workshopRepository;
  final ServicePackageRepository? packageRepository;

  const EditServicePackageScreen({
    super.key,
    required this.package,
    this.workshop,
    this.workshopRepository,
    this.packageRepository,
  });

  @override
  Widget build(BuildContext context) {
    return ServicePackageFormScreen(
      workshop: workshop,
      existingPackage: package,
      workshopRepository: workshopRepository,
      packageRepository: packageRepository,
    );
  }
}

class _PackageField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final IconData prefixIcon;
  final TextInputType keyboardType;
  final int maxLines;
  final bool enabled;
  final String? Function(String?)? validator;

  const _PackageField({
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
