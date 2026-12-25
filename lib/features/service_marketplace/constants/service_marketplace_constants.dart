import 'package:flutter/material.dart';

/// Constants, validation helpers, and formatting utilities for the
/// M3 Service Marketplace feature.
abstract class ServiceMarketplaceConstants {
  // MARK: - Firestore Collections & Fields

  static const String workshopsCollection = 'workshops';
  static const String servicePackagesCollection = 'service_packages';
  static const String appointmentsCollection = 'appointments';
  static const String usersCollection = 'users';

  static const String currencyCode = 'NPR';

  // MARK: - Working Days

  static const List<String> allWeekDays = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  // MARK: - Duration Presets (in minutes)

  static const List<int> durationPresetsMinutes = [
    30,
    45,
    60,
    90,
    120,
    180,
    240,
  ];

  // MARK: - Role Validation

  /// Checks whether a raw role string represents a Workshop Owner.
  static bool isWorkshopRoleValue(dynamic rawRole) {
    if (rawRole is List) {
      return rawRole.any(isWorkshopRoleValue);
    }
    if (rawRole is! String) return false;
    final normalized = rawRole.trim().toLowerCase().replaceAll(
      RegExp(r'[\s\-]+'),
      '_',
    );
    return normalized == 'workshop' ||
        normalized == 'workshop_owner' ||
        normalized == 'workshopowner';
  }

  // MARK: - Validation Helpers

  /// Validates a phone number using the same convention as ProfileScreen.
  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    final cleaned = value.trim().replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(cleaned)) {
      return 'Enter a valid phone number (e.g. +977 9812345678)';
    }
    return null;
  }

  // MARK: - Price & Duration Formatting

  /// Formats a numeric amount using AutoMate's NPR currency convention.
  /// Example: `5000` -> `NPR 5,000`.
  static String formatPrice(double amount) {
    final isWhole = amount == amount.roundToDouble();
    final raw = isWhole ? amount.round().toString() : amount.toStringAsFixed(2);
    final parts = raw.split('.');
    final intPart = parts[0];
    final buffer = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      final reverseIndex = intPart.length - i;
      if (i > 0 && reverseIndex % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(intPart[i]);
    }
    final formattedInt = buffer.toString();
    final formatted = parts.length > 1
        ? '$formattedInt.${parts[1]}'
        : formattedInt;
    return '$currencyCode $formatted';
  }

  /// Formats a duration in minutes into a human-readable label.
  /// Example: `90` -> `1 hr 30 mins`, `60` -> `1 hr`, `45` -> `45 mins`.
  static String formatDuration(int minutes) {
    if (minutes <= 0) return '0 mins';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (hours == 0) {
      return '$mins ${mins == 1 ? 'min' : 'mins'}';
    }
    if (mins == 0) {
      return '$hours ${hours == 1 ? 'hr' : 'hrs'}';
    }
    return '$hours ${hours == 1 ? 'hr' : 'hrs'} $mins ${mins == 1 ? 'min' : 'mins'}';
  }

  // MARK: - Working Hours Helpers

  /// Converts a [TimeOfDay] into a canonical `HH:mm` 24-hour string.
  static String encodeTimeOfDay(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Parses an `HH:mm` string into a [TimeOfDay]. Returns null if invalid.
  static TimeOfDay? parseTimeOfDay(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parts = raw.trim().split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  /// Returns minutes since midnight for time comparison.
  static int toMinutesSinceMidnight(TimeOfDay time) =>
      time.hour * 60 + time.minute;

  /// Formats an `HH:mm` string for display (e.g. `09:00` -> `9:00 AM`).
  static String formatTimeString(String raw) {
    final parsed = parseTimeOfDay(raw);
    if (parsed == null) return raw;
    return formatTimeOfDay(parsed);
  }

  /// Formats a [TimeOfDay] as `9:00 AM`.
  static String formatTimeOfDay(TimeOfDay time) {
    final period = time.hour >= 12 ? 'PM' : 'AM';
    final hour12 = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $period';
  }

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Formats a [DateTime] as `12 Dec 2026`.
  static String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _months[date.month - 1];
    return '$day $month ${date.year}';
  }
}
