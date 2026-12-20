import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:automate/models/booking_model.dart';

class BookingRepository {
  final FirebaseFirestore _firestore;

  BookingRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Watch user bookings ordered by createdAt descending
  Stream<List<BookingModel>> watchUserBookings(String userId) {
    return _firestore
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => BookingModel.fromFirestore(doc))
            .toList());
  }

  /// Watch item availability and active conflicting bookings in real time
  Stream<List<BookingModel>> watchItemActiveBookings(String itemId) {
    return _firestore
        .collection('bookings')
        .where('itemId', isEqualTo: itemId)
        .where('status', whereIn: ['pending', 'confirmed', 'active'])
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => BookingModel.fromFirestore(doc))
            .toList());
  }

  /// Check if date range is available (no overlap with pending/confirmed/active bookings)
  Future<bool> isRangeAvailable(
      String itemId, DateTime start, DateTime end, {String? excludeBookingId}) async {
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

      // Check overlap: start < bEnd && end > bStart
      if (start.isBefore(bEnd) && end.isAfter(bStart)) {
        return false; // overlap found -> not available
      }
    }
    return true;
  }

  /// Create a new booking using a transaction to guarantee no double booking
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
      // 1. Double check active bookings for overlap inside transaction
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

      // 2. Create new booking doc reference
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
        vehicleId: '',
        vehicleTitle: '',
        renterId: '',
        renterName: '',
        ownerId: '',
        ownerName: '',
        dailyPrice: 0,
        totalPrice: totalPrice,
        status: 'pending',
        statusHistory: [historyEntry],
        createdAt: now,
        updatedAt: now,
        notes: '',
      );

      transaction.set(docRef, booking.toFirestore());
      return docRef.id;
    });
  }

  /// Update booking status with history entry append
  Future<void> updateBookingStatus(
      String bookingId, String newStatus, {String? note}) async {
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