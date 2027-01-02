/// Represents a vehicle selected for rental booking or listed by an owner.
class RentalVehicleModel {
  final String id;
  final String ownerId;
  final String name;
  final String brand;
  final String model;
  final int year;
  final String transmission;
  final String fuelType;
  final int seats;
  final double dailyPrice;
  final String location;
  final String? plateNumber;
  final String? imageUrl;
  final List<String> imageUrls;
  final String? description;
  final String? category;
  final bool isAvailable;

  const RentalVehicleModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.brand,
    required this.model,
    required this.year,
    required this.transmission,
    required this.fuelType,
    required this.seats,
    required this.dailyPrice,
    required this.location,
    this.plateNumber,
    this.imageUrl,
    this.imageUrls = const [],
    this.description,
    this.category,
    this.isAvailable = true,
  });

  /// Convenience getters for UI compatibility
  String get title => name;
  double get pricePerDay => dailyPrice;
  String get pickupLocation => location;
  List<String> get effectiveImageUrls {
    if (imageUrls.isNotEmpty) return imageUrls;
    if (imageUrl != null && imageUrl!.trim().isNotEmpty) return [imageUrl!];
    return const [];
  }

  /// Creates a [RentalVehicleModel] from a Firestore/JSON map.
  factory RentalVehicleModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    final rawImages = map['imageUrls'];
    List<String> parsedImages = [];
    if (rawImages is List) {
      parsedImages = rawImages.map((e) => e.toString()).toList();
    }

    final singleImg = map['imageUrl'] as String?;
    if (parsedImages.isEmpty &&
        singleImg != null &&
        singleImg.trim().isNotEmpty) {
      parsedImages = [singleImg];
    }

    return RentalVehicleModel(
      id: (map['id'] as String?) ?? documentId ?? '',
      ownerId: (map['ownerId'] as String?) ?? '',
      name:
          (map['name'] as String?) ??
          (map['title'] as String?) ??
          '${map['brand'] ?? ''} ${map['model'] ?? ''}'.trim(),
      brand: (map['brand'] as String?) ?? 'Vehicle',
      model: (map['model'] as String?) ?? '',
      year: (map['year'] as num?)?.toInt() ?? 2020,
      transmission: (map['transmission'] as String?) ?? 'Automatic',
      fuelType: (map['fuelType'] as String?) ?? 'Petrol',
      seats: (map['seats'] as num?)?.toInt() ?? 5,
      dailyPrice:
          (map['dailyPrice'] as num?)?.toDouble() ??
          (map['pricePerDay'] as num?)?.toDouble() ??
          0.0,
      location:
          (map['location'] as String?) ??
          (map['pickupLocation'] as String?) ??
          '',
      plateNumber: map['plateNumber'] as String?,
      imageUrl:
          singleImg ?? (parsedImages.isNotEmpty ? parsedImages.first : null),
      imageUrls: parsedImages,
      description: (map['description'] as String?) ?? '',
      category: (map['category'] as String?) ?? 'SUV',
      isAvailable: (map['isAvailable'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ownerId': ownerId,
      'name': name,
      'title': name,
      'brand': brand,
      'model': model,
      'year': year,
      'transmission': transmission,
      'fuelType': fuelType,
      'seats': seats,
      'dailyPrice': dailyPrice,
      'pricePerDay': dailyPrice,
      'location': location,
      'pickupLocation': location,
      if (plateNumber != null) 'plateNumber': plateNumber,
      if (imageUrl != null) 'imageUrl': imageUrl,
      'imageUrls': imageUrls,
      if (description != null) 'description': description,
      if (category != null) 'category': category,
      'isAvailable': isAvailable,
    };
  }
}
