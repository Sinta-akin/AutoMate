import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:automate/core/theme/app_theme.dart';
import 'package:automate/features/bookings/state/booking_providers.dart';
import 'package:intl/intl.dart';

class BookingSheetModal extends ConsumerStatefulWidget {
  final String itemId;
  final String itemTitle;
  final String? itemImageUrl;
  final String providerId;
  final String bookingType; // 'rental' or 'service'
  final num pricePerDayOrSession;

  const BookingSheetModal({
    super.key,
    required this.itemId,
    required this.itemTitle,
    this.itemImageUrl,
    required this.providerId,
    required this.bookingType,
    required this.pricePerDayOrSession,
  });

  @override
  ConsumerState<BookingSheetModal> createState() => _BookingSheetModalState();
}

class _BookingSheetModalState extends ConsumerState<BookingSheetModal> {
  DateTime _startDate = DateTime.now().add(const Duration(days: 1));
  DateTime _endDate = DateTime.now().add(const Duration(days: 3));
  bool _isCheckingOrBooking = false;
  String? _conflictMessage;

  Future<void> _selectDateRange(BuildContext context) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      builder: (context, child) {
        return Theme(
          data: AppTheme.light().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primaryBlue,
              surface: AppTheme.surface,
              onSurface: AppTheme.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
        _conflictMessage = null;
      });
    }
  }

  Future<void> _confirmBooking() async {
    setState(() {
      _isCheckingOrBooking = true;
      _conflictMessage = null;
    });

    try {
      final repo = ref.read(bookingRepositoryProvider);
      const userId = 'current_user_uid';

      final isAvailable = await repo.isRangeAvailable(
        widget.itemId,
        _startDate,
        _endDate,
      );

      if (!isAvailable) {
        setState(() {
          _conflictMessage = 'Selected dates are already booked. Please choose another range.';
          _isCheckingOrBooking = false;
        });
        return;
      }

      final days = _endDate.difference(_startDate).inDays.clamp(1, 365);
      final totalPrice = days * widget.pricePerDayOrSession;

      await repo.createBooking(
        userId: userId,
        providerId: widget.providerId,
        itemId: widget.itemId,
        itemTitle: widget.itemTitle,
        itemImageUrl: widget.itemImageUrl,
        bookingType: widget.bookingType,
        startDate: _startDate,
        endDate: _endDate,
        totalPrice: totalPrice,
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking successfully created!'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _conflictMessage = 'Booking failed: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _isCheckingOrBooking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeBookingsAsync = ref.watch(itemActiveBookingsStreamProvider(widget.itemId));
    final dateFormat = DateFormat('MMM dd, yyyy');
    final days = _endDate.difference(_startDate).inDays.clamp(1, 365);
    final totalPrice = days * widget.pricePerDayOrSession;

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      decoration: const BoxDecoration(
        color: AppTheme.scaffoldBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusXl)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Book ${widget.itemTitle}', style: AppTheme.headline2),
              IconButton(
                icon: const Icon(Icons.close, color: AppTheme.textPrimary),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingMd),
          activeBookingsAsync.when(
            data: (bookings) {
              if (bookings.isNotEmpty) {
                return Container(
                  padding: const EdgeInsets.all(AppTheme.spacingSm),
                  margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
                  decoration: BoxDecoration(
                    color: AppTheme.errorRed.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    border: Border.all(color: AppTheme.errorRed),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: AppTheme.errorRed, size: 20),
                      SizedBox(width: AppTheme.spacingSm),
                      Expanded(
                        child: Text(
                          'Some dates for this item are currently booked by other users.',
                          style: TextStyle(color: AppTheme.errorRed, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const Text('Select Rental / Service Period', style: AppTheme.sectionHeading),
          const SizedBox(height: AppTheme.spacingSm),
          InkWell(
            onTap: () => _selectDateRange(context),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            child: Container(
              padding: const EdgeInsets.all(AppTheme.spacingMd),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_today, color: AppTheme.primaryBlue),
                      const SizedBox(width: AppTheme.spacingMd),
                      Text(
                        '${dateFormat.format(_startDate)} -> ${dateFormat.format(_endDate)}',
                        style: AppTheme.bodyLarge,
                      ),
                    ],
                  ),
                  const Icon(Icons.edit, color: AppTheme.textSecondary, size: 18),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppTheme.spacingMd),
          if (_conflictMessage != null) ...[
            Text(_conflictMessage!, style: const TextStyle(color: AppTheme.errorRed)),
            const SizedBox(height: AppTheme.spacingMd),
          ],
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('$days days / sessions total', style: AppTheme.bodyMedium),
                Text(
                  '\$${totalPrice.toStringAsFixed(2)}',
                  style: AppTheme.headline2.copyWith(color: AppTheme.primaryBlue),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.spacingXl),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isCheckingOrBooking ? null : _confirmBooking,
              child: _isCheckingOrBooking
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(color: AppTheme.textPrimary, strokeWidth: 2),
                    )
                  : const Text('Confirm Reservation'),
            ),
          ),
          const SizedBox(height: AppTheme.spacingLg),
        ],
      ),
    );
  }
}
