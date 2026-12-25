import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:automate/core/constants/app_constants.dart';
import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/core/widgets/common_widgets.dart';
import 'package:automate/features/authentication/viewmodel/auth_view_model.dart';
import 'package:automate/features/service_marketplace/model/service_package_model.dart';
import 'package:automate/features/service_marketplace/model/workshop_model.dart';
import 'package:automate/features/service_marketplace/repository/service_package_repository.dart';
import 'package:automate/features/service_marketplace/repository/workshop_repository.dart';
import 'package:automate/features/service_marketplace/view/widgets/service_package_card.dart';
import 'package:automate/features/service_marketplace/viewmodel/workshop_profile_viewmodel.dart';

/// Displays a Workshop Profile and its associated fixed-price Service Packages.
///
/// Covers:
/// - US-M3-25 C & D (view & edit workshop profile)
/// - US-M3-26 C (display workshop's service packages)
/// - US-M3-27 A, B & C (edit/delete packages & customer booking with snapshots)
class WorkshopProfileScreen extends StatefulWidget {
  final String? workshopId;
  final WorkshopModel? initialWorkshop;
  final WorkshopRepository? workshopRepository;
  final ServicePackageRepository? packageRepository;

  const WorkshopProfileScreen({
    super.key,
    this.workshopId,
    this.initialWorkshop,
    this.workshopRepository,
    this.packageRepository,
  });

  @override
  State<WorkshopProfileScreen> createState() => _WorkshopProfileScreenState();
}

