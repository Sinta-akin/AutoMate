import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:automate/core/router/app_router.dart';
import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/features/profile/view/document_upload_screen.dart';
import 'package:automate/features/rental_booking/constants/rental_booking_constants.dart';
import 'package:automate/features/rental_booking/model/rental_booking_model.dart';
import 'package:automate/features/rental_booking/model/rental_vehicle_model.dart';
import 'package:automate/features/rental_booking/repository/rental_booking_repository.dart';
import 'package:automate/features/rental_booking/view/owner_rental_requests_screen.dart';
import 'package:automate/features/rental_booking/view/rental_booking_screen.dart';
import 'package:automate/features/rental_booking/view/renter_bookings_screen.dart';
import 'package:automate/features/rental_booking/viewmodel/rental_booking_viewmodel.dart';

class FakeRentalBookingRepository implements RentalBookingRepository {
  bool hasLicence;
  String? userId;
  String userName;
  String userEmail;
  final List<RentalBookingModel> createdBookings = [];
  final StreamController<List<RentalBookingModel>> _ownerStreamController =
      StreamController<List<RentalBookingModel>>.broadcast();
  final StreamController<List<RentalBookingModel>> _renterStreamController =
      StreamController<List<RentalBookingModel>>.broadcast();
  final StreamController<List<RentalBookingModel>> _activeVehicleController =
      StreamController<List<RentalBookingModel>>.broadcast();

  FakeRentalBookingRepository({
    this.hasLicence = true,
    this.userId = 'renter_123',
    this.userName = 'Sujan Thapa',
    this.userEmail = 'sujan@example.com',
  });

  @override
  String? get currentUserId => userId;

  @override
  String get currentUserName => userName;

  @override
  String get currentUserEmail => userEmail;

  @override
  Future<bool> hasUploadedDrivingLicence({String? userId}) async {
    if ((userId ?? this.userId) == null) {
      throw const BookingException(
        'Please sign in to verify your driving licence.',
        requiresAuth: true,
      );
    }
    return hasLicence;
  }

  @override
  Future<String> uploadDrivingLicence({
    required Uint8List bytes,
    required String fileName,
    required String extension,
  }) async {
    hasLicence = true;
    return 'https://example.com/$fileName';
  }

