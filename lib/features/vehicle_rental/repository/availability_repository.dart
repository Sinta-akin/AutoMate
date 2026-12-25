  import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:automate/features/rental_booking/repository/booking_repository.dart';
import 'package:automate/features/vehicle_rental/model/vehicle.dart';

abstract class AvailabilityRepo {
  Future<Set<DateTime>> getUnavailableFor(Vehicle vehicle);
  Future<void> blockDate(String vehicleId, DateTime date);
  Future<void> unblockDate(String vehicleId, DateTime date);
  Future<Set<DateTime>> getOwnerBlockedDates(String vehicleId);
}

class AvailabilityRepository implements AvailabilityRepo {
  static final AvailabilityRepository instance = AvailabilityRepository();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'availability';

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Future<Set<DateTime>> getUnavailableFor(Vehicle vehicle) async {
    final dates = <DateTime>{};

    // 1. Inherent vehicle unavailable dates
    for (final d in vehicle.unavailableDates) {
      dates.add(_dateOnly(d));
    }

    // 2. Owner blocked dates from Firestore
    final ownerBlocked = await getOwnerBlockedDates(vehicle.id);
    dates.addAll(ownerBlocked.map(_dateOnly));

    // 3. Approved bookings from BookingRepository
    final bookedDates = await BookingRepository.instance.getUnavailableDates(
      vehicle.id,
    );
    dates.addAll(bookedDates.map(_dateOnly));

    return dates;
  }

  @override
  Future<void> blockDate(String vehicleId, DateTime date) async {
    final docRef = _firestore.collection(_collection).doc(vehicleId);
    final dateStr = _dateOnly(date).toIso8601String();

    await docRef.set({
      'blockedDates': FieldValue.arrayUnion([dateStr]),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> unblockDate(String vehicleId, DateTime date) async {
    final docRef = _firestore.collection(_collection).doc(vehicleId);
    final dateStr = _dateOnly(date).toIso8601String();

    await docRef.update({
      'blockedDates': FieldValue.arrayRemove([dateStr]),
    });
  }

  @override
  Future<Set<DateTime>> getOwnerBlockedDates(String vehicleId) async {
    final doc = await _firestore.collection(_collection).doc(vehicleId).get();

    if (!doc.exists || doc.data() == null) return {};

    final List<dynamic> dateStrings = doc.data()!['blockedDates'] ?? [];
    return dateStrings.map((d) => DateTime.parse(d as String)).toSet();
  }
}
