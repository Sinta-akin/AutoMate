import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:automate/features/bookings/data/models/booking_model.dart';
import 'package:automate/features/bookings/data/repositories/booking_repository.dart';

final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  return BookingRepository();
});

/// Stream of user bookings for current authenticated user
final userBookingsStreamProvider = StreamProvider.autoDispose<List<BookingModel>>((ref) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    return Stream.value([]);
  }
  final repo = ref.watch(bookingRepositoryProvider);
  return repo.watchUserBookings(user.uid);
});

/// Stream of active bookings / availability for a specific listing/item
final itemActiveBookingsStreamProvider =
    StreamProvider.autoDispose.family<List<BookingModel>, String>((ref, itemId) {
  final repo = ref.watch(bookingRepositoryProvider);
  return repo.watchItemActiveBookings(itemId);
});
