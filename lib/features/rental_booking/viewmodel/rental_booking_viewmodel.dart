import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:automate/features/rental_booking/constants/rental_booking_constants.dart';
import 'package:automate/features/rental_booking/model/rental_booking_model.dart';
import 'package:automate/features/rental_booking/model/rental_vehicle_model.dart';
import 'package:automate/features/rental_booking/repository/rental_booking_repository.dart';

/// Outcome of attempting to submit a booking request.
enum BookingSubmissionOutcome {
  success,
  requiresDrivingLicence,
  requiresAuth,
  validationError,
  failure,
}

/// ViewModel managing rental date selection, dynamic price calculation,
/// driving licence verification, and Firestore booking creation.
class RentalBookingViewModel extends ChangeNotifier {
  final RentalVehicleModel vehicle;
  final RentalBookingRepository _repository;

  DateTime? _startDate;
  DateTime? _endDate;

  bool _isCheckingLicence = false;
  bool _isSubmitting = false;
  bool? _hasDrivingLicence;

  String? _dateError;
  String? _errorMessage;
  String? _successMessage;
  RentalBookingModel? _submittedBooking;
  List<RentalBookingModel> _activeBookings = const [];
  StreamSubscription<List<RentalBookingModel>>? _availabilitySubscription;

  RentalBookingViewModel({
    required this.vehicle,
    RentalBookingRepository? repository,
    DateTime? initialStartDate,
    DateTime? initialEndDate,
  }) : _repository = repository ?? FirebaseRentalBookingRepository() {
    if (initialStartDate != null) {
      _startDate = RentalBookingConstants.normalizeDate(initialStartDate);
    }
    if (initialEndDate != null) {
      _endDate = RentalBookingConstants.normalizeDate(initialEndDate);
    }
    _validateDates();
  }

  // MARK: - Getters

  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  double get dailyPrice => vehicle.dailyPrice;

  /// Number of rental days between [startDate] and [endDate].
  /// Returns 0 if dates are missing or invalid.
  int get rentalDays {
    if (_startDate == null || _endDate == null) return 0;
    final diff = _endDate!.difference(_startDate!).inDays;
    return diff > 0 ? diff : 0;
  }

  /// Dynamically calculated total rental cost (`rentalDays * dailyPrice`).
  double get totalPrice => rentalDays * dailyPrice;

  bool get isCheckingLicence => _isCheckingLicence;
  bool get isSubmitting => _isSubmitting;
  bool get isLoading => _isCheckingLicence || _isSubmitting;
  bool? get hasDrivingLicence => _hasDrivingLicence;

  String? get dateError => _dateError;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  RentalBookingModel? get submittedBooking => _submittedBooking;
  List<RentalBookingModel> get activeBookings => _activeBookings;

  /// Subscribes to active (Pending/Approved) bookings for [vehicle] so
  /// booked dates are blocked and reopened immediately upon cancellation.
  void startWatchingAvailability() {
    _availabilitySubscription?.cancel();
    _availabilitySubscription = _repository
        .watchActiveVehicleBookings(vehicle.id)
        .listen((bookings) {
          _activeBookings = bookings;
          _validateDates();
          notifyListeners();
        });
  }

  /// Returns true if [day] does not fall inside any active booking range.
  bool isDateAvailable(DateTime day) {
    final normalizedDay = RentalBookingConstants.normalizeDate(day);
    for (final booking in _activeBookings) {
      if (!booking.blocksAvailability) continue;
      final start = RentalBookingConstants.normalizeDate(booking.startDate);
      final end = RentalBookingConstants.normalizeDate(booking.endDate);
      if (!normalizedDay.isBefore(start) && normalizedDay.isBefore(end)) {
        return false;
      }
    }
    return true;
  }

  bool _hasDateOverlap(DateTime start, DateTime end) {
    for (final booking in _activeBookings) {
      if (!booking.blocksAvailability) continue;
      final existingStart = RentalBookingConstants.normalizeDate(
        booking.startDate,
      );
      final existingEnd = RentalBookingConstants.normalizeDate(booking.endDate);
      if (start.isBefore(existingEnd) && end.isAfter(existingStart)) {
        return true;
      }
    }
    return false;
  }

