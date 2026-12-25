import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:automate/features/rental_booking/constants/rental_booking_constants.dart';

/// Lifecycle status of a rental booking request.
enum BookingStatus {
  pending('Pending'),
  approved('Approved'),
  rejected('Rejected'),
  cancelled('Cancelled'),
  completed('Completed');

  final String value;
  const BookingStatus(this.value);

  static BookingStatus fromString(String? raw) {
    if (raw == null) return BookingStatus.pending;
    return BookingStatus.values.firstWhere(
      (s) => s.value.toLowerCase() == raw.trim().toLowerCase(),
      orElse: () => BookingStatus.pending,
    );
  }
}

/// Data model representing a rental booking request stored in Firestore.
class RentalBookingModel {
  final String bookingId;
  final String renterId;
  final String renterName;
  final String renterEmail;
  final String ownerId;
  final String vehicleId;
  final String vehicleName;
  final DateTime startDate;
  final DateTime endDate;
  final int rentalDays;
  final double dailyPrice;
  final double totalPrice;
  final BookingStatus status;
  final DateTime createdAt;
  final DateTime? cancelledAt;

  final String? rejectionReason;
  final DateTime? approvedAt;
  final DateTime? rejectedAt;

  const RentalBookingModel({
    required this.bookingId,
    required this.renterId,
    required this.renterName,
    required this.renterEmail,
    required this.ownerId,
    required this.vehicleId,
    required this.vehicleName,
    required this.startDate,
    required this.endDate,
    required this.rentalDays,
    required this.dailyPrice,
    required this.totalPrice,
    this.status = BookingStatus.pending,
    required this.createdAt,
    this.cancelledAt,
    this.rejectionReason,
    this.approvedAt,
    this.rejectedAt,
  });

  /// Whether this booking is actively blocking vehicle dates.
  bool get blocksAvailability => status == BookingStatus.approved;

  /// Returns true when the booking is `Pending` or `Approved` and
  /// today's date is strictly before [startDate].
  bool canCancel({DateTime? now}) {
    if (status != BookingStatus.pending && status != BookingStatus.approved) {
      return false;
    }
    final today = RentalBookingConstants.normalizeDate(now ?? DateTime.now());
    final normalizedStart = RentalBookingConstants.normalizeDate(startDate);
    return today.isBefore(normalizedStart);
  }

  /// Returns a copy of this booking with updated fields.
  RentalBookingModel copyWith({
    BookingStatus? status,
    DateTime? cancelledAt,
    String? rejectionReason,
    DateTime? approvedAt,
    DateTime? rejectedAt,
  }) {
    return RentalBookingModel(
      bookingId: bookingId,
      renterId: renterId,
      renterName: renterName,
      renterEmail: renterEmail,
      ownerId: ownerId,
      vehicleId: vehicleId,
      vehicleName: vehicleName,
      startDate: startDate,
      endDate: endDate,
      rentalDays: rentalDays,
      dailyPrice: dailyPrice,
      totalPrice: totalPrice,
      status: status ?? this.status,
      createdAt: createdAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      approvedAt: approvedAt ?? this.approvedAt,
      rejectedAt: rejectedAt ?? this.rejectedAt,
    );
  }

  /// Serializes this booking into a Firestore-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'bookingId': bookingId,
      'renterId': renterId,
      'renterName': renterName,
      'renterEmail': renterEmail,
      'ownerId': ownerId,
      'vehicleId': vehicleId,
      'vehicleName': vehicleName,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'rentalDays': rentalDays,
      'dailyPrice': dailyPrice,
      'totalPrice': totalPrice,
      'status': status.value,
      'createdAt': Timestamp.fromDate(createdAt),
      if (cancelledAt != null) 'cancelledAt': Timestamp.fromDate(cancelledAt!),
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
      if (approvedAt != null) 'approvedAt': Timestamp.fromDate(approvedAt!),
      if (rejectedAt != null) 'rejectedAt': Timestamp.fromDate(rejectedAt!),
    };
  }

  /// Deserializes a Firestore document or map into [RentalBookingModel].
  factory RentalBookingModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    return RentalBookingModel(
      bookingId: (map['bookingId'] as String?) ?? documentId ?? '',
      renterId: (map['renterId'] as String?) ?? '',
      renterName: (map['renterName'] as String?) ?? 'Renter',
      renterEmail: (map['renterEmail'] as String?) ?? '',
      ownerId: (map['ownerId'] as String?) ?? '',
      vehicleId: (map['vehicleId'] as String?) ?? '',
      vehicleName: (map['vehicleName'] as String?) ?? '',
      startDate: _parseDate(map['startDate']),
      endDate: _parseDate(map['endDate']),
      rentalDays: (map['rentalDays'] as num?)?.toInt() ?? 0,
      dailyPrice: (map['dailyPrice'] as num?)?.toDouble() ?? 0.0,
      totalPrice: (map['totalPrice'] as num?)?.toDouble() ?? 0.0,
      status: BookingStatus.fromString(map['status'] as String?),
      createdAt: _parseDate(map['createdAt']),
      cancelledAt: map['cancelledAt'] != null
          ? _parseDate(map['cancelledAt'])
          : null,
      rejectionReason: map['rejectionReason'] as String?,
      approvedAt: map['approvedAt'] != null
          ? _parseDate(map['approvedAt'])
          : null,
      rejectedAt: map['rejectedAt'] != null
          ? _parseDate(map['rejectedAt'])
          : null,
    );
  }

  static DateTime _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.now();
  }
}
