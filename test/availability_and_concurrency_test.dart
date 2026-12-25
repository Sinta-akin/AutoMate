import 'package:flutter_test/flutter_test.dart';

import 'package:automate/features/rental_booking/constants/rental_booking_constants.dart';
import 'package:automate/features/rental_booking/model/rental_booking_model.dart';
import 'package:automate/features/rental_booking/model/rental_vehicle_model.dart';
import 'package:automate/features/rental_booking/repository/rental_booking_repository.dart';
import 'package:automate/features/rental_booking/viewmodel/rental_booking_viewmodel.dart';

import 'rental_booking_test.dart';

void main() {
  const sampleVehicle = RentalVehicleModel(
    id: 'veh_concurrency_1',
    ownerId: 'owner_888',
    name: 'Toyota Fortuner 4x4',
    brand: 'Toyota',
    model: 'Fortuner',
    year: 2023,
    transmission: 'Automatic',
    fuelType: 'Diesel',
    seats: 7,
    dailyPrice: 9500,
    location: 'Kathmandu, Lazimpat',
  );

  group('US-M2-07: Vehicle Availability Calendar Requirements', () {
    test('Approved bookings block calendar dates while Pending bookings do not block dates for other renters', () async {
      final repo = FakeRentalBookingRepository(hasLicence: true);
      final today = RentalBookingConstants.normalizeDate(DateTime.now());

      final start = today.add(const Duration(days: 2));
      final end = today.add(const Duration(days: 5));

      // 1. Create a pending booking
      final pendingBooking = await repo.createBooking(
        vehicle: sampleVehicle,
        startDate: start,
        endDate: end,
      );
      expect(pendingBooking.status, BookingStatus.pending);

      final vm = RentalBookingViewModel(
        vehicle: sampleVehicle,
        repository: repo,
      );
      vm.startWatchingAvailability();
      await Future.delayed(Duration.zero);

      // Pending booking does not block availability for other renters
      expect(vm.isDateAvailable(start), isTrue);

      // 2. Approve the booking -> Approved booking blocks dates
      await repo.approveBooking(bookingId: pendingBooking.bookingId);
      await Future.delayed(Duration.zero);

      expect(vm.isDateAvailable(start), isFalse);
      expect(vm.isDateAvailable(start.add(const Duration(days: 1))), isFalse);
      expect(vm.isDateAvailable(end), isTrue); // Exclusive end date

      vm.dispose();
      repo.dispose();
    });

    test('Past dates are rejected by date validation', () {
      final repo = FakeRentalBookingRepository();
      final vm = RentalBookingViewModel(
        vehicle: sampleVehicle,
        repository: repo,
      );

      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      vm.selectStartDate(yesterday);
      vm.selectEndDate(DateTime.now().add(const Duration(days: 2)));

      expect(vm.isDateSelectionValid, isFalse);
      expect(vm.dateError, 'Start date cannot be in the past.');

      vm.dispose();
      repo.dispose();
    });
  });

  group('US-M2-08: Real-Time Availability & Concurrency Requirements', () {
    test('Displays date error if requested range overlaps with an Approved booking', () async {
      final repo = FakeRentalBookingRepository(hasLicence: true);
      final today = RentalBookingConstants.normalizeDate(DateTime.now());

      final start = today.add(const Duration(days: 3));
      final end = today.add(const Duration(days: 6));

      final firstBk = await repo.createBooking(
        vehicle: sampleVehicle,
        startDate: start,
        endDate: end,
      );
      await repo.approveBooking(bookingId: firstBk.bookingId);

      final vm = RentalBookingViewModel(
        vehicle: sampleVehicle,
        repository: repo,
      );
      vm.startWatchingAvailability();
      await Future.delayed(Duration.zero);

      // Try selecting overlapping range: start + 1 day to end + 1 day
      vm.selectStartDate(start.add(const Duration(days: 1)));
      vm.selectEndDate(end.add(const Duration(days: 1)));

      expect(vm.isDateSelectionValid, isFalse);
      expect(vm.dateError, 'Selected dates overlap with an existing booking.');

      vm.dispose();
      repo.dispose();
    });

    test('Atomic Concurrency Safety: Overlapping approval attempts fail transactionally', () async {
      final repo = FakeRentalBookingRepository(hasLicence: true);
      final today = RentalBookingConstants.normalizeDate(DateTime.now());

      final start = today.add(const Duration(days: 5));
      final end = today.add(const Duration(days: 9));

      // Renter 1 submits Pending request for dates [5, 9]
      final req1 = await repo.createBooking(
        vehicle: sampleVehicle,
        startDate: start,
        endDate: end,
      );

      // Renter 2 submits Pending request for overlapping dates [6, 10]
      final req2 = await repo.createBooking(
        vehicle: sampleVehicle,
        startDate: start.add(const Duration(days: 1)),
        endDate: end.add(const Duration(days: 1)),
      );

      expect(req1.status, BookingStatus.pending);
      expect(req2.status, BookingStatus.pending);

      // Owner approves Renter 1 request first
      await repo.approveBooking(bookingId: req1.bookingId);
      final updatedReq1 = await repo.getBookingById(req1.bookingId);
      expect(updatedReq1?.status, BookingStatus.approved);

      // Attempt to approve Renter 2 request MUST fail transactionally due to overlapping dates!
      expect(
        () async => await repo.approveBooking(bookingId: req2.bookingId),
        throwsA(
          isA<BookingException>().having(
            (e) => e.message,
            'message',
            contains('overlap'),
          ),
        ),
      );

      // Verify two overlapping Approved bookings NEVER exist for the same vehicle
      final updatedReq2 = await repo.getBookingById(req2.bookingId);
      expect(updatedReq2?.status, BookingStatus.pending);

      repo.dispose();
    });
  });
}
