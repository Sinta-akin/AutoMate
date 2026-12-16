import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:automate/features/service_marketplace/constants/service_marketplace_constants.dart';

/// Data model representing a registered automotive workshop stored in Firestore.
class WorkshopModel {
  final String workshopId;
  final String ownerId;
  final String workshopName;
  final String address;
  final String phoneNumber;
  final List<String> workingDays;
  final String openingTime; // Canonical 24h 'HH:mm'
  final String closingTime; // Canonical 24h 'HH:mm'
  final DateTime createdAt;
  final DateTime updatedAt;

  const WorkshopModel({
    required this.workshopId,
    required this.ownerId,
    required this.workshopName,
    required this.address,
    required this.phoneNumber,
    required this.workingDays,
    required this.openingTime,
    required this.closingTime,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Formatted working hours label, e.g. `9:00 AM – 6:00 PM`.
  String get formattedWorkingHours =>
      '${ServiceMarketplaceConstants.formatTimeString(openingTime)} – '
      '${ServiceMarketplaceConstants.formatTimeString(closingTime)}';

  /// Formatted working days summary, e.g. `Sun, Mon, Tue, Wed, Thu, Fri`.
  String get formattedWorkingDays => workingDays.join(', ');

  WorkshopModel copyWith({
    String? workshopId,
    String? ownerId,
    String? workshopName,
    String? address,
    String? phoneNumber,
    List<String>? workingDays,
    String? openingTime,
    String? closingTime,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return WorkshopModel(
      workshopId: workshopId ?? this.workshopId,
      ownerId: ownerId ?? this.ownerId,
      workshopName: workshopName ?? this.workshopName,
      address: address ?? this.address,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      workingDays: workingDays ?? this.workingDays,
      openingTime: openingTime ?? this.openingTime,
      closingTime: closingTime ?? this.closingTime,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'workshopId': workshopId,
      'ownerId': ownerId,
      'workshopName': workshopName,
      'address': address,
      'phoneNumber': phoneNumber,
      'workingDays': workingDays,
      'openingTime': openingTime,
      'closingTime': closingTime,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  factory WorkshopModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    final rawDays = map['workingDays'];
    final parsedDays = rawDays is List
        ? rawDays
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];

    return WorkshopModel(
      workshopId: (map['workshopId'] as String?) ?? documentId ?? '',
      ownerId: (map['ownerId'] as String?) ?? '',
      workshopName: (map['workshopName'] as String?) ?? '',
      address: (map['address'] as String?) ?? '',
      phoneNumber: (map['phoneNumber'] as String?) ?? '',
      workingDays: parsedDays,
      openingTime: (map['openingTime'] as String?) ?? '09:00',
      closingTime: (map['closingTime'] as String?) ?? '18:00',
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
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
