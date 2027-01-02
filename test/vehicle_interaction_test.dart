import 'package:flutter_test/flutter_test.dart';
import 'package:automate/features/vehicle_rental/repository/vehicle_interaction_repository.dart';

void main() {
  setUp(() {
    VehicleInteractionRepository.clearTestStorage();
  });

  group('US-M5-02: Record Vehicle Views/Clicks & Deduplication', () {
    test('1. Event field correctness (userId, vehicleId, eventType, timestamp)', () async {
      final repo = VehicleInteractionRepository(authUserIdOverride: 'user_123');
      final baseTime = DateTime(2025, 3, 1, 10, 0, 0);
      VehicleInteractionRepository.mockNow = baseTime;

      await repo.recordView('vehicle_abc');

      final events = VehicleInteractionRepository.getRecordedEventsForUser('user_123');
      expect(events.length, 1);
      expect(events[0].userId, 'user_123');
      expect(events[0].vehicleId, 'vehicle_abc');
      expect(events[0].eventType, 'view');
      expect(events[0].timestamp, baseTime);
    });

    test('2. Same user and same vehicle within 5 minutes is deduplicated to 1 event', () async {
      final repo = VehicleInteractionRepository(authUserIdOverride: 'user_123');
      final baseTime = DateTime(2025, 3, 1, 10, 0, 0);
      VehicleInteractionRepository.mockNow = baseTime;

      // First view at 10:00
      await repo.recordView('vehicle_abc');

      // Second view at 10:03 (within 5 minutes)
      VehicleInteractionRepository.mockNow = baseTime.add(const Duration(minutes: 3));
      await repo.recordView('vehicle_abc');

      final events = VehicleInteractionRepository.getRecordedEventsForUser('user_123');
      expect(events.length, 1, reason: 'Duplicate view within 5 minutes should be ignored');
    });

    test('3. Same user and different vehicles generate separate events', () async {
      final repo = VehicleInteractionRepository(authUserIdOverride: 'user_123');
      final baseTime = DateTime(2025, 3, 1, 10, 0, 0);
      VehicleInteractionRepository.mockNow = baseTime;

      await repo.recordView('vehicle_abc');
      await repo.recordView('vehicle_xyz');

      final events = VehicleInteractionRepository.getRecordedEventsForUser('user_123');
      expect(events.length, 2);
      expect(events[0].vehicleId, 'vehicle_abc');
      expect(events[1].vehicleId, 'vehicle_xyz');
    });

    test('4. Different users and the same vehicle have independent tracking', () async {
      final repoUser1 = VehicleInteractionRepository(authUserIdOverride: 'user_1');
      final repoUser2 = VehicleInteractionRepository(authUserIdOverride: 'user_2');
      final baseTime = DateTime(2025, 3, 1, 10, 0, 0);
      VehicleInteractionRepository.mockNow = baseTime;

      await repoUser1.recordView('vehicle_abc');
      await repoUser2.recordView('vehicle_abc');

      final eventsUser1 = VehicleInteractionRepository.getRecordedEventsForUser('user_1');
      final eventsUser2 = VehicleInteractionRepository.getRecordedEventsForUser('user_2');

      expect(eventsUser1.length, 1);
      expect(eventsUser1[0].userId, 'user_1');
      expect(eventsUser1[0].vehicleId, 'vehicle_abc');

      expect(eventsUser2.length, 1);
      expect(eventsUser2[0].userId, 'user_2');
      expect(eventsUser2[0].vehicleId, 'vehicle_abc');
    });

    test('5. A new event is recorded after 5 minutes have passed', () async {
      final repo = VehicleInteractionRepository(authUserIdOverride: 'user_123');
      final baseTime = DateTime(2025, 3, 1, 10, 0, 0);
      VehicleInteractionRepository.mockNow = baseTime;

      // First view at 10:00
      await repo.recordView('vehicle_abc');

      // Second view at 10:06 (6 minutes later, >= 5 minutes)
      VehicleInteractionRepository.mockNow = baseTime.add(const Duration(minutes: 6));
      await repo.recordView('vehicle_abc');

      final events = VehicleInteractionRepository.getRecordedEventsForUser('user_123');
      expect(events.length, 2, reason: 'View after 5 minutes should record a new event');
      expect(events[0].timestamp, baseTime);
      expect(events[1].timestamp, baseTime.add(const Duration(minutes: 6)));
    });

    test('6. Unauthenticated user (no user ID) skips recording', () async {
      // Without authUserIdOverride and no FirebaseAuth initialized in test, user ID is null
      final repo = VehicleInteractionRepository();
      await repo.recordView('vehicle_abc');

      final events = VehicleInteractionRepository.getRecordedEventsForUser('default_user');
      expect(events, isEmpty);
    });
  });
}
