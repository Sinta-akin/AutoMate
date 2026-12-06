/// Represents a vehicle selected for rental booking.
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
  });

  /// Creates a [RentalVehicleModel] from a Firestore/JSON map.
  factory RentalVehicleModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    return RentalVehicleModel(
      id: (map['id'] as String?) ?? documentId ?? '',
      ownerId: (map['ownerId'] as String?) ?? '',
      name: (map['name'] as String?) ??
          '${map['brand'] ?? ''} ${map['model'] ?? ''}'.trim(),
      brand: (map['brand'] as String?) ?? '',
      model: (map['model'] as String?) ?? '',
      year: (map['year'] as num?)?.toInt() ?? 0,
      transmission: (map['transmission'] as String?) ?? 'Automatic',
      fuelType: (map['fuelType'] as String?) ?? 'Petrol',
      seats: (map['seats'] as num?)?.toInt() ?? 5,
      dailyPrice: (map['dailyPrice'] as num?)?.toDouble() ?? 0.0,
      location: (map['location'] as String?) ?? '',
      plateNumber: map['plateNumber'] as String?,
      imageUrl: map['imageUrl'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ownerId': ownerId,
      'name': name,
      'brand': brand,
      'model': model,
      'year': year,
      'transmission': transmission,
      'fuelType': fuelType,
      'seats': seats,
      'dailyPrice': dailyPrice,
      'location': location,
      if (plateNumber != null) 'plateNumber': plateNumber,
      if (imageUrl != null) 'imageUrl': imageUrl,
    };
  }
}
