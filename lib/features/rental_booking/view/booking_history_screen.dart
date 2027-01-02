import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/features/rental_booking/model/booking_model.dart';
import 'package:automate/features/rental_booking/view/booking_detail_screen.dart';
import 'package:automate/features/rental_booking/viewmodel/bookings_view_model.dart';
import 'package:intl/intl.dart';

class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key});

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = _currentUserId();
      context.read<BookingsViewModel>().loadUserBookings(userId);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _currentUserId() {
    // Placeholder for authenticated user ID
    return 'current_user';
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<BookingsViewModel>();
    final activeBookings = viewModel.activeBookings;
    final pastBookings = viewModel.pastBookings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Bookings', style: AppTheme.headline2),
        backgroundColor: AppTheme.scaffoldBackground,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryBlue,
          labelColor: AppTheme.textPrimary,
          unselectedLabelColor: AppTheme.textSecondary,
          tabs: const [
            Tab(text: 'Active / Upcoming'),
            Tab(text: 'Past / Cancelled'),
          ],
        ),
      ),
      body: viewModel.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryBlue),
            )
          : viewModel.hasError
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingLg),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: AppTheme.errorRed,
                    ),
                    const SizedBox(height: AppTheme.spacingMd),
                    Text(
                      'Error loading bookings: ${viewModel.errorMessage}',
                      style: AppTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppTheme.spacingLg),
                    ElevatedButton(
                      onPressed: () {
                        final userId = _currentUserId();
                        context.read<BookingsViewModel>().loadUserBookings(
                          userId,
                        );
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _BookingListTab(
                  bookings: activeBookings,
                  emptyMessage: 'No active or upcoming bookings.',
                  showBrowseCta: true,
                ),
                _BookingListTab(
                  bookings: pastBookings,
                  emptyMessage: 'No past or cancelled bookings.',
                  showBrowseCta: false,
                ),
              ],
            ),
    );
  }
}

class _BookingListTab extends StatelessWidget {
  final List<BookingModel> bookings;
  final String emptyMessage;
  final bool showBrowseCta;

  const _BookingListTab({
    required this.bookings,
    required this.emptyMessage,
    required this.showBrowseCta,
  });

  @override
  Widget build(BuildContext context) {
    if (bookings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingXl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 64,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(height: AppTheme.spacingMd),
              Text(
                emptyMessage,
                style: AppTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              if (showBrowseCta) ...[
                const SizedBox(height: AppTheme.spacingLg),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('Browse Listings'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: bookings.length,
      itemBuilder: (context, index) {
        final booking = bookings[index];
        return _BookingCard(booking: booking);
      },
    );
  }
}

class _BookingCard extends StatelessWidget {
  final BookingModel booking;

  const _BookingCard({required this.booking});

  Color _getStatusColor(String status) {
    switch (status) {
      case 'confirmed':
      case 'active':
        return AppTheme.successGreen;
      case 'pending':
        return AppTheme.accentOrange;
      case 'completed':
        return AppTheme.primaryBlue;
      case 'cancelled':
        return AppTheme.errorRed;
      default:
        return AppTheme.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM dd, yyyy');
    final startDateStr = dateFormat.format(booking.startDate);
    final endDateStr = dateFormat.format(booking.endDate);

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    BookingDetailScreen(bookingId: booking.bookingId),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        booking.itemTitle,
                        style: AppTheme.sectionHeading,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingSm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingSm,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getStatusColor(booking.status)
                            .withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusFull,
                        ),
                        border: Border.all(
                          color: _getStatusColor(booking.status),
                        ),
                      ),
                      child: Text(
                        booking.status.toUpperCase(),
                        style: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _getStatusColor(booking.status),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingSm),
                Row(
                  children: [
                    const Icon(
                      Icons.access_time,
                      size: 14,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(width: AppTheme.spacingXs),
                    Text(
                      '$startDateStr - $endDateStr',
                      style: AppTheme.bodyMedium,
                    ),
                  ],
                ),
                const SizedBox(height: AppTheme.spacingMd),
                const Divider(color: AppTheme.border, height: 1),
                const SizedBox(height: AppTheme.spacingMd),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Type: ${booking.bookingType.toUpperCase()}',
                      style: AppTheme.labelMedium,
                    ),
                    Text(
                      '\$${booking.totalPrice.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
