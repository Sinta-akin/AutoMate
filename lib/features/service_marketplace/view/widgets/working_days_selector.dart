import 'package:flutter/material.dart';

import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/features/service_marketplace/constants/service_marketplace_constants.dart';

/// Multi-select chip selector for choosing a workshop's operating days.
class WorkingDaysSelector extends StatelessWidget {
  final List<String> selectedDays;
  final ValueChanged<String> onToggleDay;
  final ValueChanged<List<String>>? onSelectPreset;
  final String? errorText;
  final bool enabled;

  const WorkingDaysSelector({
    super.key,
    required this.selectedDays,
    required this.onToggleDay,
    this.onSelectPreset,
    this.errorText,
    this.enabled = true,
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 18,
                    color: AppTheme.primaryBlue,
                  ),
                  SizedBox(width: 8),
                  Text('Working Days', style: AppTheme.sectionHeading),
                ],
              ),
              if (onSelectPreset != null && enabled)
                TextButton(
                  onPressed: () => onSelectPreset!(const [
                    'Sun',
                    'Mon',
                    'Tue',
                    'Wed',
                    'Thu',
                    'Fri',
                  ]),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Sun–Fri',
                    style: TextStyle(
                      color: AppTheme.primaryBlue,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            selectedDays.isEmpty
                ? 'Select all days your workshop is open.'
                : 'Selected: ${selectedDays.join(', ')}',
            style: AppTheme.bodyMedium.copyWith(
              color: selectedDays.isEmpty
                  ? AppTheme.textSecondary
                  : AppTheme.textPrimary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ServiceMarketplaceConstants.allWeekDays.map((day) {
              final isSelected = selectedDays.contains(day);
              return FilterChip(
                label: Text(day),
                selected: isSelected,
                onSelected: enabled ? (_) => onToggleDay(day) : null,
                backgroundColor: AppTheme.scaffoldBackground,
                selectedColor: AppTheme.primaryBlue,
                checkmarkColor: Colors.white,
                side: BorderSide(
                  color: isSelected ? AppTheme.primaryBlue : AppTheme.border,
                ),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : AppTheme.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              );
            }).toList(),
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
