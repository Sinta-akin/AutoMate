import 'package:flutter/material.dart';

import 'package:automate/core/constants/app_constants.dart';
import 'package:automate/core/theme/app_theme.dart';
import 'package:automate/core/widgets/common_widgets.dart';
import 'package:automate/features/rental_booking/constants/rental_booking_constants.dart';
import 'package:automate/features/rental_booking/model/rental_vehicle_model.dart';
import 'package:automate/features/rental_booking/repository/rental_booking_repository.dart';
import 'package:automate/features/rental_booking/viewmodel/rental_booking_viewmodel.dart';

/// Screen where a renter selects rental dates, reviews the calculated total
/// cost, verifies their driving licence, and submits a booking request.
class RentalBookingScreen extends StatefulWidget {
  final RentalVehicleModel vehicle;
  final RentalBookingRepository? repository;
  final DateTime? initialStartDate;
  final DateTime? initialEndDate;

  const RentalBookingScreen({
    super.key,
    required this.vehicle,
    this.repository,
    this.initialStartDate,
    this.initialEndDate,
  });

  @override
  State<RentalBookingScreen> createState() => _RentalBookingScreenState();
}

class _RentalBookingScreenState extends State<RentalBookingScreen> {
  late final RentalBookingViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = RentalBookingViewModel(
      vehicle: widget.vehicle,
      repository: widget.repository,
      initialStartDate: widget.initialStartDate,
      initialEndDate: widget.initialEndDate,
    );
    _viewModel.startWatchingAvailability();
    _viewModel.checkDrivingLicence();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final today = RentalBookingConstants.normalizeDate(DateTime.now());
    final firstAvailable = _firstAvailableDateFrom(today);
    final initial = _viewModel.startDate != null &&
            !_viewModel.startDate!.isBefore(today) &&
            _viewModel.isDateAvailable(_viewModel.startDate!)
        ? _viewModel.startDate!
        : firstAvailable;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      selectableDayPredicate: (day) => _viewModel.isDateAvailable(day),
      builder: _datePickerThemeBuilder,
    );

    if (picked != null && mounted) {
      _viewModel.selectStartDate(picked);
    }
  }

  Future<void> _pickEndDate() async {
    final today = RentalBookingConstants.normalizeDate(DateTime.now());
    final minEnd = (_viewModel.startDate ?? today).add(const Duration(days: 1));
    final initial = _viewModel.endDate != null &&
            !_viewModel.endDate!.isBefore(minEnd)
        ? _viewModel.endDate!
        : minEnd;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minEnd,
      lastDate: today.add(const Duration(days: 365)),
      builder: _datePickerThemeBuilder,
    );

    if (picked != null && mounted) {
      _viewModel.selectEndDate(picked);
    }
  }

  DateTime _firstAvailableDateFrom(DateTime from) {
    for (int i = 0; i < 365; i++) {
      final candidate = from.add(Duration(days: i));
      if (_viewModel.isDateAvailable(candidate)) {
        return candidate;
      }
    }
    return from;
  }

  Widget _datePickerThemeBuilder(BuildContext context, Widget? child) {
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
  }

  Future<void> _navigateToLicenceUpload() async {
    final uploaded = await Navigator.pushNamed(
      context,
      AppConstants.documentUpload,
      arguments: const {'returnOnSuccess': true},
    );

    if (!mounted) return;

    if (uploaded == true) {
      await _viewModel.checkDrivingLicence();
      if (!mounted) return;
      if (_viewModel.hasDrivingLicence == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Driving licence verified. You can now submit your booking.',
            ),
            backgroundColor: AppTheme.successGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } else {
      await _viewModel.checkDrivingLicence();
    }
  }

  Future<void> _handleSubmit() async {
    final outcome = await _viewModel.submitBooking();
    if (!mounted) return;

    if (outcome == BookingSubmissionOutcome.requiresDrivingLicence) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Driving licence required. Redirecting to document upload...',
          ),
          backgroundColor: AppTheme.accentOrange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
      await _navigateToLicenceUpload();
      return;
    }

    if (outcome == BookingSubmissionOutcome.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text('Booking request sent! Status: Pending'),
              ),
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
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: const AppHeader(title: 'Request Booking', showBack: true),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildVehicleSummaryCard(),
                  const SizedBox(height: 20),
                  _buildDateSelectionCard(),
                  const SizedBox(height: 20),
                  _buildPriceBreakdownCard(),
                  const SizedBox(height: 16),
                  _buildLicenceStatusCard(),
                  if (_viewModel.errorMessage != null) ...[
                    const SizedBox(height: 16),
                    _buildFeedbackBanner(
                      message: _viewModel.errorMessage!,
                      isError: true,
                    ),
                  ],
                  if (_viewModel.successMessage != null) ...[
                    const SizedBox(height: 16),
                    _buildSuccessCard(),
                  ],
                  const SizedBox(height: 24),
                  PrimaryButton(
                    text: _viewModel.isSubmitting
                        ? 'Submitting Request...'
                        : 'Submit Booking Request',
                    onPressed: _viewModel.canSubmit ? _handleSubmit : null,
                    isLoading: _viewModel.isSubmitting,
                    icon: Icons.send_outlined,
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildVehicleSummaryCard() {
    final v = _viewModel.vehicle;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppTheme.primaryBlue.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: const Icon(
              Icons.directions_car,
              color: AppTheme.primaryBlue,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  v.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${v.year > 0 ? '${v.year} • ' : ''}${v.transmission} • ${v.fuelType} • ${v.seats} seats',
                  style: AppTheme.bodyMedium,
                ),
                if (v.location.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          v.location,
                          style: AppTheme.labelMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Text(
                    '${RentalBookingConstants.formatPrice(v.dailyPrice)} / day',
                    style: const TextStyle(
                      color: AppTheme.primaryBlue,
                      fontSize: 13,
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

  Widget _buildDateSelectionCard() {
    final start = _viewModel.startDate;
    final end = _viewModel.endDate;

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
          const Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                color: AppTheme.primaryBlue,
                size: 18,
              ),
              SizedBox(width: 8),
              Text('Rental Period', style: AppTheme.sectionHeading),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _DateTile(
                  label: 'Start Date',
                  value: start != null
                      ? RentalBookingConstants.formatDate(start)
                      : 'Select date',
                  isSelected: start != null,
                  onTap: _viewModel.isSubmitting ? null : _pickStartDate,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DateTile(
                  label: 'End Date',
                  value: end != null
                      ? RentalBookingConstants.formatDate(end)
                      : 'Select date',
                  isSelected: end != null,
                  onTap: _viewModel.isSubmitting ? null : _pickEndDate,
                ),
              ),
            ],
          ),
          if (_viewModel.dateError != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  color: AppTheme.errorRed,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _viewModel.dateError!,
                    style: const TextStyle(
                      color: AppTheme.errorRed,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPriceBreakdownCard() {
    final days = _viewModel.rentalDays;
    final hasValidDays = days > 0;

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
          const Row(
            children: [
              Icon(
                Icons.receipt_long_outlined,
                color: AppTheme.accentOrange,
                size: 18,
              ),
              SizedBox(width: 8),
              Text('Price Summary', style: AppTheme.sectionHeading),
            ],
          ),
          const SizedBox(height: 14),
          _PriceRow(
            label: 'Daily rental price',
            value: RentalBookingConstants.formatPrice(_viewModel.dailyPrice),
          ),
          const SizedBox(height: 8),
          _PriceRow(
            label: 'Rental duration',
            value: hasValidDays
                ? '$days ${days == 1 ? 'day' : 'days'}'
                : 'Select dates',
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: AppTheme.border, height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                hasValidDays
                    ? RentalBookingConstants.formatPrice(_viewModel.totalPrice)
                    : RentalBookingConstants.formatPrice(0),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: hasValidDays
                      ? AppTheme.primaryBlue
                      : AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLicenceStatusCard() {
    if (_viewModel.isCheckingLicence) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: AppTheme.border),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppTheme.primaryBlue,
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Checking driving licence status...',
              style: AppTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    if (_viewModel.hasDrivingLicence == true) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.successGreen.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: AppTheme.successGreen.withValues(alpha: 0.4),
          ),
        ),
        child: const Row(
          children: [
            Icon(
              Icons.verified_outlined,
              color: AppTheme.successGreen,
              size: 20,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Driving licence uploaded and ready for booking.',
                style: TextStyle(
                  color: AppTheme.successGreen,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_viewModel.hasDrivingLicence == false) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.accentOrange.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: AppTheme.accentOrange.withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.badge_outlined,
                  color: AppTheme.accentOrange,
                  size: 20,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Driving licence required before submitting a booking.',
                    style: TextStyle(
                      color: AppTheme.accentOrange,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: OutlinedButton.icon(
                onPressed: _navigateToLicenceUpload,
                icon: const Icon(Icons.upload_file_outlined, size: 18),
                label: const Text('Upload Driving Licence'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.accentOrange,
                  side: const BorderSide(color: AppTheme.accentOrange),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildFeedbackBanner({
    required String message,
    required bool isError,
  }) {
    final color = isError ? AppTheme.errorRed : AppTheme.successGreen;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessCard() {
    final booking = _viewModel.submittedBooking;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.successGreen.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.successGreen.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.check_circle,
                color: AppTheme.successGreen,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'Booking Request Submitted',
                style: TextStyle(
                  color: AppTheme.successGreen,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (booking != null) ...[
            const SizedBox(height: 8),
            Text(
              'Status: ${booking.status.value} • Total: ${RentalBookingConstants.formatPrice(booking.totalPrice)}',
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Booking ID: ${booking.bookingId}',
              style: AppTheme.labelMedium,
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 38,
              child: OutlinedButton.icon(
                onPressed: () =>
                    Navigator.pushNamed(context, AppConstants.myBookings),
                icon: const Icon(Icons.list_alt_outlined, size: 16),
                label: const Text('View My Bookings'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.successGreen,
                  side: const BorderSide(color: AppTheme.successGreen),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  final String label;
  final String value;
  final bool isSelected;
  final VoidCallback? onTap;

  const _DateTile({
    required this.label,
    required this.value,
    required this.isSelected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.scaffoldBackground,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: isSelected ? AppTheme.primaryBlue : AppTheme.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTheme.labelMedium),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  Icons.event_outlined,
                  size: 16,
                  color: isSelected
                      ? AppTheme.primaryBlue
                      : AppTheme.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? AppTheme.textPrimary
                          : AppTheme.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final String value;

  const _PriceRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTheme.bodyMedium),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
