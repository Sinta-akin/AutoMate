import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:automate/features/service_marketplace/constants/service_marketplace_constants.dart';

/// Data model representing a fixed-price service package offered by a workshop.
class ServicePackageModel {
  final String packageId;
  final String workshopId;
  final String ownerId;
  final String packageName;
  final String description;
  final double fixedPrice;
  final int estimatedDurationMinutes;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Compatibility getters/fields for legacy screens
  final String? _imageUrl;
  final List<String> _includedItems;

  const ServicePackageModel({
    required this.packageId,
    required this.workshopId,
    required this.ownerId,
    required this.packageName,
    required this.description,
    required this.fixedPrice,
    required this.estimatedDurationMinutes,
    required this.createdAt,
    required this.updatedAt,
    String? imageUrl,
    List<String> includedItems = const [],
  }) : _imageUrl = imageUrl,
       _includedItems = includedItems;

  String get id => packageId;
  String get name => packageName;
  String get title => packageName;
  double get price => fixedPrice;
  String? get imageUrl => _imageUrl;
  List<String> get includedItems => _includedItems;

  String get formattedPrice =>
      ServiceMarketplaceConstants.formatPrice(fixedPrice);

  String get formattedDuration =>
      ServiceMarketplaceConstants.formatDuration(estimatedDurationMinutes);

  ServicePackageModel copyWith({
    String? packageId,
    String? workshopId,
    String? ownerId,
    String? packageName,
    String? description,
    double? fixedPrice,
    int? estimatedDurationMinutes,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? imageUrl,
    List<String>? includedItems,
  }) {
    return ServicePackageModel(
      packageId: packageId ?? this.packageId,
      workshopId: workshopId ?? this.workshopId,
      ownerId: ownerId ?? this.ownerId,
      packageName: packageName ?? this.packageName,
      description: description ?? this.description,
      fixedPrice: fixedPrice ?? this.fixedPrice,
      estimatedDurationMinutes:
          estimatedDurationMinutes ?? this.estimatedDurationMinutes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      imageUrl: imageUrl ?? _imageUrl,
      includedItems: includedItems ?? _includedItems,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'packageId': packageId,
      'id': packageId,
      'workshopId': workshopId,
      'ownerId': ownerId,
      'packageName': packageName,
      'name': packageName,
      'title': packageName,
      'description': description,
      'fixedPrice': fixedPrice,
      'price': fixedPrice,
      'estimatedDuration': estimatedDurationMinutes,
      'estimatedDurationMinutes': estimatedDurationMinutes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'imageUrl': _imageUrl,
      'includedItems': _includedItems,
    };
  }

  factory ServicePackageModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    final durationRaw =
        map['estimatedDurationMinutes'] ?? map['estimatedDuration'];
    return ServicePackageModel(
      packageId: (map['packageId'] as String?) ?? (map['id'] as String?) ?? documentId ?? '',
      workshopId: (map['workshopId'] as String?) ?? '',
      ownerId: (map['ownerId'] as String?) ?? '',
      packageName: (map['packageName'] as String?) ?? (map['name'] as String?) ?? (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      fixedPrice: (map['fixedPrice'] as num?)?.toDouble() ?? (map['price'] as num?)?.toDouble() ?? 0.0,
      estimatedDurationMinutes: (durationRaw as num?)?.toInt() ?? 0,
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
      imageUrl: map['imageUrl'] as String?,
      includedItems: (map['includedItems'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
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

typedef ServicePackage = ServicePackageModel;