  @override
  Future<RentalBookingModel> createBooking({
    required RentalVehicleModel vehicle,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final days = endDate.difference(startDate).inDays;
    final booking = RentalBookingModel(
      bookingId: 'booking_${createdBookings.length + 1}',
      renterId: userId ?? '',
      renterName: userName,
      renterEmail: userEmail,
      ownerId: vehicle.ownerId,
      vehicleId: vehicle.id,
      vehicleName: vehicle.name,
      startDate: startDate,
      endDate: endDate,
      rentalDays: days,
      dailyPrice: vehicle.dailyPrice,
      totalPrice: days * vehicle.dailyPrice,
      status: BookingStatus.pending,
      createdAt: DateTime.now(),
    );
    createdBookings.add(booking);
    _emitAll();
    return booking;
  }

  @override
  Future<void> cancelBooking({required String bookingId}) async {
    final index = createdBookings.indexWhere((b) => b.bookingId == bookingId);
    if (index == -1) throw const BookingException('Booking not found.');
    final current = createdBookings[index];
    if (!current.canCancel()) {
      throw const BookingException(
        'Bookings can only be cancelled before the rental start date.',
      );
    }
    createdBookings[index] = current.copyWith(
      status: BookingStatus.cancelled,
      cancelledAt: DateTime.now(),
    );
    _emitAll();
  }

  @override
  Future<void> approveBooking({
    required String bookingId,
    String? ownerId,
  }) async {
    final index = createdBookings.indexWhere((b) => b.bookingId == bookingId);
    if (index == -1) throw const BookingException('Booking request not found.');
    final current = createdBookings[index];
    if (current.status != BookingStatus.pending) {
      throw const BookingException('Only pending bookings can be approved.');
    }

    final targetStart = RentalBookingConstants.normalizeDate(current.startDate);
    final targetEnd = RentalBookingConstants.normalizeDate(current.endDate);

    for (final existing in createdBookings) {
      if (existing.bookingId == bookingId) continue;
      if (existing.vehicleId != current.vehicleId) continue;
      if (existing.status != BookingStatus.approved) continue;

      final eStart = RentalBookingConstants.normalizeDate(existing.startDate);
      final eEnd = RentalBookingConstants.normalizeDate(existing.endDate);
      if (targetStart.isBefore(eEnd) && targetEnd.isAfter(eStart)) {
        throw const BookingException(
          'Cannot approve: Selected dates overlap with an already approved booking.',
        );
      }
    }

    createdBookings[index] = current.copyWith(
      status: BookingStatus.approved,
      approvedAt: DateTime.now(),
    );
    _emitAll();
  }

  @override
  Future<void> rejectBooking({
    required String bookingId,
    String? ownerId,
    String? reason,
  }) async {
    final index = createdBookings.indexWhere((b) => b.bookingId == bookingId);
    if (index == -1) throw const BookingException('Booking request not found.');
    final current = createdBookings[index];
    createdBookings[index] = current.copyWith(
      status: BookingStatus.rejected,
      rejectionReason: reason,
      rejectedAt: DateTime.now(),
    );
    _emitAll();
  }

  void _emitAll() {
    _ownerStreamController.add(List.unmodifiable(createdBookings));
    _renterStreamController.add(List.unmodifiable(createdBookings));
    _activeVehicleController.add(
      createdBookings.where((b) => b.blocksAvailability).toList(),
    );
  }

  @override
  Stream<List<RentalBookingModel>> watchActiveVehicleBookings(
    String vehicleId,
  ) {
    return Stream.multi((controller) {
      controller.add(
        createdBookings
            .where((b) => b.vehicleId == vehicleId && b.blocksAvailability)
            .toList(),
      );
      final sub = _activeVehicleController.stream.listen((items) {
        controller.add(items.where((b) => b.vehicleId == vehicleId).toList());
      });
      controller.onCancel = sub.cancel;
    });
  }

  @override
  Stream<List<RentalBookingModel>> watchOwnerBookingRequests(String ownerId) {
    return Stream.multi((controller) {
      controller.add(
        createdBookings.where((b) => b.ownerId == ownerId).toList(),
      );
      final sub = _ownerStreamController.stream.listen((items) {
        controller.add(items.where((b) => b.ownerId == ownerId).toList());
      });
      controller.onCancel = sub.cancel;
    });
  }

  @override
  Stream<List<RentalBookingModel>> watchRenterBookings(String renterId) {
    return Stream.multi((controller) {
      controller.add(
        createdBookings.where((b) => b.renterId == renterId).toList(),
      );
      final sub = _renterStreamController.stream.listen((items) {
        controller.add(items.where((b) => b.renterId == renterId).toList());
      });
      controller.onCancel = sub.cancel;
    });
  }

  @override
  Future<RentalBookingModel?> getBookingById(String bookingId) async {
    for (final b in createdBookings) {
      if (b.bookingId == bookingId) return b;
    }
    return null;
  }

  void dispose() {
    _ownerStreamController.close();
    _renterStreamController.close();
    _activeVehicleController.close();
  }
}

void main() {
  const sampleVehicle = RentalVehicleModel(
    id: 'veh_01',
    ownerId: 'owner_999',
    name: 'Hyundai Creta SX',
    brand: 'Hyundai',
    model: 'Creta SX',
    year: 2023,
    transmission: 'Automatic',
    fuelType: 'Petrol',
    seats: 5,
    dailyPrice: 2000,
    location: 'Kathmandu, Nepal',
  );

  group('RentalBookingModel & Constants', () {
    test('formats NPR prices cleanly', () {
      expect(RentalBookingConstants.formatPrice(2000), 'NPR 2,000');
      expect(RentalBookingConstants.formatPrice(6000), 'NPR 6,000');
      expect(RentalBookingConstants.formatPrice(12500), 'NPR 12,500');
    });

    test('serializes and deserializes booking with Pending status', () {
      final start = DateTime(2026, 12, 10);
      final end = DateTime(2026, 12, 13);
      final booking = RentalBookingModel(
        bookingId: 'bk_1',
        renterId: 'renter_1',
        renterName: 'Sujan',
        renterEmail: 'sujan@example.com',
        ownerId: 'owner_1',
        vehicleId: 'veh_01',
        vehicleName: 'Hyundai Creta SX',
        startDate: start,
        endDate: end,
        rentalDays: 3,
        dailyPrice: 2000,
        totalPrice: 6000,
        createdAt: DateTime(2026, 12, 4),
      );

      expect(booking.status, BookingStatus.pending);
      final map = booking.toMap();
      expect(map['status'], 'Pending');
      expect(map['totalPrice'], 6000);

      final restored = RentalBookingModel.fromMap(map);
      expect(restored.bookingId, 'bk_1');
      expect(restored.status, BookingStatus.pending);
      expect(restored.rentalDays, 3);
      expect(restored.totalPrice, 6000);
    });
  });

  group('RentalBookingViewModel', () {
    test('calculates rental days and total price dynamically', () {
      final repo = FakeRentalBookingRepository();
      final vm = RentalBookingViewModel(
        vehicle: sampleVehicle,
        repository: repo,
      );

      final today = RentalBookingConstants.normalizeDate(DateTime.now());
      vm.selectStartDate(today.add(const Duration(days: 1)));
      vm.selectEndDate(today.add(const Duration(days: 4)));

      expect(vm.rentalDays, 3);
      expect(vm.totalPrice, 6000);
      expect(vm.isDateSelectionValid, isTrue);
      expect(vm.dateError, isNull);
    });

    test('rejects invalid end date on or before start date', () {
      final repo = FakeRentalBookingRepository();
      final vm = RentalBookingViewModel(
        vehicle: sampleVehicle,
        repository: repo,
      );

      final today = RentalBookingConstants.normalizeDate(DateTime.now());
      final start = today.add(const Duration(days: 3));
      vm.selectStartDate(start);
      vm.selectEndDate(start);

      expect(vm.rentalDays, 0);
      expect(vm.totalPrice, 0);
      expect(vm.isDateSelectionValid, isFalse);
      expect(vm.dateError, 'End date must be later than the start date.');
    });

    test(
      'redirects/blocks submission when driving licence is missing',
      () async {
        final repo = FakeRentalBookingRepository(hasLicence: false);
        final today = RentalBookingConstants.normalizeDate(DateTime.now());
        final vm = RentalBookingViewModel(
          vehicle: sampleVehicle,
          repository: repo,
          initialStartDate: today.add(const Duration(days: 1)),
          initialEndDate: today.add(const Duration(days: 3)),
        );

        final outcome = await vm.submitBooking();

        expect(outcome, BookingSubmissionOutcome.requiresDrivingLicence);
        expect(repo.createdBookings, isEmpty);
        expect(vm.hasDrivingLicence, isFalse);
      },
    );

    test('creates Pending booking when driving licence is present', () async {
      final repo = FakeRentalBookingRepository(hasLicence: true);
      final today = RentalBookingConstants.normalizeDate(DateTime.now());
      final vm = RentalBookingViewModel(
        vehicle: sampleVehicle,
        repository: repo,
        initialStartDate: today.add(const Duration(days: 1)),
        initialEndDate: today.add(const Duration(days: 4)),
      );

      final outcome = await vm.submitBooking();

      expect(outcome, BookingSubmissionOutcome.success);
      expect(repo.createdBookings, hasLength(1));
      final created = repo.createdBookings.first;
      expect(created.status, BookingStatus.pending);
      expect(created.ownerId, 'owner_999');
      expect(created.renterId, 'renter_123');
      expect(created.rentalDays, 3);
      expect(created.totalPrice, 6000);
    });
  });

  group('RentalBookingScreen & OwnerRentalRequestsScreen Widgets', () {
    testWidgets(
      'displays vehicle, price breakdown, and redirects on missing licence',
      (WidgetTester tester) async {
        final repo = FakeRentalBookingRepository(hasLicence: false);
        final today = RentalBookingConstants.normalizeDate(DateTime.now());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            onGenerateRoute: AppRouter.onGenerateRoute,
            home: RentalBookingScreen(
              vehicle: sampleVehicle,
              repository: repo,
              initialStartDate: today.add(const Duration(days: 1)),
              initialEndDate: today.add(const Duration(days: 4)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hyundai Creta SX'), findsOneWidget);
        expect(find.text('3 days'), findsOneWidget);
        expect(find.text('NPR 6,000'), findsOneWidget);
        expect(
          find.text('Driving licence required before submitting a booking.'),
          findsOneWidget,
        );

        await tester.ensureVisible(find.text('Submit Booking Request'));
        await tester.tap(find.text('Submit Booking Request'));
        await tester.pumpAndSettle();

        expect(find.byType(DocumentUploadScreen), findsOneWidget);
      },
    );

    testWidgets(
      'owner requests screen displays Pending booking from repository',
      (WidgetTester tester) async {
        final repo = FakeRentalBookingRepository(hasLicence: true);
        final today = RentalBookingConstants.normalizeDate(DateTime.now());
        await repo.createBooking(
          vehicle: sampleVehicle,
          startDate: today.add(const Duration(days: 2)),
          endDate: today.add(const Duration(days: 5)),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: OwnerRentalRequestsScreen(
              repository: repo,
              ownerIdOverride: 'owner_999',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Rental Requests'), findsOneWidget);
        expect(find.text('Hyundai Creta SX'), findsOneWidget);
        expect(find.text('Pending'), findsOneWidget);
        expect(find.text('Total: NPR 6,000'), findsOneWidget);
        expect(find.textContaining('Sujan Thapa'), findsOneWidget);

        repo.dispose();
      },
    );
  });

  group('Cancel Booking + Restore Availability (US-M2-12)', () {
    test('canCancel is true only for Pending/Approved before start date', () {
      final now = DateTime(2026, 12, 4);
      final futureBooking = RentalBookingModel(
        bookingId: 'b1',
        renterId: 'r1',
        renterName: 'Sujan',
        renterEmail: '',
        ownerId: 'o1',
        vehicleId: 'v1',
        vehicleName: 'Car',
        startDate: DateTime(2026, 12, 6),
        endDate: DateTime(2026, 12, 8),
        rentalDays: 2,
        dailyPrice: 2000,
        totalPrice: 4000,
        status: BookingStatus.pending,
        createdAt: now,
      );

      expect(futureBooking.canCancel(now: now), isTrue);
      expect(
        futureBooking
            .copyWith(status: BookingStatus.approved)
            .canCancel(now: now),
        isTrue,
      );
      expect(
        futureBooking
            .copyWith(status: BookingStatus.cancelled)
            .canCancel(now: now),
        isFalse,
      );
      expect(futureBooking.canCancel(now: DateTime(2026, 12, 6)), isFalse);
    });

    testWidgets(
      'shows confirmation dialog, sets status to Cancelled, reopens dates, and updates owner view',
      (WidgetTester tester) async {
        final repo = FakeRentalBookingRepository(hasLicence: true);
        final today = RentalBookingConstants.normalizeDate(DateTime.now());
        final start = today.add(const Duration(days: 2));
        final end = today.add(const Duration(days: 5));

        final createdBk = await repo.createBooking(
          vehicle: sampleVehicle,
          startDate: start,
          endDate: end,
        );
        await repo.approveBooking(bookingId: createdBk.bookingId);

        // Verify dates are initially blocked for Approved booking in RentalBookingViewModel.
        final bookingVm = RentalBookingViewModel(
          vehicle: sampleVehicle,
          repository: repo,
        );
        bookingVm.startWatchingAvailability();
        await tester.pump();
        expect(bookingVm.isDateAvailable(start), isFalse);

        // Pump RenterBookingsScreen.
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: RenterBookingsScreen(
              repository: repo,
              renterIdOverride: 'renter_123',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cancel Booking'), findsOneWidget);

        // Tap Cancel -> confirmation dialog must show first.
        await tester.tap(find.text('Cancel Booking'));
        await tester.pumpAndSettle();
        expect(find.text('Cancel Booking?'), findsOneWidget);
        expect(find.text('Keep Booking'), findsOneWidget);
        expect(find.text('Yes, Cancel'), findsOneWidget);

        // Confirm cancellation.
        await tester.tap(find.text('Yes, Cancel'));
        await tester.pumpAndSettle();

        expect(find.text('Cancelled'), findsOneWidget);
        expect(find.text('Cancel Booking'), findsNothing);

        // Dates reopen at once.
        expect(bookingVm.isDateAvailable(start), isTrue);

        // Owner sees the cancellation.
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: OwnerRentalRequestsScreen(
              repository: repo,
              ownerIdOverride: 'owner_999',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cancelled'), findsOneWidget);
        expect(find.textContaining('Cancelled by renter'), findsOneWidget);

        bookingVm.dispose();
        repo.dispose();
      },
    );
  });
}
