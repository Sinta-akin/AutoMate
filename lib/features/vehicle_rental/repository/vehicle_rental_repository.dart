import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:automate/features/rental_booking/model/rental_vehicle_model.dart';
import 'package:automate/features/rental_booking/constants/rental_booking_constants.dart';

class VehicleRentalRepository {
  final FirebaseFirestore? _firestoreOverride;
  final FirebaseStorage? _storageOverride;
  final FirebaseAuth? _authOverride;

  VehicleRentalRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    FirebaseAuth? auth,
  })  : _firestoreOverride = firestore,
        _storageOverride = storage,
        _authOverride = auth;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;
  FirebaseStorage get _storage =>
      _storageOverride ?? FirebaseStorage.instance;
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;

  String? get currentUserId {
    try {
      return (_authOverride ?? FirebaseAuth.instance).currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  Future<RentalVehicleModel> createListing({
    required String title,
    required double pricePerDay,
    required int seats,
    required String description,
    required String pickupLocation,
    required List<String> imagePaths,
    String brand = 'Vehicle',
    String model = '',
    int year = 2023,
    String transmission = 'Automatic',
    String fuelType = 'Petrol',
    String category = 'SUV',
  }) async {
    final uid = currentUserId ?? 'demo_owner_01';
    final docRef = _firestore
        .collection(RentalBookingConstants.vehiclesCollection)
        .doc();

    List<String> imageUrls = [];
    for (final path in imagePaths) {
      if (path.startsWith('http://') || path.startsWith('https://')) {
        imageUrls.add(path);
      } else {
        try {
          final file = File(path);
          if (await file.exists()) {
            final fileName = file.path.split('/').last.split('\\').last;
            final storagePath =
                'vehicles/$uid/${docRef.id}/${DateTime.now().millisecondsSinceEpoch}_$fileName';
            final ref = _storage.ref().child(storagePath);
            final uploadTask = await ref.putFile(file);
            final url = await uploadTask.ref.getDownloadURL();
            imageUrls.add(url);
          }
        } catch (_) {}
      }
    }

    if (imageUrls.isEmpty) {
      imageUrls = [
        'https://images.unsplash.com/photo-1549399542-7e3f8b79c341?auto=format&fit=crop&w=800&q=80',
      ];
    }

    final vehicle = RentalVehicleModel(
      id: docRef.id,
      ownerId: uid,
      name: title,
      brand: brand,
      model: model.isNotEmpty ? model : title,
      year: year,
      transmission: transmission,
      fuelType: fuelType,
      seats: seats,
      dailyPrice: pricePerDay,
      location: pickupLocation,
      imageUrl: imageUrls.first,
      imageUrls: imageUrls,
      description: description,
      category: category,
      isAvailable: true,
    );

    await docRef.set(vehicle.toMap());
    return vehicle;
  }

  Future<RentalVehicleModel> updateListing({
    required String id,
    required String title,
    required double pricePerDay,
    required int seats,
    required String description,
    required String pickupLocation,
    required List<String> imagePaths,
    String? ownerId,
    String brand = 'Vehicle',
    String model = '',
    int year = 2023,
    String transmission = 'Automatic',
    String fuelType = 'Petrol',
    String category = 'SUV',
    bool isAvailable = true,
  }) async {
    final uid = ownerId ?? currentUserId ?? 'demo_owner_01';
    final docRef = _firestore
        .collection(RentalBookingConstants.vehiclesCollection)
        .doc(id);

    List<String> imageUrls = [];

    for (final path in imagePaths) {
      if (path.startsWith('http://') || path.startsWith('https://')) {
        imageUrls.add(path);
      } else {
        try {
          final file = File(path);
          if (await file.exists()) {
            final fileName = file.path.split('/').last.split('\\').last;
            final storagePath =
                'vehicles/$uid/$id/${DateTime.now().millisecondsSinceEpoch}_$fileName';
            final ref = _storage.ref().child(storagePath);
            final uploadTask = await ref.putFile(file);
            final url = await uploadTask.ref.getDownloadURL();
            imageUrls.add(url);
          }
        } catch (_) {}
      }
    }

    if (imageUrls.isEmpty) {
      imageUrls = [
        'https://images.unsplash.com/photo-1549399542-7e3f8b79c341?auto=format&fit=crop&w=800&q=80',
      ];
    }

    final vehicle = RentalVehicleModel(
      id: id,
      ownerId: uid,
      name: title,
      brand: brand,
      model: model.isNotEmpty ? model : title,
      year: year,
      transmission: transmission,
      fuelType: fuelType,
      seats: seats,
      dailyPrice: pricePerDay,
      location: pickupLocation,
      imageUrl: imageUrls.first,
      imageUrls: imageUrls,
      description: description,
      category: category,
      isAvailable: isAvailable,
    );

    await docRef.set(vehicle.toMap(), SetOptions(merge: true));
    return vehicle;
  }

  Future<void> deleteListing(String vehicleId) async {
    if (vehicleId.trim().isEmpty) return;
    await _firestore
        .collection(RentalBookingConstants.vehiclesCollection)
        .doc(vehicleId)
        .delete();
  }

  Future<List<RentalVehicleModel>> getMyListings() async {
    final uid = currentUserId;
    QuerySnapshot<Map<String, dynamic>> snapshot;
    if (uid != null && uid.isNotEmpty) {
      try {
        snapshot = await _firestore
            .collection(RentalBookingConstants.vehiclesCollection)
            .where('ownerId', isEqualTo: uid)
            .get();
      } catch (_) {
        snapshot = await _firestore
            .collection(RentalBookingConstants.vehiclesCollection)
            .get();
      }
    } else {
      snapshot = await _firestore
          .collection(RentalBookingConstants.vehiclesCollection)
          .get();
    }

    if (snapshot.docs.isEmpty) {
      return _getDemoListings();
    }

    return snapshot.docs.map((doc) {
      return RentalVehicleModel.fromMap(doc.data(), documentId: doc.id);
    }).toList();
  }

  Future<List<RentalVehicleModel>> getAllListings() async {
    try {
      final snapshot = await _firestore
          .collection(RentalBookingConstants.vehiclesCollection)
          .get();
      if (snapshot.docs.isEmpty) {
        return _getDemoListings();
      }
      return snapshot.docs.map((doc) {
        return RentalVehicleModel.fromMap(doc.data(), documentId: doc.id);
      }).toList();
    } catch (_) {
      return _getDemoListings();
    }
  }

  List<RentalVehicleModel> _getDemoListings() {
    final owner = currentUserId ?? 'demo_owner_01';
    return [
      RentalVehicleModel(
        id: 'demo_v_1',
        ownerId: owner,
        name: 'Toyota Fortuner 4x4',
        brand: 'Toyota',
        model: 'Fortuner',
        year: 2022,
        transmission: 'Automatic',
        fuelType: 'Diesel',
        seats: 7,
        dailyPrice: 9500,
        location: 'Kathmandu, Lazimpat',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Spacious and powerful 7-seater SUV, perfect for mountain roads and family trips.',
        category: 'SUV',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_2',
        ownerId: owner,
        name: 'Suzuki Swift VXi',
        brand: 'Suzuki',
        model: 'Swift',
        year: 2021,
        transmission: 'Manual',
        fuelType: 'Petrol',
        seats: 5,
        dailyPrice: 3800,
        location: 'Lalitpur, Jawalakhel',
        imageUrl: 'https://images.unsplash.com/photo-1590362891991-f776e747a588?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1590362891991-f776e747a588?auto=format&fit=crop&w=800&q=80'],
        description: 'Fuel-efficient and easy to drive in city traffic.',
        category: 'Hatchback',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_3',
        ownerId: owner,
        name: 'Hyundai Creta SX',
        brand: 'Hyundai',
        model: 'Creta',
        year: 2023,
        transmission: 'Automatic',
        fuelType: 'Diesel',
        seats: 5,
        dailyPrice: 3500,
        location: 'Kathmandu, Thamel',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Spacious SUV with excellent comfort and modern features.',
        category: 'SUV',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_4',
        ownerId: owner,
        name: 'Tesla Model 3',
        brand: 'Tesla',
        model: 'Model 3',
        year: 2024,
        transmission: 'Automatic',
        fuelType: 'Electric',
        seats: 5,
        dailyPrice: 6000,
        location: 'Kathmandu, Durbar Marg',
        imageUrl: 'https://images.unsplash.com/photo-1560958089-b8a1929cea89?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1560958089-b8a1929cea89?auto=format&fit=crop&w=800&q=80'],
        description: 'Fully electric luxury sedan with autopilot and premium features.',
        category: 'Electric',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_5',
        ownerId: owner,
        name: 'Ford Ranger Wildtrak',
        brand: 'Ford',
        model: 'Ranger',
        year: 2022,
        transmission: 'Automatic',
        fuelType: 'Diesel',
        seats: 5,
        dailyPrice: 8500,
        location: 'Pokhara, Lakeside',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Heavy duty 4x4 pickup truck ready for off-road adventures.',
        category: 'Pickup',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_6',
        ownerId: owner,
        name: 'Mahindra Scorpio N',
        brand: 'Mahindra',
        model: 'Scorpio',
        year: 2023,
        transmission: 'Manual',
        fuelType: 'Diesel',
        seats: 7,
        dailyPrice: 7000,
        location: 'Kathmandu, Chabehil',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Rugged 7-seater SUV suitable for highway and rural terrain.',
        category: 'SUV',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_7',
        ownerId: owner,
        name: 'Royal Enfield Classic 350',
        brand: 'Royal Enfield',
        model: 'Classic 350',
        year: 2022,
        transmission: 'Manual',
        fuelType: 'Petrol',
        seats: 2,
        dailyPrice: 1500,
        location: 'Bhaktapur, Durbar Square',
        imageUrl: 'https://images.unsplash.com/photo-1558981806-ec527fa84c39?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1558981806-ec527fa84c39?auto=format&fit=crop&w=800&q=80'],
        description: 'Iconic motorcycle for scenic highway cruises.',
        category: 'Bike',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_8',
        ownerId: owner,
        name: 'Vespa LX 125',
        brand: 'Vespa',
        model: 'LX 125',
        year: 2021,
        transmission: 'Automatic',
        fuelType: 'Petrol',
        seats: 2,
        dailyPrice: 900,
        location: 'Lalitpur, Patan',
        imageUrl: 'https://images.unsplash.com/photo-1558981806-ec527fa84c39?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1558981806-ec527fa84c39?auto=format&fit=crop&w=800&q=80'],
        description: 'Stylish and lightweight scooter for swift city commutes.',
        category: 'Scooter',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_9',
        ownerId: owner,
        name: 'Kia Carnival Limousine',
        brand: 'Kia',
        model: 'Carnival',
        year: 2023,
        transmission: 'Automatic',
        fuelType: 'Diesel',
        seats: 8,
        dailyPrice: 12000,
        location: 'Kathmandu, Baneshwor',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Ultra-luxurious 8-seater van for VIP group travel.',
        category: 'Van',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_10',
        ownerId: owner,
        name: 'BMW 5 Series M Sport',
        brand: 'BMW',
        model: '5 Series',
        year: 2023,
        transmission: 'Automatic',
        fuelType: 'Petrol',
        seats: 5,
        dailyPrice: 18000,
        location: 'Kathmandu, Naxal',
        imageUrl: 'https://images.unsplash.com/photo-1555215695-3004980ad54e?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1555215695-3004980ad54e?auto=format&fit=crop&w=800&q=80'],
        description: 'Premium executive luxury sedan for special occasions.',
        category: 'Luxury',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_11',
        ownerId: owner,
        name: 'Mercedes-Benz C-Class',
        brand: 'Mercedes-Benz',
        model: 'C-Class',
        year: 2023,
        transmission: 'Automatic',
        fuelType: 'Petrol',
        seats: 5,
        dailyPrice: 19500,
        location: 'Kathmandu, Baluwatar',
        imageUrl: 'https://images.unsplash.com/photo-1555215695-3004980ad54e?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1555215695-3004980ad54e?auto=format&fit=crop&w=800&q=80'],
        description: 'First-class comfort and prestige luxury experience.',
        category: 'Luxury',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_12',
        ownerId: owner,
        name: 'Honda City ZX',
        brand: 'Honda',
        model: 'City',
        year: 2022,
        transmission: 'CVT',
        fuelType: 'Petrol',
        seats: 5,
        dailyPrice: 4200,
        location: 'Lalitpur, Sanepa',
        imageUrl: 'https://images.unsplash.com/photo-1590362891991-f776e747a588?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1590362891991-f776e747a588?auto=format&fit=crop&w=800&q=80'],
        description: 'Smooth driving sedan with spacious rear legroom.',
        category: 'Sedan',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_13',
        ownerId: owner,
        name: 'Hyundai i20 Asta',
        brand: 'Hyundai',
        model: 'i20',
        year: 2022,
        transmission: 'Manual',
        fuelType: 'Petrol',
        seats: 5,
        dailyPrice: 3200,
        location: 'Kathmandu, Kirtipur',
        imageUrl: 'https://images.unsplash.com/photo-1590362891991-f776e747a588?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1590362891991-f776e747a588?auto=format&fit=crop&w=800&q=80'],
        description: 'Stylish hatchback packed with tech features.',
        category: 'Hatchback',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_14',
        ownerId: owner,
        name: 'Nissan Kicks XV',
        brand: 'Nissan',
        model: 'Kicks',
        year: 2021,
        transmission: 'Manual',
        fuelType: 'Petrol',
        seats: 5,
        dailyPrice: 4800,
        location: 'Chitwan, Bharatpur',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Reliable crossover SUV for national park trips.',
        category: 'SUV',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_15',
        ownerId: owner,
        name: 'Jeep Compass Limited',
        brand: 'Jeep',
        model: 'Compass',
        year: 2022,
        transmission: 'Automatic',
        fuelType: 'Diesel',
        seats: 5,
        dailyPrice: 8000,
        location: 'Pokhara, New Road',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Premium 4x4 SUV with panoramic sunroof.',
        category: 'SUV',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_16',
        ownerId: owner,
        name: 'Tata Nexon EV Max',
        brand: 'Tata',
        model: 'Nexon EV',
        year: 2023,
        transmission: 'Automatic',
        fuelType: 'Electric',
        seats: 5,
        dailyPrice: 4500,
        location: 'Lalitpur, Jhamsikhel',
        imageUrl: 'https://images.unsplash.com/photo-1560958089-b8a1929cea89?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1560958089-b8a1929cea89?auto=format&fit=crop&w=800&q=80'],
        description: 'Eco-friendly electric SUV with long battery range.',
        category: 'Electric',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_17',
        ownerId: owner,
        name: 'MG ZS EV Exclusive',
        brand: 'MG',
        model: 'ZS EV',
        year: 2023,
        transmission: 'Automatic',
        fuelType: 'Electric',
        seats: 5,
        dailyPrice: 5200,
        location: 'Kathmandu, Lazimpat',
        imageUrl: 'https://images.unsplash.com/photo-1560958089-b8a1929cea89?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1560958089-b8a1929cea89?auto=format&fit=crop&w=800&q=80'],
        description: 'Modern electric SUV with smart connectivity.',
        category: 'Electric',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_18',
        ownerId: owner,
        name: 'Bajaj Pulsar 220F',
        brand: 'Bajaj',
        model: 'Pulsar 220F',
        year: 2021,
        transmission: 'Manual',
        fuelType: 'Petrol',
        seats: 2,
        dailyPrice: 1200,
        location: 'Kathmandu, Kapan',
        imageUrl: 'https://images.unsplash.com/photo-1558981806-ec527fa84c39?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1558981806-ec527fa84c39?auto=format&fit=crop&w=800&q=80'],
        description: 'Sporty motor bike for quick solo or duo travel.',
        category: 'Bike',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_19',
        ownerId: owner,
        name: 'TVS Ntorq 125 Race Edition',
        brand: 'TVS',
        model: 'Ntorq 125',
        year: 2022,
        transmission: 'Automatic',
        fuelType: 'Petrol',
        seats: 2,
        dailyPrice: 800,
        location: 'Kathmandu, Tinkune',
        imageUrl: 'https://images.unsplash.com/photo-1558981806-ec527fa84c39?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1558981806-ec527fa84c39?auto=format&fit=crop&w=800&q=80'],
        description: 'Sporty scooter with Bluetooth navigation dial.',
        category: 'Scooter',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_20',
        ownerId: owner,
        name: 'Toyota Hilux Revo',
        brand: 'Toyota',
        model: 'Hilux',
        year: 2023,
        transmission: 'Manual',
        fuelType: 'Diesel',
        seats: 5,
        dailyPrice: 11000,
        location: 'Butwal, Rupandehi',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Indestructible double-cab pickup for heavy loads.',
        category: 'Pickup',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_21',
        ownerId: owner,
        name: 'Force Traveler Super',
        brand: 'Force',
        model: 'Traveler',
        year: 2022,
        transmission: 'Manual',
        fuelType: 'Diesel',
        seats: 8,
        dailyPrice: 9500,
        location: 'Kathmandu, Gongabu',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Spacious 8-seater tourer van for big group journeys.',
        category: 'Van',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_22',
        ownerId: owner,
        name: 'Toyota RAV4 Hybrid',
        brand: 'Toyota',
        model: 'RAV4',
        year: 2023,
        transmission: 'Automatic',
        fuelType: 'Petrol',
        seats: 5,
        dailyPrice: 9000,
        location: 'Kathmandu, Maharajgunj',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Hybrid SUV combining efficiency with AWD power.',
        category: 'SUV',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_23',
        ownerId: owner,
        name: 'Mazda CX-5 Turbo',
        brand: 'Mazda',
        model: 'CX-5',
        year: 2022,
        transmission: 'Automatic',
        fuelType: 'Petrol',
        seats: 5,
        dailyPrice: 7500,
        location: 'Dharan, Sunsari',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Sleek crossover with premium interior craftsmanship.',
        category: 'SUV',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_24',
        ownerId: owner,
        name: 'Audi A4 Technology',
        brand: 'Audi',
        model: 'A4',
        year: 2023,
        transmission: 'Automatic',
        fuelType: 'Petrol',
        seats: 5,
        dailyPrice: 17500,
        location: 'Kathmandu, Durbar Marg',
        imageUrl: 'https://images.unsplash.com/photo-1555215695-3004980ad54e?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1555215695-3004980ad54e?auto=format&fit=crop&w=800&q=80'],
        description: 'High performance German luxury sedan.',
        category: 'Luxury',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_25',
        ownerId: owner,
        name: 'Volkswagen Polo GT TSI',
        brand: 'Volkswagen',
        model: 'Polo GT',
        year: 2021,
        transmission: 'Automatic',
        fuelType: 'Petrol',
        seats: 5,
        dailyPrice: 3600,
        location: 'Kathmandu, Kalanki',
        imageUrl: 'https://images.unsplash.com/photo-1590362891991-f776e747a588?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1590362891991-f776e747a588?auto=format&fit=crop&w=800&q=80'],
        description: 'Punchy turbo hatchback with solid German engineering.',
        category: 'Hatchback',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_26',
        ownerId: owner,
        name: 'Hyundai Venue SX',
        brand: 'Hyundai',
        model: 'Venue',
        year: 2022,
        transmission: 'Manual',
        fuelType: 'Petrol',
        seats: 5,
        dailyPrice: 4000,
        location: 'Biratnagar, Morang',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Compact urban SUV with high seating position.',
        category: 'SUV',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_27',
        ownerId: owner,
        name: 'Suzuki Baleno Alpha',
        brand: 'Suzuki',
        model: 'Baleno',
        year: 2022,
        transmission: 'Automatic',
        fuelType: 'Petrol',
        seats: 5,
        dailyPrice: 3000,
        location: 'Bhaktapur, Suryabinayak',
        imageUrl: 'https://images.unsplash.com/photo-1590362891991-f776e747a588?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1590362891991-f776e747a588?auto=format&fit=crop&w=800&q=80'],
        description: 'Comfortable premium hatchback with low fuel consumption.',
        category: 'Hatchback',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_28',
        ownerId: owner,
        name: 'Yamaha MT-15 V2',
        brand: 'Yamaha',
        model: 'MT-15',
        year: 2023,
        transmission: 'Manual',
        fuelType: 'Petrol',
        seats: 2,
        dailyPrice: 1400,
        location: 'Pokhara, Zero Point',
        imageUrl: 'https://images.unsplash.com/photo-1558981806-ec527fa84c39?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1558981806-ec527fa84c39?auto=format&fit=crop&w=800&q=80'],
        description: 'Agile streetfighter motorbike for enthusiastic riders.',
        category: 'Bike',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_29',
        ownerId: owner,
        name: 'Honda CR-V AWD',
        brand: 'Honda',
        model: 'CR-V',
        year: 2022,
        transmission: 'Automatic',
        fuelType: 'Petrol',
        seats: 7,
        dailyPrice: 9800,
        location: 'Kathmandu, Hattisar',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Smooth 7-seater family SUV with all-wheel drive.',
        category: 'SUV',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_30',
        ownerId: owner,
        name: 'Isuzu D-Max V-Cross',
        brand: 'Isuzu',
        model: 'D-Max',
        year: 2022,
        transmission: 'Automatic',
        fuelType: 'Diesel',
        seats: 5,
        dailyPrice: 8800,
        location: 'Itahari, Sunsari',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Robust lifestyle pickup truck with high ground clearance.',
        category: 'Pickup',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_31',
        ownerId: owner,
        name: 'Toyota Land Cruiser Prado',
        brand: 'Toyota',
        model: 'Prado',
        year: 2022,
        transmission: 'Automatic',
        fuelType: 'Diesel',
        seats: 7,
        dailyPrice: 16000,
        location: 'Kathmandu, Baluwatar',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Heavy luxury SUV equipped for extreme off-road terrain.',
        category: 'SUV',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_32',
        ownerId: owner,
        name: 'Porsche Macan GTS',
        brand: 'Porsche',
        model: 'Macan',
        year: 2023,
        transmission: 'PDK',
        fuelType: 'Petrol',
        seats: 5,
        dailyPrice: 20000,
        location: 'Kathmandu, Naxal',
        imageUrl: 'https://images.unsplash.com/photo-1555215695-3004980ad54e?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1555215695-3004980ad54e?auto=format&fit=crop&w=800&q=80'],
        description: 'Ultimate performance luxury compact SUV.',
        category: 'Luxury',
        isAvailable: true,
      ),
    ];
  }
}
