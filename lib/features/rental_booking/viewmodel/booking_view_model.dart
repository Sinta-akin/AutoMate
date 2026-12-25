import 'package:flutter/material.dart';
import 'package:automate/features/rental_booking/repository/booking_repository.dart';
import 'package:automate/features/rental_booking/model/booking_model.dart';
import 'package:automate/features/vehicle_rental/repository/availability_repository.dart';
import 'package:automate/features/vehicle_rental/model/vehicle.dart';

class BookingViewModel extends ChangeNotifier {
  final BookingRepo _bookingRepo;
  final AvailabilityRepo _availabilityRepo;

  BookingViewModel({
    BookingRepo? bookingRepo,
    AvailabilityRepo? availabilityRepo,
  }) : _bookingRepo = bookingRepo ?? BookingRepository.instance,
       _availabilityRepo = availabilityRepo ?? AvailabilityRepository.instance;

  bool _loading = false;
  bool get loading => _loading;

  void setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  String? _error;
  String? get error => _error;

  void setErrorMessage(String? value) {
    _error = value;
    notifyListeners();
  }

  List<BookingModel> _ownerBookings = [];
  List<BookingModel> get ownerBookings => _ownerBookings;

  List<BookingModel> _renterBookings = [];
  List<BookingModel> get renterBookings => _renterBookings;

  Set<DateTime> _unavailableDates = {};
  Set<DateTime> get unavailableDates => _unavailableDates;

  String _filter = 'all'; // 'all', 'pending', 'approved', 'rejected'
  String get filter => _filter;

  void setFilter(String value) {
    _filter = value;
    notifyListeners();
  }

  List<BookingModel> get filteredOwnerBookings {
    if (_filter == 'all') return _ownerBookings;
    return _ownerBookings.where((b) => b.status == _filter).toList();
  }

  int get pendingCount =>
      _ownerBookings.where((b) => b.status == 'pending').length;

  int get approvedCount =>
      _ownerBookings.where((b) => b.status == 'approved').length;

  Future<void> fetchOwnerBookings(String ownerId) async {
    setLoading(true);
    setErrorMessage(null);
    try {
      final list = await _bookingRepo.getBookingsForOwner(ownerId);
      _ownerBookings = list;
    } catch (e) {
      setErrorMessage(e.toString());
    } finally {
      setLoading(false);
    }
  }

  Future<void> fetchRenterBookings(String renterId) async {
    setLoading(true);
    setErrorMessage(null);
    try {
      final list = await _bookingRepo.getBookingsForRenter(renterId);
      _renterBookings = list;
    } catch (e) {
      setErrorMessage(e.toString());
    } finally {
      setLoading(false);
    }
  }

  Future<bool> approveBooking(String bookingId) async {
    setLoading(true);
    setErrorMessage(null);
    try {
      await _bookingRepo.approveBooking(bookingId);
      final idx = _ownerBookings.indexWhere((b) => b.id == bookingId);
      if (idx != -1) {
        _ownerBookings[idx] = _ownerBookings[idx].copyWith(status: 'approved');
      }
      notifyListeners();
      return true;
    } catch (e) {
      setErrorMessage(e.toString());
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<bool> rejectBooking(String bookingId, {String? reason}) async {
    setLoading(true);
    setErrorMessage(null);
    try {
      await _bookingRepo.rejectBooking(bookingId, reason: reason);
      final idx = _ownerBookings.indexWhere((b) => b.id == bookingId);
      if (idx != -1) {
        _ownerBookings[idx] = _ownerBookings[idx].copyWith(
          status: 'rejected',
          notes: reason ?? _ownerBookings[idx].notes,
        );
      }
      notifyListeners();
      return true;
    } catch (e) {
      setErrorMessage(e.toString());
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<String?> createBooking({
    required Vehicle vehicle,
    required String renterName,
    required DateTime start,
    required DateTime end,
    String? renterId,
    String? notes,
  }) async {
    setLoading(true);
    setErrorMessage(null);
    try {
      final id = await _bookingRepo.create(
        vehicle: vehicle,
        renterName: renterName,
        start: start,
        end: end,
        renterId: renterId,
        notes: notes,
      );
      return id;
    } catch (e) {
      setErrorMessage(e.toString());
      return null;
    } finally {
      setLoading(false);
    }
  }

  Future<void> loadAvailability(Vehicle vehicle) async {
    setLoading(true);
    setErrorMessage(null);
    try {
      final dates = await _availabilityRepo.getUnavailableFor(vehicle);
      _unavailableDates = dates;
    } catch (e) {
      setErrorMessage(e.toString());
    } finally {
      setLoading(false);
    }
  }

  Future<bool> toggleOwnerDateBlock(
    String vehicleId,
    DateTime date,
    bool currentlyBlocked,
  ) async {
    try {
      if (currentlyBlocked) {
        await _availabilityRepo.unblockDate(vehicleId, date);
        _unavailableDates.remove(date);
      } else {
        await _availabilityRepo.blockDate(vehicleId, date);
        _unavailableDates.add(date);
      }
      notifyListeners();
      return true;
    } catch (e) {
      setErrorMessage(e.toString());
      return false;
    }
  }
}