  bool get isDateSelectionValid =>
      _startDate != null &&
      _endDate != null &&
      rentalDays >= 1 &&
      _dateError == null;

  bool get canSubmit =>
      isDateSelectionValid && !_isSubmitting && !_isCheckingLicence;

  // MARK: - Date Selection & Calculation

  void selectStartDate(DateTime date) {
    final normalized = RentalBookingConstants.normalizeDate(date);
    _startDate = normalized;
    _errorMessage = null;
    _successMessage = null;

    // If an end date was already picked on or before the new start date,
    // clear it so the user picks a valid later end date.
    if (_endDate != null && !_endDate!.isAfter(normalized)) {
      _endDate = null;
    }

    _validateDates();
    notifyListeners();
  }

  void selectEndDate(DateTime date) {
    final normalized = RentalBookingConstants.normalizeDate(date);
    _endDate = normalized;
    _errorMessage = null;
    _successMessage = null;
    _validateDates();
    notifyListeners();
  }

  void _validateDates() {
    _dateError = null;
    final today = RentalBookingConstants.normalizeDate(DateTime.now());

    if (_startDate != null && _startDate!.isBefore(today)) {
      _dateError = 'Start date cannot be in the past.';
      return;
    }

    if (_startDate != null &&
        _endDate != null &&
        !_endDate!.isAfter(_startDate!)) {
      _dateError = 'End date must be later than the start date.';
      return;
    }

    if (_startDate != null &&
        _endDate != null &&
        _hasDateOverlap(_startDate!, _endDate!)) {
      _dateError = 'Selected dates overlap with an existing booking.';
      return;
    }
  }

  // MARK: - Licence Verification & Booking Submission

  /// Checks whether the current authenticated renter has an uploaded driving licence.
  Future<bool> checkDrivingLicence() async {
    _isCheckingLicence = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.hasUploadedDrivingLicence();
      _hasDrivingLicence = result;
      return result;
    } on BookingException catch (e) {
      _hasDrivingLicence = e.requiresAuth ? null : false;
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Unable to verify driving licence right now.';
      return false;
    } finally {
      _isCheckingLicence = false;
      notifyListeners();
    }
  }

  /// Validates dates, verifies driving licence, and creates a `Pending` booking.
  Future<BookingSubmissionOutcome> submitBooking() async {
    if (_isSubmitting) return BookingSubmissionOutcome.validationError;

    _errorMessage = null;
    _successMessage = null;
    _validateDates();

    if (_startDate == null || _endDate == null) {
      _dateError = 'Please select both start and end dates.';
      notifyListeners();
      return BookingSubmissionOutcome.validationError;
    }

    if (!isDateSelectionValid) {
      notifyListeners();
      return BookingSubmissionOutcome.validationError;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final hasLicence = await _repository.hasUploadedDrivingLicence();
      _hasDrivingLicence = hasLicence;

      if (!hasLicence) {
        _errorMessage = 'Driving licence required. Please upload your driving licence to continue.';
        return BookingSubmissionOutcome.requiresDrivingLicence;
      }

      final created = await _repository.createBooking(
        vehicle: vehicle,
        startDate: _startDate!,
        endDate: _endDate!,
      );

      _submittedBooking = created;
      _successMessage =
          'Booking request submitted! Status: ${created.status.value}';
      return BookingSubmissionOutcome.success;
    } on BookingException catch (e) {
      _errorMessage = e.message;
      if (e.requiresDrivingLicence) {
        _hasDrivingLicence = false;
        return BookingSubmissionOutcome.requiresDrivingLicence;
      }
      if (e.requiresAuth) {
        return BookingSubmissionOutcome.requiresAuth;
      }
      return BookingSubmissionOutcome.failure;
    } catch (_) {
      _errorMessage = 'Something went wrong while submitting your booking.';
      return BookingSubmissionOutcome.failure;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _availabilitySubscription?.cancel();
    super.dispose();
  }
}
