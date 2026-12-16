import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:automate/core/theme/app_theme.dart';
import 'package:automate/features/bookings/data/models/booking_model.dart';
import 'package:automate/features/bookings/state/booking_providers.dart';
import 'package:intl/intl.dart';

class BookingDetailScreen extends ConsumerStatefulWidget {
  final String bookingId;

  const BookingDetailScreen({super.key, required this.bookingId});

  @override
  ConsumerState<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends ConsumerState<BookingDetailScreen> {
  bool _isLoading = false;

  Future<void> _updateStatus(String newStatus, String note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text(
          newStatus == 'cancelled' ? 'Cancel Booking?' : 'Confirm Action',
          style: AppTheme.sectionHeading,
        ),
        content: Text(
          newStatus == 'cancelled'
              ? 'Are you sure you want to cancel this booking?'
              : 'Are you sure you want to update status to $newStatus?',
          style: AppTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Back', style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: newStatus == 'cancelled'
                  ? AppTheme.errorRed
                  : AppTheme.primaryBlue,
              minimumSize: const Size(100, 40),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      final repo = ref.read(bookingRepositoryProvider);
      await repo.updateBookingStatus(widget.bookingId, newStatus, note: note);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Booking status updated to $newStatus'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update status: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingsAsync = ref.watch(userBookingsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Details', style: AppTheme.headline2),
        backgroundColor: AppTheme.scaffoldBackground,
        elevation: 0,
      ),
      body: bookingsAsync.when(
        data: (bookings) {
          final bookingMatch = bookings.where((b) => b.bookingId == widget.bookingId);
          if (bookingMatch.isEmpty) {
            return _DirectBookingFetchView(
              bookingId: widget.bookingId,
              isLoading: _isLoading,
              onUpdateStatus: _updateStatus,
            );
          }
          final booking = bookingMatch.first;
          return _buildContent(context, booking);
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryBlue),
        ),
        error: (error, stack) => Center(
          child: Text('Error: $error', style: AppTheme.bodyMedium),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, BookingModel booking) {
    final dateFormat = DateFormat('MMM dd, yyyy - hh:mm a');
    final startStr = dateFormat.format(booking.startDate.toDate());
    final endStr = dateFormat.format(booking.endDate.toDate());

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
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
                    Expanded(
                      child: Text(
                        booking.itemTitle,
                        style: AppTheme.headline2,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingSm,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBlue.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                        border: Border.all(color: AppTheme.primaryBlue),
                      ),
                      child: Text(
                        booking.status.toUpperCase(),
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingMd),
                Text('Booking ID: ${booking.bookingId}', style: AppTheme.labelMedium),
                const SizedBox(height: AppTheme.spacingSm),
                Text('Type: ${booking.bookingType.toUpperCase()}', style: AppTheme.bodyMedium),
                const SizedBox(height: AppTheme.spacingSm),
                Text('Total Price: \$${booking.totalPrice.toStringAsFixed(2)}',
                    style: AppTheme.sectionHeading),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.spacingLg),
          const Text('Schedule', style: AppTheme.sectionHeading),
          const SizedBox(height: AppTheme.spacingSm),
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.calendar_today, color: AppTheme.primaryBlue, size: 20),
                    const SizedBox(width: AppTheme.spacingMd),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Start Date & Time', style: AppTheme.labelMedium),
                        Text(startStr, style: AppTheme.bodyLarge),
                      ],
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppTheme.spacingSm),
                  child: Divider(color: AppTheme.border),
                ),
                Row(
                  children: [
                    const Icon(Icons.event_available, color: AppTheme.successGreen, size: 20),
                    const SizedBox(width: AppTheme.spacingMd),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('End Date & Time', style: AppTheme.labelMedium),
                        Text(endStr, style: AppTheme.bodyLarge),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.spacingLg),
          const Text('Status Timeline', style: AppTheme.sectionHeading),
          const SizedBox(height: AppTheme.spacingSm),
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              children: booking.statusHistory.map((entry) {
                final timeFormatted = DateFormat('MMM dd, hh:mm a').format(entry.timestamp.toDate());
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppTheme.spacingMd),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        margin: const EdgeInsets.only(top: 4),
                        decoration: const BoxDecoration(
                          color: AppTheme.primaryBlue,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacingMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  entry.status.toUpperCase(),
                                  style: const TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                Text(timeFormatted, style: AppTheme.labelMedium),
                              ],
                            ),
                            if (entry.note != null) ...[
                              const SizedBox(height: 2),
                              Text(entry.note!, style: AppTheme.bodyMedium),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppTheme.spacingXl),
          if (_isLoading)
            const Center(child: CircularProgressIndicator(color: AppTheme.primaryBlue))
          else ...[
            if (['pending', 'confirmed'].contains(booking.status))
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.errorRed,
                  ),
                  onPressed: () => _updateStatus('cancelled', 'Cancelled by user.'),
                  child: const Text('Cancel Booking'),
                ),
              ),
            if (['completed', 'cancelled'].contains(booking.status))
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('Book Again'),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _DirectBookingFetchView extends StatelessWidget {
  final String bookingId;
  final bool isLoading;
  final Future<void> Function(String, String) onUpdateStatus;

  const _DirectBookingFetchView({
    required this.bookingId,
    required this.isLoading,
    required this.onUpdateStatus,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('bookings').doc(bookingId).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Center(child: CircularProgressIndicator(color: AppTheme.primaryBlue));
        }
        final booking = BookingModel.fromFirestore(snapshot.data!);
        return _BookingDetailScreenStateRef(
          booking: booking,
          isLoading: isLoading,
          onUpdateStatus: onUpdateStatus,
        );
      },
    );
  }
}

