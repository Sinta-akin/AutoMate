import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:automate/features/rental_booking/model/rental_booking_model.dart';
import 'package:automate/features/rental_booking/repository/rental_booking_repository.dart';

/// ViewModel for the Vehicle Owner's incoming rental booking requests list.
class OwnerRentalRequestsViewModel extends ChangeNotifier {
  final RentalBookingRepository _repository;

  StreamSubscription<List<RentalBookingModel>>? _subscription;

  List<RentalBookingModel> _requests = const [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _isUnauthenticated = false;

  OwnerRentalRequestsViewModel({RentalBookingRepository? repository})
    : _repository = repository ?? FirebaseRentalBookingRepository();

  List<RentalBookingModel> get requests => _requests;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isUnauthenticated => _isUnauthenticated;
  String? get currentOwnerId => _repository.currentUserId;

  /// Subscribes to Firestore booking requests filtered by the authenticated owner's ID.
  void startListening({String? ownerIdOverride}) {
    _subscription?.cancel();

    final ownerId = ownerIdOverride ?? _repository.currentUserId;
    if (ownerId == null || ownerId.isEmpty) {
      _isUnauthenticated = true;
      _isLoading = false;
      _requests = const [];
      _errorMessage =
          'Please sign in as a vehicle owner to view incoming rental requests.';
      notifyListeners();
      return;
    }

    _isUnauthenticated = false;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _subscription = _repository
        .watchOwnerBookingRequests(ownerId)
        .listen(
          (items) {
            _requests = items;
            _isLoading = false;
            _errorMessage = null;
            notifyListeners();
          },
          onError: (Object error) {
            _isLoading = false;
            _errorMessage = error is BookingException
                ? error.message
                : 'Failed to load rental requests. Please try again.';
            notifyListeners();
          },
        );
  }

  void refresh({String? ownerIdOverride}) {
    startListening(ownerIdOverride: ownerIdOverride);
  }

  Future<bool> approveBooking(String bookingId, {String? ownerIdOverride}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.approveBooking(
        bookingId: bookingId,
        ownerId: ownerIdOverride ?? currentOwnerId,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } on BookingException catch (e) {
      _isLoading = false;
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to approve booking request: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  Future<bool> rejectBooking(
    String bookingId, {
    String? ownerIdOverride,
    String? reason,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.rejectBooking(
        bookingId: bookingId,
        ownerId: ownerIdOverride ?? currentOwnerId,
        reason: reason,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } on BookingException catch (e) {
      _isLoading = false;
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to reject booking request.';
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
