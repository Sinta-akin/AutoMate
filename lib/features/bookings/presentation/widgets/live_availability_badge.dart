import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:automate/core/theme/app_theme.dart';
import 'package:automate/features/bookings/state/booking_providers.dart';

class LiveAvailabilityBadge extends ConsumerWidget {
  final String itemId;

  const LiveAvailabilityBadge({super.key, required this.itemId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeBookingsAsync = ref.watch(itemActiveBookingsStreamProvider(itemId));

    return activeBookingsAsync.when(
      data: (bookings) {
        final isBooked = bookings.isNotEmpty;
        final badgeText = isBooked ? 'BOOKED' : 'AVAILABLE NOW';
        final badgeColor = isBooked ? AppTheme.errorRed : AppTheme.successGreen;

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spacingSm,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(AppTheme.radiusFull),
            border: Border.all(color: badgeColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: badgeColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                badgeText,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: badgeColor,
                ),
              ),
            ],
          ),
        );
      },
      loading: () => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusFull),
          border: Border.all(color: AppTheme.border),
        ),
        child: const Text('CHECKING...', style: TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
      ),
      error: (e, st) => const SizedBox.shrink(),
    );
  }
}
