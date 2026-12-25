import 'package:automate/features/rental_booking/model/booking_model.dart';
import 'package:automate/features/rental_booking/repository/booking_repository.dart';

import 'package:automate/core/utils/base_view_model.dart';

class BookingsViewModel extends BaseViewModel {
  final BookingRepository _repository;
  List<BookingModel> _bookings = [];

  BookingsViewModel({BookingRepository? repository})
    : _repository = repository ?? BookingRepository();

  List<BookingModel> get bookings => _bookings;

  Future<void> loadUserBookings(String userId) async {
    await runGuarded(() async {
      _repository.watchUserBookings(userId).listen((bookings) {
        _bookings = bookings;
        notifyListeners();
      });
    });
  }

  List<BookingModel> get activeBookings => _bookings
      .where((b) => ['pending', 'confirmed', 'active'].contains(b.status))
      .toList();

  List<BookingModel> get pastBookings => _bookings
      .where((b) => ['completed', 'cancelled'].contains(b.status))
      .toList();

  Future<void> updateBookingStatus(
    String bookingId,
    String newStatus, {
    String? note,
  }) async {
    await runGuarded(() async {
      await _repository.updateBookingStatus(bookingId, newStatus, note: note);
    });
  }

  Future<bool> isRangeAvailable(
    String itemId,
    DateTime start,
    DateTime end, {
    String? excludeBookingId,
  }) async {
    return _repository.isRangeAvailable(
      itemId,
      start,
      end,
      excludeBookingId: excludeBookingId,
    );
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
    final result = await runGuarded(() async {
      return await _repository.createBooking(
        userId: userId,
        providerId: providerId,
        itemId: itemId,
        itemTitle: itemTitle,
        itemImageUrl: itemImageUrl,
        bookingType: bookingType,
        startDate: startDate,
        endDate: endDate,
        totalPrice: totalPrice,
      );
    });
    await loadUserBookings(userId);
    return result;
  }
}
