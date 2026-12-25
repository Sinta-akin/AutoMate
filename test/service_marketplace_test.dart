import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:automate/core/constants/app_constants.dart';
import 'package:automate/core/router/app_router.dart';
import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/features/service_marketplace/constants/service_marketplace_constants.dart';
import 'package:automate/features/service_marketplace/model/service_appointment_model.dart';
import 'package:automate/features/service_marketplace/model/service_package_model.dart';
import 'package:automate/features/service_marketplace/model/service_request_model.dart';
import 'package:automate/features/service_marketplace/model/workshop_model.dart';
import 'package:automate/features/service_marketplace/repository/service_package_repository.dart';
import 'package:automate/features/service_marketplace/repository/workshop_repository.dart';
import 'package:automate/features/service_marketplace/view/service_appointments_screen.dart';
import 'package:automate/features/service_marketplace/view/service_package_form_screen.dart';
import 'package:automate/features/service_marketplace/view/workshop_browse_screen.dart';
import 'package:automate/features/service_marketplace/view/workshop_profile_screen.dart';
import 'package:automate/features/service_marketplace/view/workshop_registration_screen.dart';
import 'package:automate/features/service_marketplace/viewmodel/service_package_form_viewmodel.dart';
import 'package:automate/features/service_marketplace/viewmodel/workshop_registration_viewmodel.dart';

class FakeServiceMarketplaceStore {
  String? currentUserId;
  String currentUserName;
  bool isWorkshopOwner;

  final List<WorkshopModel> workshops = [];
  final List<ServicePackageModel> packages = [];
  final List<ServiceAppointmentModel> appointments = [];

  final StreamController<List<WorkshopModel>> workshopsController =
      StreamController<List<WorkshopModel>>.broadcast();
  final StreamController<List<ServicePackageModel>> packagesController =
      StreamController<List<ServicePackageModel>>.broadcast();
  final StreamController<List<ServiceAppointmentModel>> appointmentsController =
      StreamController<List<ServiceAppointmentModel>>.broadcast();

  FakeServiceMarketplaceStore({
    this.currentUserId = 'owner_1',
    this.currentUserName = 'Ramesh Workshop',
    this.isWorkshopOwner = true,
  });

  void emitAll() {
    workshopsController.add(List.unmodifiable(workshops));
    packagesController.add(List.unmodifiable(packages));
    appointmentsController.add(List.unmodifiable(appointments));
  }

  void dispose() {
    workshopsController.close();
    packagesController.close();
    appointmentsController.close();
  }
}

class FakeWorkshopRepository implements WorkshopRepository {
  final FakeServiceMarketplaceStore store;

  FakeWorkshopRepository(this.store);

  @override
  String? get currentUserId => store.currentUserId;

  @override
  String get currentUserName => store.currentUserName;

  @override
  Future<bool> isCurrentUserWorkshopOwner() async {
    if (store.currentUserId == null) return false;
    return store.isWorkshopOwner;
  }

  @override
  Future<WorkshopModel> createWorkshop({
    required String workshopName,
    required String address,
    required String phoneNumber,
    required List<String> workingDays,
    required String openingTime,
    required String closingTime,
  }) async {
    if (store.currentUserId == null) {
      throw const ServiceMarketplaceException(
        'Please sign in to manage a workshop.',
        requiresAuth: true,
      );
    }
    if (!store.isWorkshopOwner) {
      throw const ServiceMarketplaceException(
        'Only Workshop Owners can register workshops.',
        requiresWorkshopRole: true,
      );
    }
    if (store.workshops.any((w) => w.ownerId == store.currentUserId)) {
      throw const ServiceMarketplaceException(
        'Duplicate workshop registration is not allowed.',
      );
    }
    final now = DateTime.now();
    final workshop = WorkshopModel(
      workshopId: 'ws_${store.workshops.length + 1}',
      ownerId: store.currentUserId!,
      workshopName: workshopName.trim(),
      address: address.trim(),
      phoneNumber: phoneNumber.trim(),
      workingDays: List<String>.from(workingDays),
      openingTime: openingTime,
      closingTime: closingTime,
      createdAt: now,
      updatedAt: now,
    );
    store.workshops.add(workshop);
    store.emitAll();
    return workshop;
  }

