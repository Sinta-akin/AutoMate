import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:automate/features/service_marketplace/constants/service_marketplace_constants.dart';
import 'package:automate/features/service_marketplace/model/service_package_model.dart';
import 'package:automate/features/service_marketplace/model/workshop_model.dart';

/// Lifecycle status of a workshop service appointment.
enum AppointmentStatus {
  pending('Pending'),
  accepted('Accepted'),
  inProgress('In Progress'),
  completed('Completed'),
  rejected('Rejected'),
  cancelled('Cancelled'),
  confirmed('Confirmed');

  final String value;
  const AppointmentStatus(this.value);

  static AppointmentStatus fromString(String? raw) {
    if (raw == null) return AppointmentStatus.pending;
    return AppointmentStatus.values.firstWhere(
      (s) => s.value.toLowerCase() == raw.trim().toLowerCase(),
      orElse: () => AppointmentStatus.pending,
    );
  }
}

/// Data model representing a booked workshop service appointment.
///
/// Stores immutable snapshots of the service package name, description, fixed
/// price, and estimated duration at booking time so that subsequent edits or
/// deletions of the package never alter historical appointment records.
class ServiceAppointmentModel {
  final String appointmentId;
  final String workshopId;
  final String workshopNameSnapshot;
  final String ownerId;
  final String customerId;
  final String customerName;
  final String packageId;
  final String packageNameSnapshot;
  final String packageDescriptionSnapshot;
  final double priceSnapshot;
  final int durationSnapshot;
  final DateTime scheduledAt;
  final AppointmentStatus status;
  final DateTime createdAt;

  const ServiceAppointmentModel({
    required this.appointmentId,
    required this.workshopId,
    required this.workshopNameSnapshot,
    required this.ownerId,
    required this.customerId,
    required this.customerName,
    required this.packageId,
    required this.packageNameSnapshot,
    required this.packageDescriptionSnapshot,
    required this.priceSnapshot,
    required this.durationSnapshot,
    required this.scheduledAt,
    this.status = AppointmentStatus.pending,
    required this.createdAt,
  });

  String get formattedPrice =>
      ServiceMarketplaceConstants.formatPrice(priceSnapshot);

  String get formattedDuration =>
      ServiceMarketplaceConstants.formatDuration(durationSnapshot);

  /// Creates an appointment capturing immutable booking-time snapshots
  /// from [workshop] and [package].
  factory ServiceAppointmentModel.fromPackageBooking({
    required String appointmentId,
    required WorkshopModel workshop,
    required ServicePackageModel package,
    required String customerId,
    required String customerName,
    required DateTime scheduledAt,
    DateTime? createdAt,
  }) {
    return ServiceAppointmentModel(
      appointmentId: appointmentId,
      workshopId: workshop.workshopId,
      workshopNameSnapshot: workshop.workshopName,
      ownerId: workshop.ownerId,
      customerId: customerId,
      customerName: customerName,
      packageId: package.packageId,
      packageNameSnapshot: package.packageName,
      packageDescriptionSnapshot: package.description,
      priceSnapshot: package.fixedPrice,
      durationSnapshot: package.estimatedDurationMinutes,
      scheduledAt: scheduledAt,
      status: AppointmentStatus.pending,
      createdAt: createdAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'appointmentId': appointmentId,
      'workshopId': workshopId,
      'workshopNameSnapshot': workshopNameSnapshot,
      'ownerId': ownerId,
      'customerId': customerId,
      'customerName': customerName,
      'packageId': packageId,
      'packageNameSnapshot': packageNameSnapshot,
      'packageDescriptionSnapshot': packageDescriptionSnapshot,
      'priceSnapshot': priceSnapshot,
      'durationSnapshot': durationSnapshot,
      'scheduledAt': Timestamp.fromDate(scheduledAt),
      'status': status.value,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ServiceAppointmentModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    return ServiceAppointmentModel(
      appointmentId:
          (map['appointmentId'] as String?) ??
          (map['bookingId'] as String?) ??
          documentId ??
          '',
      workshopId:
          (map['workshopId'] as String?) ??
          (map['providerId'] as String?) ??
          '',
      workshopNameSnapshot:
          (map['workshopNameSnapshot'] as String?) ??
          (map['workshopName'] as String?) ??
          'Workshop',
      ownerId:
          (map['ownerId'] as String?) ?? (map['providerId'] as String?) ?? '',
      customerId:
          (map['customerId'] as String?) ?? (map['userId'] as String?) ?? '',
      customerName: (map['customerName'] as String?) ?? 'Customer',
      packageId:
          (map['packageId'] as String?) ?? (map['itemId'] as String?) ?? '',
      packageNameSnapshot:
          (map['packageNameSnapshot'] as String?) ??
          (map['packageName'] as String?) ??
          (map['itemTitle'] as String?) ??
          'Service Package',
      packageDescriptionSnapshot:
          (map['packageDescriptionSnapshot'] as String?) ??
          (map['description'] as String?) ??
          '',
      priceSnapshot:
          (map['priceSnapshot'] as num?)?.toDouble() ??
          (map['totalPrice'] as num?)?.toDouble() ??
          0.0,
      durationSnapshot:
          (map['durationSnapshot'] as num?)?.toInt() ??
          (map['estimatedDurationMinutes'] as num?)?.toInt() ??
          0,
      scheduledAt: _parseDate(map['scheduledAt'] ?? map['startDate']),
      status: AppointmentStatus.fromString(map['status'] as String?),
      createdAt: _parseDate(map['createdAt']),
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
