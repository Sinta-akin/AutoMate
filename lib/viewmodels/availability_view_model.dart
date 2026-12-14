import 'package:flutter/material.dart';
import 'package:automate/repositories/booking_repository.dart';
import 'package:automate/repositories/availability_repository.dart';
import 'package:automate/models/vehicle.dart';

class AvailabilityViewModel extends ChangeNotifier {
  final AvailabilityRepo _availabilityRepo;
  final BookingRepo _bookingRepo;

  AvailabilityViewModel({
    AvailabilityRepo? availabilityRepo,
    BookingRepo? bookingRepo,
  })  : _availabilityRepo = availabilityRepo ?? AvailabilityRepository.instance,
        _bookingRepo = bookingRepo ?? BookingRepository.instance;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  Set<DateTime> _blockedDates = {};
  Set<DateTime> get blockedDates => _blockedDates;

  Set<DateTime> _bookedDates = {};
  Set<DateTime> get bookedDates => _bookedDates;

  Set<DateTime> get allUnavailable => {..._blockedDates, ..._bookedDates};

  Future<void> loadAvailability(Vehicle vehicle) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final allUnavailable = await _availabilityRepo.getUnavailableFor(vehicle);
      final ownerBlocked = await _availabilityRepo.getOwnerBlockedDates(vehicle.id);

      _blockedDates = ownerBlocked;
      _bookedDates = allUnavailable.difference(ownerBlocked);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> toggleDateBlock(String vehicleId, DateTime date) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final tapped = DateTime(date.year, date.month, date.day);
      final isCurrentlyBlocked = _blockedDates.contains(tapped);

      if (isCurrentlyBlocked) {
        await _availabilityRepo.unblockDate(vehicleId, tapped);
        _blockedDates.remove(tapped);
      } else {
        await _availabilityRepo.blockDate(vehicleId, tapped);
        _blockedDates.add(tapped);
      }
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