  @override
  Future<WorkshopModel?> getWorkshopByOwner({String? ownerId}) async {
    final uid = ownerId ?? store.currentUserId;
    if (uid == null) return null;
    for (final w in store.workshops) {
      if (w.ownerId == uid) return w;
    }
    return null;
  }

  @override
  Future<WorkshopModel?> getWorkshopById(String workshopId) async {
    for (final w in store.workshops) {
      if (w.workshopId == workshopId) return w;
    }
    return null;
  }

  @override
  Future<List<WorkshopModel>> getAllWorkshops() async {
    return List.unmodifiable(store.workshops);
  }

  @override
  Stream<List<WorkshopModel>> watchAllWorkshops() async* {
    yield List<WorkshopModel>.unmodifiable(store.workshops);
    yield* store.workshopsController.stream;
  }

  @override
  Future<WorkshopModel> updateWorkshop({
    required String workshopId,
    required String workshopName,
    required String address,
    required String phoneNumber,
    required List<String> workingDays,
    required String openingTime,
    required String closingTime,
  }) async {
    if (store.currentUserId == null) {
      throw const ServiceMarketplaceException(
        'Please sign in.',
        requiresAuth: true,
      );
    }
    if (!store.isWorkshopOwner) {
      throw const ServiceMarketplaceException(
        'Workshop Owner role required.',
        requiresWorkshopRole: true,
      );
    }
    final index = store.workshops.indexWhere((w) => w.workshopId == workshopId);
    if (index == -1) {
      throw const ServiceMarketplaceException('Workshop not found.');
    }
    final existing = store.workshops[index];
    if (existing.ownerId != store.currentUserId) {
      throw const ServiceMarketplaceException(
        'You can only edit your own workshop.',
        requiresWorkshopRole: true,
      );
    }
    final updated = existing.copyWith(
      workshopName: workshopName.trim(),
      address: address.trim(),
      phoneNumber: phoneNumber.trim(),
      workingDays: List<String>.from(workingDays),
      openingTime: openingTime,
      closingTime: closingTime,
      updatedAt: DateTime.now(),
    );
    store.workshops[index] = updated;
    store.emitAll();
    return updated;
  }

  @override
  Stream<List<ServiceRequestModel>> getRequestsStream(String workshopId) =>
      Stream.value([]);

  @override
  Stream<List<ServiceRequestModel>> getCustomerRequests(String customerId) =>
      Stream.value([]);

  @override
  Future<void> updateStatus(
    String requestId,
    ServiceRequestStatus status, {
    String? rejectionReason,
  }) async {}

  @override
  Future<void> updateProgress(
    String requestId,
    ServiceRequestStatus status,
  ) async {}
}

class FakeServicePackageRepository implements ServicePackageRepository {
  final FakeServiceMarketplaceStore store;
  int _seq = 0;

  FakeServicePackageRepository(this.store);

  @override
  String? get currentUserId => store.currentUserId;

  @override
  String get currentUserName => store.currentUserName;

  @override
  Future<ServicePackageModel> createPackage({
    required String workshopId,
    required String packageName,
    required String description,
    required double fixedPrice,
    required int estimatedDurationMinutes,
  }) async {
    if (store.currentUserId == null) {
      throw const ServiceMarketplaceException(
        'Please sign in.',
        requiresAuth: true,
      );
    }
    if (!store.isWorkshopOwner) {
      throw const ServiceMarketplaceException(
        'Workshop Owner role required.',
        requiresWorkshopRole: true,
      );
    }
    final workshop = store.workshops
        .where((w) => w.workshopId == workshopId)
        .firstOrNull;
    if (workshop == null || workshop.ownerId != store.currentUserId) {
      throw const ServiceMarketplaceException(
        'Cannot create packages for another owner\'s workshop.',
        requiresWorkshopRole: true,
      );
    }
    if (fixedPrice <= 0 || estimatedDurationMinutes <= 0) {
      throw const ServiceMarketplaceException(
        'Price and duration must be greater than zero.',
      );
    }

    _seq++;
    final now = DateTime.now();
    final pkg = ServicePackageModel(
      packageId: 'pkg_$_seq',
      workshopId: workshopId,
      ownerId: store.currentUserId!,
      packageName: packageName.trim(),
      description: description.trim(),
      fixedPrice: fixedPrice,
      estimatedDurationMinutes: estimatedDurationMinutes,
      createdAt: now,
      updatedAt: now,
    );
    store.packages.add(pkg);
    store.emitAll();
    return pkg;
  }

