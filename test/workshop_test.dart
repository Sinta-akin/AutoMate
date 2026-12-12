import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:automate/models/workshop_model.dart';
import 'package:automate/repositories/workshop_repository.dart';
import 'package:automate/view_models/workshop_view_model.dart';
import 'package:automate/views/workshop/workshop_browse_screen.dart';

/// Fake WorkshopRepository for testing.
class FakeWorkshopRepository implements WorkshopRepository {
  List<Workshop> _workshops = [];
  List<ServicePackage> _servicePackages = [];
  String? currentUserIdOverride;

  FakeWorkshopRepository({
    List<Workshop>? workshops,
    List<ServicePackage>? servicePackages,
  }) {
    _workshops = workshops ?? [];
    _servicePackages = servicePackages ?? [];
  }

  @override
  String? get currentUserId => currentUserIdOverride;

  @override
  Stream<List<Workshop>> watchWorkshops() {
    return Stream.value(_workshops);
  }

  @override
  Future<List<Workshop>> searchWorkshops({
    String? query,
    String? location,
    String? serviceKeyword,
  }) async {
    return _workshops;
  }

  @override
  Future<Workshop?> getWorkshopById(String workshopId) async {
    try {
      return _workshops.firstWhere((w) => w.id == workshopId);
    } catch (e) {
      return null;
    }
  }

  @override
  Stream<List<ServicePackage>> watchServicePackages(String workshopId) {
    final packages = _servicePackages.where((p) => p.workshopId == workshopId).toList();
    return Stream.value(packages);
  }

  @override
  Future<List<ServicePackage>> getServicePackagesByWorkshop(String workshopId) async {
    return _servicePackages.where((p) => p.workshopId == workshopId).toList();
  }
}