class _WorkshopProfileScreenState extends State<WorkshopProfileScreen> {
  late final WorkshopProfileViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = WorkshopProfileViewModel(
      workshopRepository: widget.workshopRepository,
      packageRepository: widget.packageRepository,
      initialWorkshop: widget.initialWorkshop,
    );
    _viewModel.loadProfile(
      workshopId: widget.workshopId,
      initialWorkshop: widget.initialWorkshop,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _navigateToEditWorkshop(WorkshopModel workshop) async {
    final result = await Navigator.pushNamed(
      context,
      AppConstants.editWorkshopProfile,
      arguments: workshop,
    );
    if (!mounted) return;
    if (result is WorkshopModel) {
      await _viewModel.loadProfile(
        workshopId: result.workshopId,
        initialWorkshop: result,
      );
    } else if (result == true) {
      await _viewModel.loadProfile(workshopId: workshop.workshopId);
    }
  }

  Future<void> _navigateToCreatePackage(WorkshopModel workshop) async {
    final result = await Navigator.pushNamed(
      context,
      AppConstants.createServicePackage,
      arguments: workshop,
    );
    if (!mounted) return;
    if (result != null) {
      await _viewModel.refreshPackages();
    }
  }

  Future<void> _navigateToEditPackage(
    WorkshopModel workshop,
    ServicePackageModel package,
  ) async {
    final result = await Navigator.pushNamed(
      context,
      AppConstants.editServicePackage,
      arguments: {'workshop': workshop, 'package': package},
    );
    if (!mounted) return;
    if (result != null) {
      await _viewModel.refreshPackages();
    }
  }

  Future<void> _confirmAndDeletePackage(ServicePackageModel package) async {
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
            'Delete Service Package?',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            'Are you sure you want to remove "${package.packageName}" '
            '(${package.formattedPrice})? Existing booked appointments will '
            'keep their original package details.',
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
                'Delete',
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

    final deleted = await _viewModel.deletePackage(package);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? (_viewModel.actionMessage ?? 'Service package deleted.')
              : (_viewModel.errorMessage ?? 'Failed to delete package.'),
        ),
        backgroundColor: deleted ? AppTheme.successGreen : AppTheme.errorRed,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _bookPackage(ServicePackageModel package) async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 180)),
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

    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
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

    if (pickedTime == null || !mounted) return;

    final scheduledAt = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    final appointment = await _viewModel.bookPackage(
      package: package,
      scheduledAt: scheduledAt,
    );
    if (!mounted) return;

    if (appointment != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Appointment booked for ${appointment.packageNameSnapshot} '
            '(${appointment.formattedPrice}).',
          ),
          backgroundColor: AppTheme.successGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          margin: const EdgeInsets.all(16),
          action: SnackBarAction(
            label: 'View',
            textColor: Colors.white,
            onPressed: () =>
                Navigator.pushNamed(context, AppConstants.serviceAppointments),
          ),
        ),
      );
    } else if (_viewModel.errorMessage != null) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: const AppHeader(title: 'Workshop Profile', showBack: true),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            if (_viewModel.isLoading) {
              return const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryBlue),
              );
            }

            final workshop = _viewModel.workshop;
            if (workshop == null) {
              return _buildEmptyWorkshopState();
            }

            final isOwner = _viewModel.isCurrentUserOwner;

            return RefreshIndicator(
              color: AppTheme.primaryBlue,
              onRefresh: () => _viewModel.loadProfile(
                workshopId: workshop.workshopId,
                initialWorkshop: workshop,
              ),
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                children: [
                  _buildWorkshopHeaderCard(workshop, isOwner),
                  const SizedBox(height: 16),
                  _buildDetailsCard(workshop),
                  if (isOwner) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: SecondaryButton(
                            text: 'Edit Profile',
                            onPressed: () => _navigateToEditWorkshop(workshop),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 56,
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  _navigateToCreatePackage(workshop),
                              icon: const Icon(Icons.add, size: 20),
                              label: const Text(
                                'Add Package',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryBlue,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildAppointmentsTile(workshop),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _signOut,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.errorRed,
                          side: const BorderSide(color: AppTheme.errorRed),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                          ),
                        ),
                        child: const Text('Sign Out'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Service Packages',
                        style: AppTheme.sectionHeading,
                      ),
                      Text(
                        '${_viewModel.packages.length} total',
                        style: AppTheme.labelMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_viewModel.packages.isEmpty)
                    _buildEmptyPackagesCard(workshop, isOwner)
                  else
                    ..._viewModel.packages.map((pkg) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: ServicePackageCard(
                          package: pkg,
                          isOwner: isOwner,
                          isDeleting:
                              _viewModel.deletingPackageId == pkg.packageId,
                          isBooking:
                              _viewModel.bookingPackageId == pkg.packageId,
                          onEdit: isOwner
                              ? () => _navigateToEditPackage(workshop, pkg)
                              : null,
                          onDelete: isOwner
                              ? () => _confirmAndDeletePackage(pkg)
                              : null,
                          onBook: !isOwner ? () => _bookPackage(pkg) : null,
                        ),
                      );
                    }),
                  const SizedBox(height: 36),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildWorkshopHeaderCard(WorkshopModel workshop, bool isOwner) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppTheme.primaryBlue.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: const Icon(
              Icons.car_repair_outlined,
              color: AppTheme.primaryBlue,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  workshop.workshopName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.successGreen.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Text(
                    isOwner ? 'My Registered Workshop' : 'Verified Workshop',
                    style: const TextStyle(
                      color: AppTheme.successGreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(WorkshopModel workshop) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Workshop Information', style: AppTheme.sectionHeading),
          const SizedBox(height: 14),
          _InfoRow(
            icon: Icons.location_on_outlined,
            label: 'Address',
            value: workshop.address,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(color: AppTheme.border, height: 1),
          ),
          _InfoRow(
            icon: Icons.phone_outlined,
            label: 'Phone Number',
            value: workshop.phoneNumber,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(color: AppTheme.border, height: 1),
          ),
          _InfoRow(
            icon: Icons.calendar_month_outlined,
            label: 'Working Days',
            value: workshop.formattedWorkingDays,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(color: AppTheme.border, height: 1),
          ),
          _InfoRow(
            icon: Icons.access_time_outlined,
            label: 'Working Hours',
            value: workshop.formattedWorkingHours,
          ),
        ],
      ),
    );
  }

  Widget _buildAppointmentsTile(WorkshopModel workshop) {
    final count = _viewModel.appointments.length;
    return InkWell(
      onTap: () => Navigator.pushNamed(
        context,
        AppConstants.serviceAppointments,
        arguments: {
          'workshopId': workshop.workshopId,
          'workshopName': workshop.workshopName,
        },
      ),
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              color: AppTheme.accentOrange,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Workshop Appointments ($count)',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppTheme.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyPackagesCard(WorkshopModel workshop, bool isOwner) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.home_repair_service_outlined,
            size: 40,
            color: AppTheme.textSecondary,
          ),
          const SizedBox(height: 12),
          const Text(
            'No Service Packages Yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isOwner
                ? 'Add fixed-price service packages so customers know exactly what they pay.'
                : 'This workshop has not added any service packages yet.',
            style: AppTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          if (isOwner) ...[
            const SizedBox(height: 16),
            PrimaryButton(
              text: 'Create First Package',
              icon: Icons.add,
              onPressed: () => _navigateToCreatePackage(workshop),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyWorkshopState() {
    final canRegister = _viewModel.isOwnerRole && !_viewModel.isUnauthenticated;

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
                color: AppTheme.primaryBlue.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.storefront_outlined,
                color: AppTheme.primaryBlue,
                size: 36,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              _viewModel.isUnauthenticated
                  ? 'Sign In Required'
                  : canRegister
                  ? 'No Workshop Registered'
                  : 'Workshop Not Found',
              style: AppTheme.headline2,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _viewModel.errorMessage ??
                  (canRegister
                      ? 'Register your workshop profile so customers can find and book your services.'
                      : _viewModel.isUnauthenticated
                      ? 'Please sign in to view or manage your workshop profile.'
                      : 'Switch to a Workshop Owner account to register a workshop, or browse existing workshops.'),
              style: AppTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (canRegister)
              PrimaryButton(
                text: 'Register Workshop',
                icon: Icons.add_business_outlined,
                onPressed: () => Navigator.pushReplacementNamed(
                  context,
                  AppConstants.workshopRegistration,
                ),
              )
            else
              PrimaryButton(
                text: _viewModel.isUnauthenticated
                    ? 'Sign In'
                    : 'Browse Workshops',
                onPressed: () => Navigator.pushReplacementNamed(
                  context,
                  _viewModel.isUnauthenticated
                      ? AppConstants.login
                      : AppConstants.workshopBrowse,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppTheme.primaryBlue),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTheme.labelMedium),
              const SizedBox(height: 2),
              Text(
                value.isNotEmpty ? value : 'Not specified',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
