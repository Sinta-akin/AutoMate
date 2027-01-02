import 'package:flutter/material.dart';
import 'package:automate/core/themes/app_theme.dart';

/// Badge showing availability of an item.
/// Parent should pass [isBooked] based on ViewModel state.
class LiveAvailabilityBadge extends StatelessWidget {
  final bool isBooked;

  const LiveAvailabilityBadge({super.key, this.isBooked = false});

  @override
  Widget build(BuildContext context) {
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
  }
}