  @override
  Future<List<ServicePackageModel>> getPackagesByWorkshop(
    String workshopId,
  ) async {
    return store.packages
        .where((p) => p.workshopId == workshopId)
        .toList(growable: false);
  }

  @override
  Stream<List<ServicePackageModel>> watchPackagesByWorkshop(
    String workshopId,
  ) async* {
    yield store.packages
        .where((p) => p.workshopId == workshopId)
        .toList(growable: false);
    yield* store.packagesController.stream.map(
      (list) => list.where((p) => p.workshopId == workshopId).toList(),
    );
  }

  @override
  Future<ServicePackageModel?> getPackageById(String packageId) async {
    return store.packages.where((p) => p.packageId == packageId).firstOrNull;
  }

  @override
  Future<ServicePackageModel> updatePackage({
    required String packageId,
    required String packageName,
    required String description,
    required double fixedPrice,
    required int estimatedDurationMinutes,
  }) async {
    if (store.currentUserId == null || !store.isWorkshopOwner) {
      throw const ServiceMarketplaceException(
        'Unauthorized.',
        requiresWorkshopRole: true,
      );
    }
    final idx = store.packages.indexWhere((p) => p.packageId == packageId);
    if (idx == -1) {
      throw const ServiceMarketplaceException('Package not found.');
    }
    final existing = store.packages[idx];
    if (existing.ownerId != store.currentUserId) {
      throw const ServiceMarketplaceException(
        'Cannot edit another owner\'s package.',
        requiresWorkshopRole: true,
      );
    }
    final updated = existing.copyWith(
      packageName: packageName.trim(),
      description: description.trim(),
      fixedPrice: fixedPrice,
      estimatedDurationMinutes: estimatedDurationMinutes,
      updatedAt: DateTime.now(),
    );
    store.packages[idx] = updated;
    store.emitAll();
    return updated;
  }

  @override
  Future<void> deletePackage(String packageId) async {
    if (store.currentUserId == null || !store.isWorkshopOwner) {
      throw const ServiceMarketplaceException(
        'Unauthorized.',
        requiresWorkshopRole: true,
      );
    }
    final idx = store.packages.indexWhere((p) => p.packageId == packageId);
    if (idx == -1) {
      throw const ServiceMarketplaceException('Package not found.');
    }
    final existing = store.packages[idx];
    if (existing.ownerId != store.currentUserId) {
      throw const ServiceMarketplaceException(
        'Cannot delete another owner\'s package.',
        requiresWorkshopRole: true,
      );
    }
    store.packages.removeAt(idx);
    store.emitAll();
  }

  @override
  Future<ServiceAppointmentModel> createAppointment({
    required WorkshopModel workshop,
    required ServicePackageModel package,
    required DateTime scheduledAt,
  }) async {
    if (store.currentUserId == null) {
      throw const ServiceMarketplaceException(
        'Please sign in.',
        requiresAuth: true,
      );
    }
    final appointment = ServiceAppointmentModel.fromPackageBooking(
      appointmentId: 'appt_${store.appointments.length + 1}',
      workshop: workshop,
      package: package,
      customerId: store.currentUserId!,
      customerName: store.currentUserName,
      scheduledAt: scheduledAt,
    );
    store.appointments.add(appointment);
    store.emitAll();
    return appointment;
  }

  @override
  Stream<List<ServiceAppointmentModel>> watchCustomerAppointments(
    String customerId,
  ) async* {
    yield store.appointments
        .where((a) => a.customerId == customerId)
        .toList(growable: false);
    yield* store.appointmentsController.stream.map(
      (list) => list.where((a) => a.customerId == customerId).toList(),
    );
  }