class _BookingDetailScreenStateRef extends StatelessWidget {
  final BookingModel booking;
  final bool isLoading;
  final Future<void> Function(String, String) onUpdateStatus;

  const _BookingDetailScreenStateRef({
    required this.booking,
    required this.isLoading,
    required this.onUpdateStatus,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM dd, yyyy - hh:mm a');
    final startStr = dateFormat.format(booking.startDate.toDate());
    final endStr = dateFormat.format(booking.endDate.toDate());

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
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
                    Expanded(
                      child: Text(booking.itemTitle, style: AppTheme.headline2),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingSm,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBlue.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                        border: Border.all(color: AppTheme.primaryBlue),
                      ),
                      child: Text(
                        booking.status.toUpperCase(),
                        style: const TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingMd),
                Text('Booking ID: ${booking.bookingId}', style: AppTheme.labelMedium),
                const SizedBox(height: AppTheme.spacingSm),
                Text('Type: ${booking.bookingType.toUpperCase()}', style: AppTheme.bodyMedium),
                const SizedBox(height: AppTheme.spacingSm),
                Text('Total Price: \$${booking.totalPrice.toStringAsFixed(2)}',
                    style: AppTheme.sectionHeading),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.spacingLg),
          const Text('Schedule', style: AppTheme.sectionHeading),
          const SizedBox(height: AppTheme.spacingSm),
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.calendar_today, color: AppTheme.primaryBlue, size: 20),
                    const SizedBox(width: AppTheme.spacingMd),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Start Date & Time', style: AppTheme.labelMedium),
                        Text(startStr, style: AppTheme.bodyLarge),
                      ],
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppTheme.spacingSm),
                  child: Divider(color: AppTheme.border),
                ),
                Row(
                  children: [
                    const Icon(Icons.event_available, color: AppTheme.successGreen, size: 20),
                    const SizedBox(width: AppTheme.spacingMd),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('End Date & Time', style: AppTheme.labelMedium),
                        Text(endStr, style: AppTheme.bodyLarge),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.spacingXl),
          if (isLoading)
            const Center(child: CircularProgressIndicator(color: AppTheme.primaryBlue))
          else ...[
            if (['pending', 'confirmed'].contains(booking.status))
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRed),
                  onPressed: () => onUpdateStatus('cancelled', 'Cancelled by user.'),
                  child: const Text('Cancel Booking'),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
