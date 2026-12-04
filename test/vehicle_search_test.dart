import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:automate/features/vehicle_rental/presentation/screens/search_vehicles_screen.dart';
import 'package:automate/features/vehicle_rental/viewmodels/vehicle_search_viewmodel.dart';

void main() {
  group('VehicleSearchViewModel (US-M2-05 & US-M2-06)', () {
    test('loads 30+ demo vehicles initially', () {
      final vm = VehicleSearchViewModel();
      expect(vm.totalCount, greaterThanOrEqualTo(30));
      expect(vm.resultCount, vm.totalCount);
    });

    test('US-M2-05: keyword search matches title, category, and location (case-insensitive)', () {
      final vm = VehicleSearchViewModel();

      // Match by title (lowercase)
      vm.updateKeyword('corolla');
      expect(vm.results.any((v) => v.title.contains('Toyota Corolla')), isTrue);

      // Match by category (uppercase)
      vm.updateKeyword('ELECTRIC');
      expect(vm.results.isNotEmpty, isTrue);
      expect(vm.results.every((v) => v.category == 'Electric' || v.title.toLowerCase().contains('electric') || v.pickupLocation.toLowerCase().contains('electric')), isTrue);

      // Match by location (mixed case)
      vm.updateKeyword('pOkHaRa');
      expect(vm.results.isNotEmpty, isTrue);
      expect(vm.results.every((v) => v.pickupLocation.toLowerCase().contains('pokhara')), isTrue);
    });

    test('US-M2-05: search completes well within 2 seconds on 30+ dataset', () {
      final vm = VehicleSearchViewModel();
      final sw = Stopwatch()..start();
      vm.updateKeyword('kathmandu');
      sw.stop();
      expect(sw.elapsedMilliseconds, lessThan(2000));
    });

    test('US-M2-06: filters by price, multiple categories, and seats with AND logic', () {
      final vm = VehicleSearchViewModel();

      // Apply keyword "Kathmandu" + Categories ["SUV", "Electric"] + Price <= 5000 + Seats >= 5
      vm.updateKeyword('kathmandu');
      vm.applyFilters(
        minPrice: 1000,
        maxPrice: 5000,
        categories: ['SUV', 'Electric'],
        minSeats: 5,
      );

      expect(vm.results.isNotEmpty, isTrue);
      for (final v in vm.results) {
        final matchesKeyword = v.title.toLowerCase().contains('kathmandu') ||
            v.category.toLowerCase().contains('kathmandu') ||
            v.pickupLocation.toLowerCase().contains('kathmandu');
        expect(matchesKeyword, isTrue);
        expect(['SUV', 'Electric'].contains(v.category), isTrue);
        expect(v.pricePerDay, lessThanOrEqualTo(5000));
        expect(v.seats, greaterThanOrEqualTo(5));
      }
    });

    test('US-M2-06: clearing filters restores full list (when keyword is empty)', () {
      final vm = VehicleSearchViewModel();
      final fullCount = vm.totalCount;

      vm.applyFilters(
        minPrice: 2000,
        maxPrice: 4000,
        categories: ['Sedan'],
        minSeats: 5,
      );
      expect(vm.resultCount, lessThan(fullCount));

      vm.clearFilters();
      expect(vm.resultCount, fullCount);
      expect(vm.hasActiveFilters, isFalse);
    });
  });

  group('SearchVehiclesScreen Widget Tests', () {
    testWidgets('displays result count, "No vehicles found", and Reset restores list', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SearchVehiclesScreen()));

      // Initial state: 30+ vehicles found
      expect(find.textContaining('vehicles found'), findsOneWidget);

      // Type a non-matching keyword
      await tester.enterText(find.byType(TextField), 'zzznonexistent999');
      await tester.pump();

      expect(find.text('No vehicles found'), findsOneWidget);
      expect(find.text('Reset'), findsOneWidget);

      // Tap Reset button
      await tester.tap(find.text('Reset'));
      await tester.pump();

      expect(find.text('No vehicles found'), findsNothing);
      expect(find.textContaining('34 vehicles found'), findsOneWidget);
    });

    testWidgets('opens filter panel, selects multiple categories and seats, updates count, and clears filters', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SearchVehiclesScreen()));

      // Tap the filter button
      await tester.tap(find.byIcon(Icons.tune));
      await tester.pumpAndSettle();

      expect(find.text('Filter Vehicles'), findsOneWidget);
      expect(find.text('Price per Day'), findsOneWidget);

      // Select two categories: SUV and Electric
      await tester.tap(find.widgetWithText(FilterChip, 'SUV'));
      await tester.tap(find.widgetWithText(FilterChip, 'Electric'));
      await tester.tap(find.widgetWithText(ChoiceChip, '7+ seats'));
      await tester.pump();

      // Apply Filters
      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      // Result count updated & Clear filters link visible
      expect(find.text('Clear filters'), findsOneWidget);
      expect(find.textContaining('34 vehicles found'), findsNothing);

      // Tap Clear filters
      await tester.tap(find.text('Clear filters'));
      await tester.pump();

      expect(find.textContaining('34 vehicles found'), findsOneWidget);
    });
  });
}