void main() {
  group('WorkshopModel & ServicePackageModel', () {
    test('Workshop serializes correctly', () {
      final workshop = Workshop(
        id: 'w1',
        ownerId: 'owner1',
        name: 'Test Workshop',
        description: 'Test Description',
        address: 'Kathmandu, Nepal',
        phone: '+977 9812345678',
        services: ['Oil Change', 'Tire Rotation'],
        operatingHours: {'monday': {'open': '09:00', 'close': '18:00'}},
        rating: 4.5,
        reviewCount: 10,
        isActive: true,
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
      );

      final map = workshop.toFirestore();
      expect(map['name'], 'Test Workshop');
      expect(map['services'], ['Oil Change', 'Tire Rotation']);
    });

    test('ServicePackage serializes correctly', () {
      final package = ServicePackage(
        id: 'p1',
        workshopId: 'w1',
        title: 'Basic Oil Change',
        description: 'Complete oil change service',
        price: 1500,
        includedItems: ['Engine oil', 'Oil filter', 'Basic inspection'],
      );

      final map = package.toFirestore();
      expect(map['title'], 'Basic Oil Change');
      expect(map['price'], 1500);
    });
  });

  group('WorkshopBrowseViewModel', () {
    test('loads workshops from repository', () async {
      final workshops = [
        Workshop(
          id: 'w1',
          ownerId: 'owner1',
          name: 'Test Workshop',
          description: 'Test Description',
          address: 'Kathmandu, Nepal',
          phone: '+977 9812345678',
          services: ['Oil Change'],
          operatingHours: {},
          createdAt: Timestamp.now(),
          updatedAt: Timestamp.now(),
        ),
      ];
      final repo = FakeWorkshopRepository(workshops: workshops);
      final vm = WorkshopBrowseViewModel(repository: repo);

      // Wait for initial load
      await Future.delayed(const Duration(milliseconds: 100));

      expect(vm.workshops, hasLength(1));
      expect(vm.workshops.first.name, 'Test Workshop');
    });

    test('filters workshops by search query', () async {
      final workshops = [
        Workshop(
          id: 'w1',
          ownerId: 'owner1',
          name: 'AutoCare Workshop',
          description: 'Car repair services',
          address: 'Kathmandu',
          phone: '+977 9812345678',
          services: ['Oil Change'],
          operatingHours: {},
          createdAt: Timestamp.now(),
          updatedAt: Timestamp.now(),
        ),
        Workshop(
          id: 'w2',
          ownerId: 'owner2',
          name: 'Speedy Service',
          description: 'Fast oil changes',
          address: 'Pokhara',
          phone: '+977 9812345679',
          services: ['Tire Rotation'],
          operatingHours: {},
          createdAt: Timestamp.now(),
          updatedAt: Timestamp.now(),
        ),
      ];
      final repo = FakeWorkshopRepository(workshops: workshops);
      final vm = WorkshopBrowseViewModel(repository: repo);

      // Wait for initial load
      await Future.delayed(const Duration(milliseconds: 100));

      // Now filter
      vm.updateSearchQuery('AutoCare');

      // Check that filtering worked
      expect(vm.workshops, hasLength(1));
      expect(vm.workshops.first.name, 'AutoCare Workshop');

      vm.updateSearchQuery('oil');
      expect(vm.workshops, hasLength(2));

      vm.updateSearchQuery('');
      expect(vm.workshops, hasLength(2));
    });

    test('filters workshops by service', () async {
      final workshops = [
        Workshop(
          id: 'w1',
          ownerId: 'owner1',
          name: 'AutoCare Workshop',
          description: 'Car repair services',
          address: 'Kathmandu',
          phone: '+977 9812345678',
          services: ['Oil Change'],
          operatingHours: {},
          createdAt: Timestamp.now(),
          updatedAt: Timestamp.now(),
        ),
        Workshop(
          id: 'w2',
          ownerId: 'owner2',
          name: 'Speedy Service',
          description: 'Fast oil changes',
          address: 'Pokhara',
          phone: '+977 9812345679',
          services: ['Tire Rotation'],
          operatingHours: {},
          createdAt: Timestamp.now(),
          updatedAt: Timestamp.now(),
        ),
      ];
      final repo = FakeWorkshopRepository(workshops: workshops);
      final vm = WorkshopBrowseViewModel(repository: repo);

      // Wait for initial load
      await Future.delayed(const Duration(milliseconds: 100));

      vm.updateSelectedService('Oil Change');
      expect(vm.workshops, hasLength(1));
      expect(vm.workshops.first.name, 'AutoCare Workshop');
    });

    test('gets unique services from workshops', () async {
      final workshops = [
        Workshop(
          id: 'w1',
          ownerId: 'owner1',
          name: 'AutoCare Workshop',
          description: 'Car repair',
          address: 'Kathmandu',
          phone: '+977 9812345678',
          services: ['Oil Change', 'Tire Rotation'],
          operatingHours: {},
          createdAt: Timestamp.now(),
          updatedAt: Timestamp.now(),
        ),
        Workshop(
          id: 'w2',
          ownerId: 'owner2',
          name: 'Speedy Service',
          description: 'Fast service',
          address: 'Pokhara',
          phone: '+977 9812345679',
          services: ['Oil Change', 'Brake Service'],
          operatingHours: {},
          createdAt: Timestamp.now(),
          updatedAt: Timestamp.now(),
        ),
      ];
      final repo = FakeWorkshopRepository(workshops: workshops);
      final vm = WorkshopBrowseViewModel(repository: repo);

      // Wait for initial load
      await Future.delayed(const Duration(milliseconds: 100));

      final services = vm.uniqueServices;
      expect(services, hasLength(3));
      expect(services, contains('Oil Change'));
      expect(services, contains('Tire Rotation'));
      expect(services, contains('Brake Service'));
    });
  });

  group('WorkshopBrowseScreen Widget', () {
    testWidgets('renders title and empty state when no workshops', (WidgetTester tester) async {
      final workshops = <Workshop>[];
      final repo = FakeWorkshopRepository(workshops: workshops);
      WorkshopBrowseViewModel(repository: repo);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WorkshopBrowseScreen(),
          ),
        ),
      );

      // Wait for initial load
      await tester.pumpAndSettle();

      expect(find.text('Find Workshops'), findsOneWidget);
    });
  });
}
