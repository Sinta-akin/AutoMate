import 'package:flutter/material.dart';

import 'package:automate/core/theme/app_theme.dart';
import 'package:automate/core/widgets/common_widgets.dart';
import 'package:automate/features/rental_booking/constants/rental_booking_constants.dart';
import 'package:automate/features/rental_booking/model/rental_booking_model.dart';
import 'package:automate/features/rental_booking/repository/rental_booking_repository.dart';
import 'package:automate/features/rental_booking/viewmodel/owner_rental_requests_viewmodel.dart';

/// Displays incoming rental booking requests for the authenticated vehicle owner.
class OwnerRentalRequestsScreen extends StatefulWidget {
  final RentalBookingRepository? repository;
  final String? ownerIdOverride;

  const OwnerRentalRequestsScreen({
    super.key,
    this.repository,
    this.ownerIdOverride,
  });

  @override
  State<OwnerRentalRequestsScreen> createState() =>
      _OwnerRentalRequestsScreenState();
}

class _OwnerRentalRequestsScreenState extends State<OwnerRentalRequestsScreen> {
  late final OwnerRentalRequestsViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = OwnerRentalRequestsViewModel(repository: widget.repository);
    _viewModel.startListening(ownerIdOverride: widget.ownerIdOverride);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: const AppHeader(title: 'Rental Requests', showBack: true),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            if (_viewModel.isLoading) {
              return const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryBlue),
              );
            }

            if (_viewModel.errorMessage != null) {
              return _buildStateView(
                icon: _viewModel.isUnauthenticated
                    ? Icons.lock_outline
                    : Icons.error_outline,
                iconColor: _viewModel.isUnauthenticated
                    ? AppTheme.accentOrange
                    : AppTheme.errorRed,
                title: _viewModel.isUnauthenticated
                    ? 'Sign In Required'
                    : 'Unable to Load Requests',
                message: _viewModel.errorMessage!,
                actionLabel: 'Retry',
                onAction: () => _viewModel.refresh(
                  ownerIdOverride: widget.ownerIdOverride,
                ),
              );
            }

            if (_viewModel.requests.isEmpty) {
              return _buildStateView(
                icon: Icons.inbox_outlined,
                iconColor: AppTheme.primaryBlue,
                title: 'No Rental Requests Yet',
                message:
                    'Incoming booking requests for your vehicles will appear here.',
                actionLabel: 'Refresh',
                onAction: () => _viewModel.refresh(
                  ownerIdOverride: widget.ownerIdOverride,
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              itemCount: _viewModel.requests.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                return _BookingRequestCard(booking: _viewModel.requests[index]);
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
            Text(
              title,
              style: AppTheme.headline2,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 160,
              child: SecondaryButton(
                text: actionLabel,
                onPressed: onAction,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingRequestCard extends StatelessWidget {
  final RentalBookingModel booking;

  const _BookingRequestCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(booking.status);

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
          // Header: Vehicle name + Status pill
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
          const SizedBox(height: 12),

          // Renter info
          Row(
            children: [
              const Icon(
                Icons.person_outline,
                size: 16,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  booking.renterEmail.isNotEmpty
                      ? '${booking.renterName} (${booking.renterEmail})'
                      : booking.renterName,
                  style: AppTheme.bodyMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Rental dates & duration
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

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: AppTheme.border, height: 1),
          ),

          // Total cost & daily rate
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
          if (booking.status == BookingStatus.cancelled) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 15,
                  color: AppTheme.errorRed,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    booking.cancelledAt != null
                        ? 'Cancelled by renter on ${RentalBookingConstants.formatDate(booking.cancelledAt!)} • Dates reopened'
                        : 'Cancelled by renter • Dates reopened',
                    style: const TextStyle(
                      color: AppTheme.errorRed,
                      fontSize: 12,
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
