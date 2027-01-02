import 'package:flutter/material.dart';

import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/features/service_marketplace/constants/service_marketplace_constants.dart';

/// Picker card allowing the workshop owner to choose opening and closing times.
class WorkingHoursPicker extends StatelessWidget {
  final TimeOfDay? openingTime;
  final TimeOfDay? closingTime;
  final VoidCallback? onPickOpeningTime;
  final VoidCallback? onPickClosingTime;
  final String? errorText;

  const WorkingHoursPicker({
    super.key,
    required this.openingTime,
    required this.closingTime,
    required this.onPickOpeningTime,
    required this.onPickClosingTime,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: errorText != null ? AppTheme.errorRed : AppTheme.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.access_time_outlined,
                size: 18,
                color: AppTheme.accentOrange,
              ),
              SizedBox(width: 8),
              Text('Working Hours', style: AppTheme.sectionHeading),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _TimeSlotTile(
                  label: 'Opening Time',
                  value: openingTime != null
                      ? ServiceMarketplaceConstants.formatTimeOfDay(
                          openingTime!,
                        )
                      : 'Select time',
                  isSelected: openingTime != null,
                  onTap: onPickOpeningTime,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TimeSlotTile(
                  label: 'Closing Time',
                  value: closingTime != null
                      ? ServiceMarketplaceConstants.formatTimeOfDay(
                          closingTime!,
                        )
                      : 'Select time',
                  isSelected: closingTime != null,
                  onTap: onPickClosingTime,
                ),
              ),
            ],
          ),
          if (errorText != null) ...[
            const SizedBox(height: 10),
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
                    errorText!,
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
}

class _TimeSlotTile extends StatelessWidget {
  final String label;
  final String value;
  final bool isSelected;
  final VoidCallback? onTap;

  const _TimeSlotTile({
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
                  Icons.schedule,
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
