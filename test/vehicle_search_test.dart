import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/features/rental_booking/model/rental_vehicle_model.dart';
import 'package:automate/features/vehicle_rental/repository/vehicle_rental_repository.dart';
import 'package:automate/features/vehicle_rental/view/search_vehicles_screen.dart';
import 'package:automate/features/vehicle_rental/viewmodel/vehicle_search_viewmodel.dart';

class FakeVehicleRentalRepository extends VehicleRentalRepository {
  final List<RentalVehicleModel> mockListings;

  FakeVehicleRentalRepository(this.mockListings);

  @override
  Future<List<RentalVehicleModel>> getAllListings() async {
    return mockListings;
  }
}

void main() {
  late VehicleRentalRepository repository;

  final sampleVehicles = [
    const RentalVehicleModel(
      id: 'v1',
      ownerId: 'o1',
      name: 'Toyota Fortuner 4x4',
      brand: 'Toyota',
      model: 'Fortuner',
      year: 2022,
      transmission: 'Automatic',
      fuelType: 'Diesel',
      seats: 7,
      dailyPrice: 9500,
      location: 'Kathmandu, Lazimpat',
      category: 'SUV',
    ),
    const RentalVehicleModel(
      id: 'v2',
      ownerId: 'o1',
      name: 'Suzuki Swift VXi',
      brand: 'Suzuki',
      model: 'Swift',
      year: 2021,
      transmission: 'Manual',
      fuelType: 'Petrol',
      seats: 5,
      dailyPrice: 3800,
      location: 'Lalitpur, Jawalakhel',
      category: 'Hatchback',
    ),
    const RentalVehicleModel(
      id: 'v3',
      ownerId: 'o2',
      name: 'Tesla Model 3',
      brand: 'Tesla',
      model: 'Model 3',
      year: 2024,
      transmission: 'Automatic',
      fuelType: 'Electric',
      seats: 5,
      dailyPrice: 6000,
      location: 'Kathmandu, Durbar Marg',
      category: 'Electric',
    ),
    const RentalVehicleModel(
      id: 'v4',
      ownerId: 'o2',
      name: 'Royal Enfield Classic 350',
      brand: 'Royal Enfield',
      model: 'Classic 350',
      year: 2022,
      transmission: 'Manual',
      fuelType: 'Petrol',
      seats: 2,
      dailyPrice: 1500,
      location: 'Bhaktapur, Durbar Square',
      category: 'Bike',
    ),
  ];

  setUp(() {
    repository = VehicleRentalRepository();
  });

  group('US-M2-05: Vehicle Search Requirements', () {
    test('Demo dataset contains 30+ listings and loads within 2s', () async {
      final stopwatch = Stopwatch()..start();
      final listings = await repository.getAllListings();
      stopwatch.stop();

      expect(listings.length, greaterThanOrEqualTo(30));
      expect(stopwatch.elapsedMilliseconds, lessThan(2000));
    });

    test('Searches by title, category, and location text case-insensitively', () async {
      final fakeRepo = FakeVehicleRentalRepository(sampleVehicles);
      final vm = VehicleSearchViewModel(repository: fakeRepo);
      await Future.delayed(Duration.zero);

      // 1. Search by title "fortuner" (case-insensitive)
      vm.updateKeyword('fortuner');
      expect(vm.resultCount, 1);
      expect(vm.results.first.name, 'Toyota Fortuner 4x4');

      // 2. Search by category "hatchback"
      vm.updateKeyword('HATCHBACK');
      expect(vm.resultCount, 1);
      expect(vm.results.first.name, 'Suzuki Swift VXi');

      // 3. Search by location "bhaktapur"
      vm.updateKeyword('bhaktapur');
      expect(vm.resultCount, 1);
      expect(vm.results.first.name, 'Royal Enfield Classic 350');
    });

    test('Returns empty results when no keyword matches', () async {
      final fakeRepo = FakeVehicleRentalRepository(sampleVehicles);
      final vm = VehicleSearchViewModel(repository: fakeRepo);
      await Future.delayed(Duration.zero);

      vm.updateKeyword('NonExistentVehicle123');
      expect(vm.results, isEmpty);
      expect(vm.resultCount, 0);

      vm.resetAll();
      expect(vm.resultCount, 4);
    });
  });

  group('US-M2-06: Vehicle Filtering Requirements', () {
    test('Filters by price range, multiple categories, and seats combining with AND logic', () async {
      final fakeRepo = FakeVehicleRentalRepository(sampleVehicles);
      final vm = VehicleSearchViewModel(repository: fakeRepo);
      await Future.delayed(Duration.zero);

      // Filter: price 1000-7000, categories [Hatchback, Electric], min seats 5
      vm.applyFilters(
        minPrice: 1000,
        maxPrice: 7000,
        categories: ['Hatchback', 'Electric'],
        minSeats: 5,
      );

      expect(vm.resultCount, 2);
      final names = vm.results.map((v) => v.name).toList();
      expect(names, containsAll(['Suzuki Swift VXi', 'Tesla Model 3']));

      // Combine with search keyword "tesla" -> AND logic
      vm.updateKeyword('tesla');
      expect(vm.resultCount, 1);
      expect(vm.results.first.name, 'Tesla Model 3');
    });

    test('Clearing filters restores all vehicles while preserving keyword', () async {
      final fakeRepo = FakeVehicleRentalRepository(sampleVehicles);
      final vm = VehicleSearchViewModel(repository: fakeRepo);
      await Future.delayed(Duration.zero);

      vm.updateKeyword('Kathmandu');
      vm.applyFilters(
        minPrice: 9000,
        maxPrice: 10000,
        categories: ['SUV'],
        minSeats: 7,
      );

      expect(vm.resultCount, 1);
      expect(vm.keyword, 'Kathmandu');

      vm.clearFilters();
      // Should find all Kathmandu vehicles (Toyota Fortuner 4x4, Tesla Model 3)
      expect(vm.resultCount, 2);
      expect(vm.keyword, 'Kathmandu');
    });
  });

  group('SearchVehiclesScreen UI Widget Tests', () {
    testWidgets('renders search screen, updates result count, and displays empty state with reset', (WidgetTester tester) async {
      final fakeRepo = FakeVehicleRentalRepository(sampleVehicles);
      final vm = VehicleSearchViewModel(repository: fakeRepo);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: SearchVehiclesScreen(
            showBack: false,
            viewModel: vm,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify initial state
      expect(find.text('Search Vehicles'), findsOneWidget);
      expect(find.text('4 vehicles found'), findsOneWidget);
      expect(find.text('Toyota Fortuner 4x4'), findsOneWidget);

      // Enter search keyword that returns 0 results
      await tester.enterText(find.byType(TextField), 'UnmatchedQueryXYZ');
      await tester.pumpAndSettle();

      expect(find.text('No vehicles found'), findsOneWidget);
      expect(find.text('Reset'), findsOneWidget);

      // Tap Reset button
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      expect(find.text('4 vehicles found'), findsOneWidget);
      expect(find.text('Toyota Fortuner 4x4'), findsOneWidget);
    });
  });
}
