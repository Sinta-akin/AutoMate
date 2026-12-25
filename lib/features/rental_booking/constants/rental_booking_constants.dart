/// Constants and formatting helpers for the Rental Booking feature.
abstract class RentalBookingConstants {
  // MARK: - Firestore Collections & Fields

  static const String bookingsCollection = 'bookings';
  static const String usersCollection = 'users';
  static const String vehiclesCollection = 'vehicles';

  static const String drivingLicenceField = 'drivingLicence';
  static const String drivingLicenceUrlField = 'drivingLicenceUrl';

  // MARK: - Firebase Storage Paths

  static const String drivingLicencesStorageFolder = 'driving_licences';

  // MARK: - Currency & Formatting

  static const String currencyCode = 'NPR';

  /// Formats a numeric amount using AutoMate's NPR currency convention.
  /// Example: `2000` -> `NPR 2,000`.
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

  /// Formats a [DateTime] as `DD MMM YYYY`, e.g. `12 Dec 2026`.
  static String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _months[date.month - 1];
    return '$day $month ${date.year}';
  }

  /// Normalizes a [DateTime] to midnight (00:00:00) in local time.
  static DateTime normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }
}
