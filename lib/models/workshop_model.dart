import 'package:cloud_firestore/cloud_firestore.dart';

/// Workshop business model stored in Firestore.
class Workshop {
  final String id;
  final String ownerId;
  final String name;
  final String description;
  final String address;
  final String phone;
  final String? email;
  final String? website;
  final String? imageUrl;
  final List<String> services;
  final Map<String, dynamic> operatingHours;
  final double rating;
  final int reviewCount;
  final bool isActive;
  final Timestamp createdAt;
  final Timestamp updatedAt;

  const Workshop({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.description,
    required this.address,
    required this.phone,
    this.email,
    this.website,
    this.imageUrl,
    required this.services,
    required this.operatingHours,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates a [Workshop] from a Firestore document snapshot.
  factory Workshop.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Workshop(
      id: doc.id,
      ownerId: data['ownerId'] ?? '',
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      address: data['address'] ?? '',
      phone: data['phone'] ?? '',
      email: data['email'],
      website: data['website'],
      imageUrl: data['imageUrl'],
      services: List<String>.from(data['services'] ?? []),
      operatingHours: Map<String, dynamic>.from(data['operatingHours'] ?? {}),
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (data['reviewCount'] as num?)?.toInt() ?? 0,
      isActive: data['isActive'] ?? true,
      createdAt: data['createdAt'] ?? Timestamp.now(),
      updatedAt: data['updatedAt'] ?? Timestamp.now(),
    );
  }

  /// Serializes this workshop to a Firestore-compatible map.
  Map<String, dynamic> toFirestore() {
    return {
      'ownerId': ownerId,
      'name': name,
      'description': description,
      'address': address,
      'phone': phone,
      if (email != null) 'email': email,
      if (website != null) 'website': website,
      if (imageUrl != null) 'imageUrl': imageUrl,
      'services': services,
      'operatingHours': operatingHours,
      'rating': rating,
      'reviewCount': reviewCount,
      'isActive': isActive,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  /// Returns a copy of this workshop with updated fields.
  Workshop copyWith({
    String? name,
    String? description,
    String? address,
    String? phone,
    String? email,
    String? website,
    String? imageUrl,
    List<String>? services,
    Map<String, dynamic>? operatingHours,
    double? rating,
    int? reviewCount,
    bool? isActive,
  }) {
    return Workshop(
      id: id,
      ownerId: ownerId,
      name: name ?? this.name,
      description: description ?? this.description,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      website: website ?? this.website,
      imageUrl: imageUrl ?? this.imageUrl,
      services: services ?? this.services,
      operatingHours: operatingHours ?? this.operatingHours,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: Timestamp.now(),
    );
  }
}

/// Service package model for workshops.
class ServicePackage {
  final String id;
  final String workshopId;
  final String title;
  final String description;
  final double price;
  final String currency;
  final int estimatedDurationMinutes;
  final List<String> includedItems;
  final String? imageUrl;
  final List<String> categories;
  final bool isActive;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  const ServicePackage({
    required this.id,
    required this.workshopId,
    required this.title,
    required this.description,
    this.price = 0.0,
    this.currency = 'NPR',
    this.estimatedDurationMinutes = 60,
    this.includedItems = const [],
    this.imageUrl,
    this.categories = const [],
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  /// Creates a [ServicePackage] from a Firestore document snapshot.
  factory ServicePackage.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return ServicePackage(
      id: doc.id,
      workshopId: data['workshopId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0.0,
      currency: data['currency'] ?? 'NPR',
      estimatedDurationMinutes: (data['estimatedDurationMinutes'] as num?)?.toInt() ?? 60,
      includedItems: List<String>.from(data['includedItems'] ?? []),
      imageUrl: data['imageUrl'],
      categories: List<String>.from(data['categories'] ?? []),
      isActive: data['isActive'] ?? true,
      createdAt: data['createdAt'],
      updatedAt: data['updatedAt'],
    );
  }

  /// Serializes this service package to a Firestore-compatible map.
  Map<String, dynamic> toFirestore() {
    return {
      'workshopId': workshopId,
      'title': title,
      'description': description,
      'price': price,
      'currency': currency,
      'estimatedDurationMinutes': estimatedDurationMinutes,
      'includedItems': includedItems,
      if (imageUrl != null) 'imageUrl': imageUrl,
      'categories': categories,
      'isActive': isActive,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
    };
  }

  /// Returns a copy of this service package with updated fields.
  ServicePackage copyWith({
    String? title,
    String? description,
    double? price,
    String? currency,
    int? estimatedDurationMinutes,
    List<String>? includedItems,
    String? imageUrl,
    List<String>? categories,
    bool? isActive,
  }) {
    return ServicePackage(
      id: id,
      workshopId: workshopId,
      title: title ?? this.title,
      description: description ?? this.description,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      estimatedDurationMinutes: estimatedDurationMinutes ?? this.estimatedDurationMinutes,
      includedItems: includedItems ?? this.includedItems,
      imageUrl: imageUrl ?? this.imageUrl,
      categories: categories ?? this.categories,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? Timestamp.now(),
    );
  }
}
