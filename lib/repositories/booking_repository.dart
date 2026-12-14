import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:automate/models/booking_model.dart';
import 'package:automate/models/vehicle.dart';

abstract class BookingRepo {
  Future<String> create({
    required Vehicle vehicle,
    required String renterName,
    required DateTime start,
    required DateTime end,
    String? renterId,
    String? notes,
  });

  Future<List<BookingModel>> getBookingsForOwner(String ownerId);
  Future<List<BookingModel>> getBookingsForRenter(String renterId);
  Future<void> approveBooking(String bookingId);
  Future<void> rejectBooking(String bookingId, {String? reason});
  Future<Set<DateTime>> getUnavailableDates(String vehicleId);
}

class BookingRepository implements BookingRepo {
  static final BookingRepository instance = BookingRepository();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'bookings';

  @override
  Future<String> create({
    required Vehicle vehicle,
    required String renterName,
    required DateTime start,
    required DateTime end,
    String? renterId,
    String? notes,
  }) async {
    final days = end.difference(start).inDays + 1;
    final total = days * vehicle.dailyPrice;
    
    final docRef = _firestore.collection(_collection).doc();
    final newId = docRef.id;

    final newBooking = BookingModel(
      id: newId,
      vehicleId: vehicle.id,
      vehicleTitle: vehicle.title,
      renterId: renterId ?? 'current_user',
      renterName: renterName,
      ownerId: 'owner_rudra', // In a real app, this would be the actual owner ID
      ownerName: vehicle.ownerName,
      startDate: start,
      endDate: end,
      dailyPrice: vehicle.dailyPrice,
      totalPrice: total,
      status: 'pending',
      createdAt: DateTime.now(),
      notes: notes,
    );

    await docRef.set(newBooking.toMap());
    return newId;
  }

  @override
  Future<List<BookingModel>> getBookingsForOwner(String ownerId) async {
    final snapshot = await _firestore
        .collection(_collection)
        .where('ownerId', isEqualTo: ownerId)
        .orderBy('createdAt', descending: true)
        .get();
    
    return snapshot.docs.map((doc) => BookingModel.fromMap(doc.data())).toList();
  }

  @override
  Future<List<BookingModel>> getBookingsForRenter(String renterId) async {
    final snapshot = await _firestore
        .collection(_collection)
        .where('renterId', isEqualTo: renterId)
        .orderBy('createdAt', descending: true)
        .get();
    
    return snapshot.docs.map((doc) => BookingModel.fromMap(doc.data())).toList();
  }

  @override
  Future<void> approveBooking(String bookingId) async {
    await _firestore.collection(_collection).doc(bookingId).update({
      'status': 'approved',
    });
  }

  @override
  Future<void> rejectBooking(String bookingId, {String? reason}) async {
    await _firestore.collection(_collection).doc(bookingId).update({
      'status': 'rejected',
      'notes': reason,
    });
  }

  @override
  Future<Set<DateTime>> getUnavailableDates(String vehicleId) async {
    final snapshot = await _firestore
        .collection(_collection)
        .where('vehicleId', isEqualTo: vehicleId)
        .where('status', isEqualTo: 'approved')
        .get();

    final dates = <DateTime>{};
    for (var doc in snapshot.docs) {
      final b = BookingModel.fromMap(doc.data());
      var cur = DateTime(b.startDate.year, b.startDate.month, b.startDate.day);
      final last = DateTime(b.endDate.year, b.endDate.month, b.endDate.day);
      while (!cur.isAfter(last)) {
        dates.add(cur);
        cur = cur.add(const Duration(days: 1));
      }
    }
    return dates;
  }
}
}
