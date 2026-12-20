import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:automate/features/bookings/data/repositories/booking_repository.dart';
import 'package:automate/features/bookings/data/models/booking_model.dart';
import 'package:automate/features/rental_booking/model/rental_vehicle_model.dart';

class ServiceAppointmentViewModel extends ChangeNotifier {
  final BookingRepository _bookingRepository;

  // Workshop & Package details
  final String workshopId;
  final String workshopName;
  final String packageId;
  final String packageName;
  final double packagePrice;
  final int durationMinutes; // e.g. 60 minutes
  final int openingHour; // e.g. 9 (9:00 AM)
  final int closingHour; // e.g. 17 (5:00 PM)
  final List<int> closedDays; // e.g. [7] for Sunday

  // State
  DateTime? _selectedDate;
  String? _selectedTimeSlot;
  List<String> _availableTimeSlots = [];
  List<BookingModel> _activeBookings = [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _successMessage;
  
  // User Vehicles
  List<RentalVehicleModel> _userVehicles = [];
  RentalVehicleModel? _selectedVehicle;

  ServiceAppointmentViewModel({
    BookingRepository? bookingRepository,
    required this.workshopId,
    required this.workshopName,
    required this.packageId,
    required this.packageName,
    required this.packagePrice,
    this.durationMinutes = 60,
    this.openingHour = 9,
    this.closingHour = 17,
    this.closedDays = const [7], // Sunday
  }) : _bookingRepository = bookingRepository ?? BookingRepository() {
    _loadUserVehicles();
  }

  // Getters
  DateTime? get selectedDate => _selectedDate;
  String? get selectedTimeSlot => _selectedTimeSlot;
  List<String> get availableTimeSlots => _availableTimeSlots;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  List<RentalVehicleModel> get userVehicles => _userVehicles;
  RentalVehicleModel? get selectedVehicle => _selectedVehicle;

  bool get canSubmit {
    return _selectedDate != null &&
        _selectedTimeSlot != null &&
        _selectedVehicle != null &&
        !_isSubmitting;
  }

  void selectVehicle(RentalVehicleModel vehicle) {
    _selectedVehicle = vehicle;
    notifyListeners();
  }

  /// US-M3-07: Select Appointment Date (future dates only, check closed days)
  void selectDate(DateTime date) {
    final now = DateTime.now();
    final normalizedToday = DateTime(now.year, now.month, now.day);
    final normalizedSelected = DateTime(date.year, date.month, date.day);

    if (normalizedSelected.isBefore(normalizedToday) ||
        normalizedSelected.isAtSameMomentAs(normalizedToday)) {
      _errorMessage = 'Appointments can only be booked for future dates.';
      notifyListeners();
      return;
    }

    if (closedDays.contains(normalizedSelected.weekday)) {
      _errorMessage = 'Workshop is closed on this day of the week.';
      notifyListeners();
      return;
    }

    _selectedDate = normalizedSelected;
    _selectedTimeSlot = null; // Clear old slot when date changes (US-M3-08 requirement)
    _errorMessage = null;
    
    _generateTimeSlotsForDate(normalizedSelected);
    notifyListeners();
  }

  /// US-M3-08: Select Appointment Time Slot generated from workshop hours & package duration
  Future<void> _generateTimeSlotsForDate(DateTime date) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Fetch active bookings for this workshop/package/item on this date
      final snapshot = await FirebaseFirestore.instance
          .collection('bookings')
          .where('providerId', isEqualTo: workshopId)
          .where('status', whereIn: ['pending', 'confirmed', 'active'])
          .get();

      _activeBookings = snapshot.docs
          .map((doc) => BookingModel.fromFirestore(doc))
          .toList();

      List<String> generatedSlots = [];
      int currentMinutes = openingHour * 60;
      final closingMinutes = closingHour * 60;

      while (currentMinutes + durationMinutes <= closingMinutes) {
        final startHour = currentMinutes ~/ 60;
        final startMin = currentMinutes % 60;
        final endMinutes = currentMinutes + durationMinutes;
        final endHour = endMinutes ~/ 60;
        final endMin = endMinutes % 60;

        final startTimeStr = '${startHour.toString().padLeft(2, '0')}:${startMin.toString().padLeft(2, '0')}';
        final endTimeStr = '${endHour.toString().padLeft(2, '0')}:${endMin.toString().padLeft(2, '0')}';
        final slotLabel = '$startTimeStr - $endTimeStr';

        // Check if slot conflicts with any existing Accepted/Pending booking on this date
        bool isConflicting = false;
        final slotStartDateTime = DateTime(
          date.year,
          date.month,
          date.day,
          startHour,
          startMin,
        );
        final slotEndDateTime = DateTime(
          date.year,
          date.month,
          date.day,
          endHour,
          endMin,
        );

        for (final booking in _activeBookings) {
          final bStart = booking.startDate.toDate();
          final bEnd = booking.endDate.toDate();
          // Check overlap
          if (slotStartDateTime.isBefore(bEnd) && slotEndDateTime.isAfter(bStart)) {
            isConflicting = true;
            break;
          }
        }

        if (!isConflicting) {
          generatedSlots.add(slotLabel);
        }

        currentMinutes += durationMinutes;
      }

      _availableTimeSlots = generatedSlots;
    } catch (e) {
      _errorMessage = 'Failed to load available time slots: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void selectTimeSlot(String slot) {
    _selectedTimeSlot = slot;
    notifyListeners();
  }

  Future<void> _loadUserVehicles() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('vehicles')
          .where('ownerId', isEqualTo: user.uid)
          .get();

      _userVehicles = snapshot.docs
          .map((doc) => RentalVehicleModel.fromMap(doc.data(), documentId: doc.id))
          .toList();

      if (_userVehicles.isNotEmpty) {
        _selectedVehicle = _userVehicles.first;
      }
      notifyListeners();
    } catch (_) {
      // Fallback demo vehicle if needed
    }
  }

  /// US-M3-09: Submit Service Appointment with transactional conflict recheck
  Future<bool> submitAppointment() async {
    if (!canSubmit) {
      _errorMessage = 'Please complete all required fields (Vehicle, Date, Time Slot).';
      notifyListeners();
      return false;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _errorMessage = 'Please sign in to submit an appointment.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Parse start and end times from selectedTimeSlot (e.g., "09:00 - 10:00")
      final parts = _selectedTimeSlot!.split(' - ');
      final startParts = parts[0].split(':');
      final endParts = parts[1].split(':');

      final startDateTime = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        int.parse(startParts[0]),
        int.parse(startParts[1]),
      );

      final endDateTime = DateTime(
        _selectedDate!.year,
        _selectedDate!.month,
        _selectedDate!.day,
        int.parse(endParts[0]),
        int.parse(endParts[1]),
      );

      // Submit via BookingRepository (transactional concurrency check)
      await _bookingRepository.createBooking(
        userId: user.uid,
        providerId: workshopId,
        itemId: packageId,
        itemTitle: '$workshopName - $packageName',
        itemImageUrl: _selectedVehicle?.imageUrl,
        bookingType: 'service',
        startDate: startDateTime,
        endDate: endDateTime,
        totalPrice: packagePrice,
      );

      _successMessage = 'Service appointment submitted successfully as Pending.';
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }
}
