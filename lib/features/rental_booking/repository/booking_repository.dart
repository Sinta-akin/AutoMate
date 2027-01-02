import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:automate/features/rental_booking/model/booking_model.dart';
import 'package:automate/features/vehicle_rental/model/vehicle.dart';

abstract class BookingRepo {
  Stream<List<BookingModel>> watchUserBookings(String userId);
  Stream<List<BookingModel>> watchItemActiveBookings(String itemId);
  Future<bool> isRangeAvailable(
    String itemId,
    DateTime start,
    DateTime end, {
    String? excludeBookingId,
  });
  Future<List<BookingModel>> getBookingsForOwner(String ownerId);
  Future<List<BookingModel>> getBookingsForRenter(String renterId);
  Future<void> approveBooking(String bookingId);
  Future<void> rejectBooking(String bookingId, {String? reason});
  Future<String> create({
    required Vehicle vehicle,
    required String renterName,
    required DateTime start,
    required DateTime end,
    String? renterId,
    String? notes,
  });
  Future<Set<DateTime>> getUnavailableDates(String vehicleId);
}

class BookingRepository implements BookingRepo {
  static final BookingRepository instance = BookingRepository();
  final FirebaseFirestore _firestore;

  BookingRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<List<BookingModel>> watchUserBookings(String userId) {
    return _firestore
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => BookingModel.fromFirestore(doc))
              .toList(),
        );
  }

  @override
  Stream<List<BookingModel>> watchItemActiveBookings(String itemId) {
    return _firestore
        .collection('bookings')
        .where('itemId', isEqualTo: itemId)
        .where('status', whereIn: ['pending', 'confirmed', 'active'])
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => BookingModel.fromFirestore(doc))
              .toList(),
        );
  }

  @override
  Future<bool> isRangeAvailable(
    String itemId,
    DateTime start,
    DateTime end, {
    String? excludeBookingId,
  }) async {
    final querySnapshot = await _firestore
        .collection('bookings')
        .where('itemId', isEqualTo: itemId)
        .where('status', whereIn: ['pending', 'confirmed', 'active'])
        .get();

    for (var doc in querySnapshot.docs) {
      if (excludeBookingId != null && doc.id == excludeBookingId) continue;
      final data = doc.data();
      final Timestamp? bStartTs = data['startDate'];
      final Timestamp? bEndTs = data['endDate'];
      if (bStartTs == null || bEndTs == null) continue;

      DateTime bStart = bStartTs.toDate();
      DateTime bEnd = bEndTs.toDate();

      if (start.isBefore(bEnd) && end.isAfter(bStart)) {
        return false;
      }
    }
    return true;
  }

  @override
  Future<List<BookingModel>> getBookingsForOwner(String ownerId) async {
    final query = await _firestore
        .collection('bookings')
        .where('ownerId', isEqualTo: ownerId)
        .get();
    return query.docs.map((doc) => BookingModel.fromFirestore(doc)).toList();
  }

  @override
  Future<List<BookingModel>> getBookingsForRenter(String renterId) async {
    final query = await _firestore
        .collection('bookings')
        .where('renterId', isEqualTo: renterId)
        .get();
    return query.docs.map((doc) => BookingModel.fromFirestore(doc)).toList();
  }

  @override
  Future<void> approveBooking(String bookingId) async {
    await updateBookingStatus(bookingId, 'approved');
  }

  @override
  Future<void> rejectBooking(String bookingId, {String? reason}) async {
    await updateBookingStatus(bookingId, 'rejected', note: reason);
  }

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
    return await createBooking(
      userId: renterId ?? 'default_user',
      providerId: vehicle.ownerName,
      itemId: vehicle.id,
      itemTitle: vehicle.title,
      bookingType: 'rental',
      startDate: start,
      endDate: end,
      totalPrice: total,
    );
  }

  @override
  Future<Set<DateTime>> getUnavailableDates(String vehicleId) async {
    final query = await _firestore
        .collection('bookings')
        .where('vehicleId', isEqualTo: vehicleId)
        .where(
          'status',
          whereIn: ['pending', 'confirmed', 'approved', 'active'],
        )
        .get();

    final dates = <DateTime>{};
    for (final doc in query.docs) {
      final data = doc.data();
      final Timestamp? s = data['startDate'] ?? data['createdAt'];
      final Timestamp? e = data['endDate'] ?? data['updatedAt'];
      if (s != null && e != null) {
        var curr = DateTime(s.toDate().year, s.toDate().month, s.toDate().day);
        final endDay = DateTime(
          e.toDate().year,
          e.toDate().month,
          e.toDate().day,
        );
        while (!curr.isAfter(endDay)) {
          dates.add(curr);
          curr = curr.add(const Duration(days: 1));
        }
      }
    }
    return dates;
  }

  Future<String> createBooking({
    required String userId,
    required String providerId,
    required String itemId,
    required String itemTitle,
    String? itemImageUrl,
    required String bookingType,
    required DateTime startDate,
    required DateTime endDate,
    required num totalPrice,
  }) async {
    final startTs = Timestamp.fromDate(startDate);
    final endTs = Timestamp.fromDate(endDate);
    final now = Timestamp.now();

    return await _firestore.runTransaction((transaction) async {
      final querySnapshot = await _firestore
          .collection('bookings')
          .where('itemId', isEqualTo: itemId)
          .where('status', whereIn: ['pending', 'confirmed', 'active'])
          .get();

      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final Timestamp? bStartTs = data['startDate'];
        final Timestamp? bEndTs = data['endDate'];
        if (bStartTs == null || bEndTs == null) continue;

        DateTime bStart = bStartTs.toDate();
        DateTime bEnd = bEndTs.toDate();

        if (startDate.isBefore(bEnd) && endDate.isAfter(bStart)) {
          throw Exception('Selected dates conflict with an existing booking.');
        }
      }

      final docRef = _firestore.collection('bookings').doc();
      final historyEntry = StatusHistoryEntry(
        status: 'pending',
        timestamp: now,
        note: 'Booking requested by user.',
      );

      final booking = BookingModel(
        bookingId: docRef.id,
        userId: userId,
        providerId: providerId,
        itemId: itemId,
        itemTitle: itemTitle,
        itemImageUrl: itemImageUrl,
        bookingType: bookingType,
        vehicleId: itemId,
        vehicleTitle: itemTitle,
        renterId: userId,
        renterName: providerId,
        ownerId: providerId,
        ownerName: providerId,
        dailyPrice: 0,
        totalPrice: totalPrice,
        status: 'pending',
        statusHistory: [historyEntry],
        createdAt: startTs,
        updatedAt: endTs,
        notes: '',
      );

      transaction.set(docRef, booking.toFirestore());
      return docRef.id;
    });
  }

  Future<void> updateBookingStatus(
    String bookingId,
    String newStatus, {
    String? note,
  }) async {
    final docRef = _firestore.collection('bookings').doc(bookingId);
    final now = Timestamp.now();
    final historyEntry = StatusHistoryEntry(
      status: newStatus,
      timestamp: now,
      note: note ?? 'Status updated to $newStatus.',
    );

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) {
        throw Exception('Booking does not exist.');
      }

      transaction.update(docRef, {
        'status': newStatus,
        'updatedAt': now,
        'statusHistory': FieldValue.arrayUnion([historyEntry.toMap()]),
      });
    });
  }
}
