import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:automate/features/rental_booking/model/rental_vehicle_model.dart';
import 'package:automate/features/rental_booking/constants/rental_booking_constants.dart';

class VehicleRentalRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get currentUserId => _auth.currentUser?.uid;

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
    final docRef = _firestore.collection(RentalBookingConstants.vehiclesCollection).doc();

    List<String> imageUrls = [];
    for (final path in imagePaths) {
      if (path.startsWith('http://') || path.startsWith('https://')) {
        imageUrls.add(path);
      } else {
        try {
          final file = File(path);
          if (await file.exists()) {
            final fileName = file.path.split('/').last.split('\\').last;
            final storagePath = 'vehicles/$uid/${docRef.id}/${DateTime.now().millisecondsSinceEpoch}_$fileName';
            final ref = _storage.ref().child(storagePath);
            final uploadTask = await ref.putFile(file);
            final url = await uploadTask.ref.getDownloadURL();
            imageUrls.add(url);
          }
        } catch (_) {}
      }
    }

    if (imageUrls.isEmpty) {
      imageUrls = ['https://images.unsplash.com/photo-1549399542-7e3f8b79c341?auto=format&fit=crop&w=800&q=80'];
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
    final docRef = _firestore.collection(RentalBookingConstants.vehiclesCollection).doc(id);

    List<String> imageUrls = [];

    for (final path in imagePaths) {
      if (path.startsWith('http://') || path.startsWith('https://')) {
        imageUrls.add(path);
      } else {
        try {
          final file = File(path);
          if (await file.exists()) {
            final fileName = file.path.split('/').last.split('\\').last;
            final storagePath = 'vehicles/$uid/$id/${DateTime.now().millisecondsSinceEpoch}_$fileName';
            final ref = _storage.ref().child(storagePath);
            final uploadTask = await ref.putFile(file);
            final url = await uploadTask.ref.getDownloadURL();
            imageUrls.add(url);
          }
        } catch (_) {}
      }
    }

    if (imageUrls.isEmpty) {
      imageUrls = ['https://images.unsplash.com/photo-1549399542-7e3f8b79c341?auto=format&fit=crop&w=800&q=80'];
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
    await _firestore.collection(RentalBookingConstants.vehiclesCollection).doc(vehicleId).delete();
  }

  Future<List<RentalVehicleModel>> getMyListings() async {
    final uid = currentUserId;
    QuerySnapshot snapshot;
    if (uid != null && uid.isNotEmpty) {
      try {
        snapshot = await _firestore
            .collection(RentalBookingConstants.vehiclesCollection)
            .where('ownerId', isEqualTo: uid)
            .get();
      } catch (_) {
        snapshot = await _firestore.collection(RentalBookingConstants.vehiclesCollection).get();
      }
    } else {
      snapshot = await _firestore.collection(RentalBookingConstants.vehiclesCollection).get();
    }

    if (snapshot.docs.isEmpty) {
      return _getDemoListings();
    }

    return snapshot.docs.map((doc) {
      return RentalVehicleModel.fromMap(doc.data() as Map<String, dynamic>, documentId: doc.id);
    }).toList();
  }

  Future<List<RentalVehicleModel>> getAllListings() async {
    try {
      final snapshot = await _firestore.collection(RentalBookingConstants.vehiclesCollection).get();
      if (snapshot.docs.isEmpty) {
        return _getDemoListings();
      }
      return snapshot.docs.map((doc) {
        return RentalVehicleModel.fromMap(doc.data() as Map<String, dynamic>, documentId: doc.id);
      }).toList();
    } catch (_) {
      return _getDemoListings();
    }
  }

  List<RentalVehicleModel> _getDemoListings() {
    return [
      RentalVehicleModel(
        id: 'demo_v_1',
        ownerId: currentUserId ?? 'demo_owner_01',
        name: 'Toyota Corolla 2022',
        brand: 'Toyota',
        model: 'Corolla',
        year: 2022,
        transmission: 'Automatic',
        fuelType: 'Petrol',
        seats: 5,
        dailyPrice: 2500,
        location: 'Kathmandu, Thamel',
        imageUrl: 'https://images.unsplash.com/photo-1590362891991-f776e747a588?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1590362891991-f776e747a588?auto=format&fit=crop&w=800&q=80'],
        description: 'Clean and well maintained Toyota Corolla, great for city driving and long road trips.',
        category: 'Sedan',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_2',
        ownerId: currentUserId ?? 'demo_owner_01',
        name: 'Hyundai Creta SX',
        brand: 'Hyundai',
        model: 'Creta',
        year: 2023,
        transmission: 'Automatic',
        fuelType: 'Diesel',
        seats: 5,
        dailyPrice: 3500,
        location: 'Lalitpur, Jawalakhel',
        imageUrl: 'https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80',
        imageUrls: ['https://images.unsplash.com/photo-1533473359331-0135ef1b58bf?auto=format&fit=crop&w=800&q=80'],
        description: 'Spacious SUV with excellent comfort and modern features.',
        category: 'SUV',
        isAvailable: true,
      ),
      RentalVehicleModel(
        id: 'demo_v_3',
        ownerId: currentUserId ?? 'demo_owner_01',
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
        description: 'Fully electric luxury sedan with autopilot and premium sound system.',
        category: 'Electric',
        isAvailable: true,
      ),
    ];
  }
}
