import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:automate/features/rental_booking/model/rental_booking_model.dart';
import 'package:automate/features/rental_booking/repository/rental_booking_repository.dart';

/// ViewModel for the renter's bookings list and cancellation flow (US-M2-12).
class RenterBookingsViewModel extends ChangeNotifier {
  final RentalBookingRepository _repository;

  StreamSubscription<List<RentalBookingModel>>? _subscription;

  List<RentalBookingModel> _bookings = const [];
  bool _isLoading = false;
  bool _isUnauthenticated = false;
  String? _cancellingBookingId;
  String? _errorMessage;
  String? _successMessage;

  RenterBookingsViewModel({RentalBookingRepository? repository})
    : _repository = repository ?? FirebaseRentalBookingRepository();

  List<RentalBookingModel> get bookings => _bookings;
  bool get isLoading => _isLoading;
  bool get isUnauthenticated => _isUnauthenticated;
  String? get cancellingBookingId => _cancellingBookingId;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  /// Subscribes to Firestore bookings belonging to the authenticated renter.
  void startListening({String? renterIdOverride}) {
    _subscription?.cancel();

    final renterId = renterIdOverride ?? _repository.currentUserId;
    if (renterId == null || renterId.isEmpty) {
      _isUnauthenticated = true;
      _isLoading = false;
      _bookings = const [];
      _errorMessage = 'Please sign in to view and manage your bookings.';
      notifyListeners();
      return;
    }

    _isUnauthenticated = false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _subscription = _repository
        .watchRenterBookings(renterId)
        .listen(
          (items) {
            _bookings = items;
            _isLoading = false;
            _errorMessage = null;
            notifyListeners();
          },
          onError: (Object error) {
            _isLoading = false;
            _errorMessage = error is BookingException
                ? error.message
                : 'Failed to load your bookings. Please try again.';
            notifyListeners();
          },
        );
  }

  /// Cancels a `Pending` or `Approved` booking before its start date,
  /// restoring vehicle availability immediately.
  Future<bool> cancelBooking(String bookingId) async {
    if (_cancellingBookingId != null) return false;

    _cancellingBookingId = bookingId;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      await _repository.cancelBooking(bookingId: bookingId);
      _successMessage =
          'Booking cancelled. The vehicle dates are now available again.';
      return true;
    } on BookingException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Could not cancel booking. Please try again.';
      return false;
    } finally {
      _cancellingBookingId = null;
      notifyListeners();
    }
  }

  void refresh({String? renterIdOverride}) {
    startListening(renterIdOverride: renterIdOverride);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