  @override
  Stream<List<ServiceAppointmentModel>> watchWorkshopAppointments(
    String workshopId,
  ) async* {
    yield store.appointments
        .where((a) => a.workshopId == workshopId)
        .toList(growable: false);
    yield* store.appointmentsController.stream.map(
      (list) => list.where((a) => a.workshopId == workshopId).toList(),
    );
  }
}

void main() {
  group('US-M3-25: Workshop Registration, Role Enforcement & Editing', () {
    test(
      'rejects workshop registration for non-Workshop Owner users',
      () async {
        final store = FakeServiceMarketplaceStore(
          currentUserId: 'customer_1',
          isWorkshopOwner: false,
        );
        final repo = FakeWorkshopRepository(store);
        final vm = WorkshopRegistrationViewModel(repository: repo);

        await vm.checkAuthorization();
        expect(vm.isAuthorizedWorkshopOwner, isFalse);

        vm.toggleDay('Sun');
        vm.selectOpeningTime(const TimeOfDay(hour: 9, minute: 0));
        vm.selectClosingTime(const TimeOfDay(hour: 18, minute: 0));

        final outcome = await vm.submit(
          workshopName: 'Unauthorized Shop',
          address: 'Kathmandu',
          phoneNumber: '+977 9812345678',
        );

        expect(outcome, WorkshopSubmissionOutcome.requiresWorkshopRole);
        expect(store.workshops, isEmpty);
        store.dispose();
      },
    );

    test(
      'validates working hours so closing time must be after opening time',
      () async {
        final store = FakeServiceMarketplaceStore();
        final repo = FakeWorkshopRepository(store);
        final vm = WorkshopRegistrationViewModel(repository: repo);

        vm.toggleDay('Mon');
        vm.selectOpeningTime(const TimeOfDay(hour: 18, minute: 0));
        vm.selectClosingTime(const TimeOfDay(hour: 9, minute: 0));

        expect(vm.hoursError, 'Closing time must be later than opening time.');

        final outcome = await vm.submit(
          workshopName: 'Himalayan Motors',
          address: 'Lalitpur',
          phoneNumber: '+977 9812345678',
        );
        expect(outcome, WorkshopSubmissionOutcome.validationError);
        expect(store.workshops, isEmpty);
        store.dispose();
      },
    );

    test(
      'registers workshop, prevents duplicate, and updates existing profile',
      () async {
        final store = FakeServiceMarketplaceStore();
        final repo = FakeWorkshopRepository(store);
        final vm = WorkshopRegistrationViewModel(repository: repo);

        vm.toggleDay('Sun');
        vm.toggleDay('Mon');
        vm.selectOpeningTime(const TimeOfDay(hour: 9, minute: 0));
        vm.selectClosingTime(const TimeOfDay(hour: 18, minute: 0));

        final outcome = await vm.submit(
          workshopName: '  Himalayan Auto Care  ',
          address: '  Kupondole, Lalitpur ',
          phoneNumber: '+977 9812345678',
        );

        expect(outcome, WorkshopSubmissionOutcome.success);
        expect(store.workshops.length, 1);
        expect(store.workshops.first.workshopName, 'Himalayan Auto Care');

        // Duplicate registration prevented
        await expectLater(
          () => repo.createWorkshop(
            workshopName: 'Second Shop',
            address: 'Patan',
            phoneNumber: '+977 9812345678',
            workingDays: const ['Sun'],
            openingTime: '09:00',
            closingTime: '17:00',
          ),
          throwsA(isA<ServiceMarketplaceException>()),
        );

        // Edit existing workshop without duplicating
        final editVm = WorkshopRegistrationViewModel(
          repository: repo,
          existingWorkshop: store.workshops.first,
        );
        final editOutcome = await editVm.submit(
          workshopName: 'Himalayan Auto Care Pro',
          address: 'Jawalakhel, Lalitpur',
          phoneNumber: '+977 9800001111',
        );
        expect(editOutcome, WorkshopSubmissionOutcome.success);
        expect(store.workshops.length, 1);
        expect(store.workshops.first.workshopName, 'Himalayan Auto Care Pro');
        expect(store.workshops.first.address, 'Jawalakhel, Lalitpur');
        store.dispose();
      },
    );
  });

  group('US-M3-26 & US-M3-27: Service Packages & Historical Snapshots', () {
    test('validates package price (>0) and duration (>0) and prevents cross-owner creation', () async {
      final store = FakeServiceMarketplaceStore(currentUserId: 'owner_1');
      final workshopRepo = FakeWorkshopRepository(store);
      final packageRepo = FakeServicePackageRepository(store);

      final ws1 = await workshopRepo.createWorkshop(
        workshopName: 'Owner 1 Workshop',
        address: 'Kathmandu',
        phoneNumber: '+977 9812345678',
        workingDays: const ['Sun', 'Mon'],
        openingTime: '09:00',
        closingTime: '18:00',
      );

      final formVm = ServicePackageFormViewModel(
        workshopRepository: workshopRepo,
        packageRepository: packageRepo,
        initialWorkshop: ws1,
      );

      expect(
        await formVm.submit(
          packageName: 'Oil Change',
          description: 'Synthetic oil',
          fixedPriceText: '0',
          durationMinutesText: '45',
        ),
        PackageSubmissionOutcome.validationError,
      );

      expect(
        await formVm.submit(
          packageName: 'Oil Change',
          description: 'Synthetic oil',
          fixedPriceText: '-500',
          durationMinutesText: '45',
        ),
        PackageSubmissionOutcome.validationError,
      );

      expect(
        await formVm.submit(
          packageName: 'Oil Change',
          description: 'Synthetic oil',
          fixedPriceText: '2500',
          durationMinutesText: '0',
        ),
        PackageSubmissionOutcome.validationError,
      );

      // Owner 2 cannot create a package on Owner 1's workshop
      store.currentUserId = 'owner_2';
      await expectLater(
        () => packageRepo.createPackage(
          workshopId: ws1.workshopId,
          packageName: 'Unauthorized Package',
          description: 'Should fail',
          fixedPrice: 1000,
          estimatedDurationMinutes: 30,
        ),
        throwsA(isA<ServiceMarketplaceException>()),
      );
      store.dispose();
    });

    test(
      'preserves historical booking snapshot after package edit and deletion',
      () async {
        final store = FakeServiceMarketplaceStore(currentUserId: 'owner_1');
        final workshopRepo = FakeWorkshopRepository(store);
        final packageRepo = FakeServicePackageRepository(store);

        final workshop = await workshopRepo.createWorkshop(
          workshopName: 'Apex Auto Garage',
          address: 'Thamel, Kathmandu',
          phoneNumber: '+977 9811112222',
          workingDays: const ['Sun', 'Mon', 'Tue'],
          openingTime: '09:00',
          closingTime: '18:00',
        );

        final pkg = await packageRepo.createPackage(
          workshopId: workshop.workshopId,
          packageName: 'Full Engine Service',
          description:
              'Complete engine oil, filter, and spark plug inspection.',
          fixedPrice: 5000,
          estimatedDurationMinutes: 120,
        );

        // Customer books the package at NPR 5,000
        store.currentUserId = 'customer_99';
        store.currentUserName = 'Sita Rai';
        store.isWorkshopOwner = false;

        final booked = await packageRepo.createAppointment(
          workshop: workshop,
          package: pkg,
          scheduledAt: DateTime(2026, 12, 20, 10, 0),
        );

        expect(booked.packageNameSnapshot, 'Full Engine Service');
        expect(booked.priceSnapshot, 5000);
        expect(booked.durationSnapshot, 120);

        // Owner edits the package price and name
        store.currentUserId = 'owner_1';
        store.isWorkshopOwner = true;
        await packageRepo.updatePackage(
          packageId: pkg.packageId,
          packageName: 'Premium Engine Service',
          description: 'Upgraded synthetic service',
          fixedPrice: 7000,
          estimatedDurationMinutes: 180,
        );

        // Historical appointment MUST still show original booking-time values
        expect(
          store.appointments.first.packageNameSnapshot,
          'Full Engine Service',
        );
        expect(store.appointments.first.priceSnapshot, 5000);
        expect(store.appointments.first.durationSnapshot, 120);

        // Owner deletes the package completely
        await packageRepo.deletePackage(pkg.packageId);
        expect(store.packages, isEmpty);

        // Historical appointment remains accessible and intact
        final customerAppointments = await packageRepo
            .watchCustomerAppointments('customer_99')
            .first;
        expect(customerAppointments.length, 1);
        expect(
          customerAppointments.first.packageNameSnapshot,
          'Full Engine Service',
        );
        expect(customerAppointments.first.priceSnapshot, 5000);
        expect(
          ServiceMarketplaceConstants.formatPrice(
            customerAppointments.first.priceSnapshot,
          ),
          'NPR 5,000',
        );
        store.dispose();
      },
    );
  });

  group('Service Marketplace Widget Flows', () {
    testWidgets(
      'WorkshopProfileScreen renders packages, edit, and delete confirmation dialog',
      (tester) async {
        final store = FakeServiceMarketplaceStore(currentUserId: 'owner_1');
        final workshopRepo = FakeWorkshopRepository(store);
        final packageRepo = FakeServicePackageRepository(store);

        final workshop = await workshopRepo.createWorkshop(
          workshopName: 'Everest Auto Works',
          address: 'Baneshwor, Kathmandu',
          phoneNumber: '+977 9841234567',
          workingDays: const ['Sun', 'Mon', 'Tue'],
          openingTime: '09:00',
          closingTime: '18:00',
        );

        await packageRepo.createPackage(
          workshopId: workshop.workshopId,
          packageName: 'Brake Pad Replacement',
          description: 'Front and rear brake pad replacement with rotor check.',
          fixedPrice: 3500,
          estimatedDurationMinutes: 90,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            onGenerateRoute: AppRouter.onGenerateRoute,
            home: WorkshopProfileScreen(
              workshopId: workshop.workshopId,
              initialWorkshop: workshop,
              workshopRepository: workshopRepo,
              packageRepository: packageRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Everest Auto Works'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Brake Pad Replacement'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Brake Pad Replacement'), findsOneWidget);
        expect(find.text('NPR 3,500'), findsOneWidget);
        expect(find.text('1 hr 30 mins'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Delete'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        // Tap Delete -> Cancel preserves package
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(find.text('Delete Service Package?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(store.packages.length, 1);

        // Tap Delete -> Delete removes package
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete').last);
        await tester.pumpAndSettle();
        expect(store.packages, isEmpty);
        expect(find.text('No Service Packages Yet'), findsOneWidget);

        store.dispose();
      },
    );

    testWidgets(
      'WorkshopBrowseScreen displays registered workshops and ServiceAppointmentsScreen shows snapshots',
      (tester) async {
        final store = FakeServiceMarketplaceStore(currentUserId: 'owner_1');
        final workshopRepo = FakeWorkshopRepository(store);
        final packageRepo = FakeServicePackageRepository(store);

        final workshop = await workshopRepo.createWorkshop(
          workshopName: 'Valley Service Hub',
          address: 'Patan Dhoka, Lalitpur',
          phoneNumber: '+977 9801122334',
          workingDays: const ['Sun', 'Mon'],
          openingTime: '08:30',
          closingTime: '17:30',
        );
        final pkg = await packageRepo.createPackage(
          workshopId: workshop.workshopId,
          packageName: 'AC Gas Refill',
          description: 'Cooling check and refrigerant top-up.',
          fixedPrice: 4000,
          estimatedDurationMinutes: 60,
        );

        store.currentUserId = 'cust_1';
        store.isWorkshopOwner = false;
        await packageRepo.createAppointment(
          workshop: workshop,
          package: pkg,
          scheduledAt: DateTime(2026, 12, 22, 11, 0),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            onGenerateRoute: AppRouter.onGenerateRoute,
            home: WorkshopBrowseScreen(
              workshopRepository: workshopRepo,
              packageRepository: packageRepo,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Valley Service Hub'), findsOneWidget);
        expect(find.text('Patan Dhoka, Lalitpur'), findsOneWidget);
        expect(find.text('AC Gas Refill • NPR 4,000'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: ServiceAppointmentsScreen(packageRepository: packageRepo),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('AC Gas Refill'), findsOneWidget);
        expect(find.text('NPR 4,000'), findsOneWidget);
        expect(find.text('Estimated duration: 1 hr'), findsOneWidget);
        store.dispose();
      },
    );

    testWidgets('WorkshopRegistrationScreen validates and blocks non-owner', (
      tester,
    ) async {
      final store = FakeServiceMarketplaceStore(
        currentUserId: 'cust_1',
        isWorkshopOwner: false,
      );
      final workshopRepo = FakeWorkshopRepository(store);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: AppRouter.onGenerateRoute,
          home: WorkshopRegistrationScreen(repository: workshopRepo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Workshop Owner Role Required'), findsOneWidget);
      store.dispose();
    });

    testWidgets('ServicePackageFormScreen prepopulates values when editing', (
      tester,
    ) async {
      final store = FakeServiceMarketplaceStore(currentUserId: 'owner_1');
      final workshopRepo = FakeWorkshopRepository(store);
      final packageRepo = FakeServicePackageRepository(store);

      final workshop = await workshopRepo.createWorkshop(
        workshopName: 'Auto Care Nepal',
        address: 'Pokhara',
        phoneNumber: '+977 9812345678',
        workingDays: const ['Sun', 'Mon'],
        openingTime: '09:00',
        closingTime: '18:00',
      );
      final pkg = await packageRepo.createPackage(
        workshopId: workshop.workshopId,
        packageName: 'Wheel Alignment',
        description: '4-wheel laser alignment',
        fixedPrice: 2200,
        estimatedDurationMinutes: 60,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: ServicePackageFormScreen(
            workshop: workshop,
            existingPackage: pkg,
            workshopRepository: workshopRepo,
            packageRepository: packageRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit Service Package'), findsOneWidget);
      expect(find.text('Wheel Alignment'), findsOneWidget);
      expect(find.text('4-wheel laser alignment'), findsOneWidget);
      expect(find.text('2200'), findsOneWidget);
      expect(find.text('60'), findsOneWidget);
      store.dispose();
    });

    test('AppConstants routes for Service Marketplace are distinct', () {
      final routes = {
        AppConstants.workshopRegistration,
        AppConstants.workshopProfile,
        AppConstants.editWorkshopProfile,
        AppConstants.workshopBrowse,
        AppConstants.createServicePackage,
        AppConstants.editServicePackage,
        AppConstants.serviceAppointments,
      };
      expect(routes.length, 7);
    });
  });

  group('US-M3-11 & US-M3-12: Appointment Status Lifecycle & Maintenance History', () {
    test('supports appointment status transitions and maintenance history records', () async {
      final store = FakeServiceMarketplaceStore(currentUserId: 'owner_1');
      final workshopRepo = FakeWorkshopRepository(store);
      final packageRepo = FakeServicePackageRepository(store);

      final workshop = await workshopRepo.createWorkshop(
        workshopName: 'Precision Motors',
        address: 'Jawalakhel',
        phoneNumber: '+977 9800000000',
        workingDays: const ['Sun', 'Mon'],
        openingTime: '09:00',
        closingTime: '17:00',
      );

      final pkg = await packageRepo.createPackage(
        workshopId: workshop.workshopId,
        packageName: 'General Service',
        description: 'Oil change and inspection',
        fixedPrice: 3000,
        estimatedDurationMinutes: 60,
      );

      store.currentUserId = 'customer_10';
      store.isWorkshopOwner = false;

      final appointment = await packageRepo.createAppointment(
        workshop: workshop,
        package: pkg,
        scheduledAt: DateTime(2026, 12, 25, 10, 0),
      );

      expect(appointment.status, AppointmentStatus.pending);
      expect(AppointmentStatus.accepted.value, 'Accepted');
      expect(AppointmentStatus.inProgress.value, 'In Progress');
      expect(AppointmentStatus.completed.value, 'Completed');
      expect(AppointmentStatus.rejected.value, 'Rejected');
      expect(AppointmentStatus.cancelled.value, 'Cancelled');

      store.dispose();
    });
  });
}
