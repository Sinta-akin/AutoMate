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

  // Compatibility fields for legacy tests
  final String description;
  final List<String> services;
  final Map<String, dynamic> operatingHours;
  final double rating;
  final int reviewCount;
  final bool isActive;
  final String? imageUrl;
  final String? email;
  final String? website;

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
    this.description = '',
    this.services = const [],
    this.operatingHours = const {},
    this.rating = 0.0,
    this.reviewCount = 0,
    this.isActive = true,
    this.imageUrl,
    this.email,
    this.website,
  });

  String get id => workshopId;
  String get name => workshopName;
  String get phone => phoneNumber;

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
    String? description,
    List<String>? services,
    Map<String, dynamic>? operatingHours,
    double? rating,
    int? reviewCount,
    bool? isActive,
    String? imageUrl,
    String? email,
    String? website,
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
      description: description ?? this.description,
      services: services ?? this.services,
      operatingHours: operatingHours ?? this.operatingHours,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      isActive: isActive ?? this.isActive,
      imageUrl: imageUrl ?? this.imageUrl,
      email: email ?? this.email,
      website: website ?? this.website,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'workshopId': workshopId,
      'ownerId': ownerId,
      'workshopName': workshopName,
      'name': workshopName,
      'address': address,
      'phoneNumber': phoneNumber,
      'phone': phoneNumber,
      'workingDays': workingDays,
      'openingTime': openingTime,
      'closingTime': closingTime,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'description': description,
      'services': services,
      'operatingHours': operatingHours,
      'rating': rating,
      'reviewCount': reviewCount,
      'isActive': isActive,
      'imageUrl': imageUrl,
      'email': email,
      'website': website,
    };
  }

  Map<String, dynamic> toFirestore() => toMap();

  factory WorkshopModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    final rawDays = map['workingDays'];
    List<String> parsedDays = [];
    if (rawDays is List) {
      parsedDays = rawDays.map((e) => e.toString()).toList();
    }
    return WorkshopModel(
      workshopId: (map['workshopId'] as String?) ?? (map['id'] as String?) ?? documentId ?? '',
      ownerId: (map['ownerId'] as String?) ?? '',
      workshopName: (map['workshopName'] as String?) ?? (map['name'] as String?) ?? '',
      address: (map['address'] as String?) ?? '',
      phoneNumber: (map['phoneNumber'] as String?) ?? (map['phone'] as String?) ?? '',
      workingDays: parsedDays,
      openingTime: (map['openingTime'] as String?) ?? '09:00',
      closingTime: (map['closingTime'] as String?) ?? '18:00',
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
      description: (map['description'] as String?) ?? '',
      services: (map['services'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      operatingHours: (map['operatingHours'] as Map<String, dynamic>?) ?? {},
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (map['reviewCount'] as num?)?.toInt() ?? 0,
      isActive: (map['isActive'] as bool?) ?? true,
      imageUrl: map['imageUrl'] as String?,
      email: map['email'] as String?,
      website: map['website'] as String?,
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

/// Compatibility typedef/alias for legacy tests.
typedef Workshop = WorkshopModel;
