import 'package:flutter/material.dart';

import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/core/widgets/common_widgets.dart';
import 'package:automate/features/rental_booking/constants/rental_booking_constants.dart';
import 'package:automate/features/rental_booking/model/rental_booking_model.dart';
import 'package:automate/features/rental_booking/repository/rental_booking_repository.dart';
import 'package:automate/features/rental_booking/viewmodel/renter_bookings_viewmodel.dart';
import 'package:automate/features/rental_booking/view/rental_booking_detail_screen.dart';

/// Displays the authenticated renter's bookings and allows cancelling
/// `Pending` or `Approved` bookings before their start date (US-M2-12).
class RenterBookingsScreen extends StatefulWidget {
  final RentalBookingRepository? repository;
  final String? renterIdOverride;

  const RenterBookingsScreen({
    super.key,
    this.repository,
    this.renterIdOverride,
  });

  @override
  State<RenterBookingsScreen> createState() => _RenterBookingsScreenState();
}

class _RenterBookingsScreenState extends State<RenterBookingsScreen> {
  late final RenterBookingsViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = RenterBookingsViewModel(repository: widget.repository);
    _viewModel.startListening(renterIdOverride: widget.renterIdOverride);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _confirmAndCancel(RentalBookingModel booking) async {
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
            'Cancel Booking?',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            'Are you sure you want to cancel your booking for ${booking.vehicleName} '
            '(${RentalBookingConstants.formatDate(booking.startDate)} – '
            '${RentalBookingConstants.formatDate(booking.endDate)})? '
            'The vehicle dates will reopen immediately.',
            style: AppTheme.bodyMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Keep Booking',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(
                'Yes, Cancel',
                style: TextStyle(
                  color: AppTheme.errorRed,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final success = await _viewModel.cancelBooking(booking.bookingId);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (_viewModel.successMessage ??
                    'Booking cancelled. Dates reopened.')
              : (_viewModel.errorMessage ?? 'Could not cancel booking.'),
        ),
        backgroundColor: success ? AppTheme.successGreen : AppTheme.errorRed,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: const AppHeader(title: 'My Bookings', showBack: true),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            if (_viewModel.isLoading) {
              return const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryBlue),
              );
            }

            if (_viewModel.errorMessage != null &&
                _viewModel.bookings.isEmpty) {
              return _buildStateView(
                icon: _viewModel.isUnauthenticated
                    ? Icons.lock_outline
                    : Icons.error_outline,
                iconColor: _viewModel.isUnauthenticated
                    ? AppTheme.accentOrange
                    : AppTheme.errorRed,
                title: _viewModel.isUnauthenticated
                    ? 'Sign In Required'
                    : 'Unable to Load Bookings',
                message: _viewModel.errorMessage!,
                actionLabel: 'Retry',
                onAction: () => _viewModel.refresh(
                  renterIdOverride: widget.renterIdOverride,
                ),
              );
            }

            if (_viewModel.bookings.isEmpty) {
              return _buildStateView(
                icon: Icons.directions_car_outlined,
                iconColor: AppTheme.primaryBlue,
                title: 'No Bookings Yet',
                message: 'Your rental booking requests will appear here.',
                actionLabel: 'Refresh',
                onAction: () => _viewModel.refresh(
                  renterIdOverride: widget.renterIdOverride,
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              itemCount: _viewModel.bookings.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final booking = _viewModel.bookings[index];
                final isCancelling =
                    _viewModel.cancellingBookingId == booking.bookingId;
                return _RenterBookingCard(
                  booking: booking,
                  isCancelling: isCancelling,
                  onCancelTap: booking.canCancel()
                      ? () => _confirmAndCancel(booking)
                      : null,
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildStateView({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 32),
            ),
            const SizedBox(height: 16),
            Text(title, style: AppTheme.headline2, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 160,
              child: SecondaryButton(text: actionLabel, onPressed: onAction),
            ),
          ],
        ),
      ),
    );
  }
}

class _RenterBookingCard extends StatelessWidget {
  final RentalBookingModel booking;
  final bool isCancelling;
  final VoidCallback? onCancelTap;

  const _RenterBookingCard({
    required this.booking,
    required this.isCancelling,
    this.onCancelTap,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(booking.status);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RentalBookingDetailScreen(booking: booking),
          ),
        );
      },
      child: Container(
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  booking.vehicleName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                ),
                child: Text(
                  booking.status.value,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.date_range_outlined,
                size: 16,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${RentalBookingConstants.formatDate(booking.startDate)} → ${RentalBookingConstants.formatDate(booking.endDate)} (${booking.rentalDays} ${booking.rentalDays == 1 ? 'day' : 'days'})',
                  style: AppTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${RentalBookingConstants.formatPrice(booking.dailyPrice)} / day',
                style: AppTheme.labelMedium,
              ),
              Text(
                'Total: ${RentalBookingConstants.formatPrice(booking.totalPrice)}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryBlue,
                ),
              ),
            ],
          ),
          if (onCancelTap != null) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: isCancelling ? null : onCancelTap,
                icon: isCancelling
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.errorRed,
                        ),
                      )
                    : const Icon(Icons.cancel_outlined, size: 18),
                label: Text(
                  isCancelling ? 'Cancelling...' : 'Cancel Booking',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.errorRed,
                  side: BorderSide(
                    color: AppTheme.errorRed.withValues(alpha: 0.6),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

  Color _statusColor(BookingStatus status) {
    switch (status) {
      case BookingStatus.pending:
        return AppTheme.accentOrange;
      case BookingStatus.approved:
      case BookingStatus.completed:
        return AppTheme.successGreen;
      case BookingStatus.rejected:
      case BookingStatus.cancelled:
        return AppTheme.errorRed;
    }
  }
}
