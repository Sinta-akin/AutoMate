import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:automate/features/vehicle_rental/model/vehicle_interaction_model.dart';

/// Repository for recording vehicle interaction events (views/clicks) for the Python recommendation service (US-M5-02).
class VehicleInteractionRepository {
  static final VehicleInteractionRepository instance = VehicleInteractionRepository();
  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _auth;
  final String? _authUserIdOverride;

  // In-memory test storage for unit tests and offline fallback
  // Map of userId -> List of VehicleInteractionModel
  static final Map<String, List<VehicleInteractionModel>> _testStorage = {};

  // Map of "${userId}_${vehicleId}" -> DateTime lastViewedAt for deduplication in test storage
  static final Map<String, DateTime> _testDedup = {};

  @visibleForTesting
  static DateTime? mockNow;

  DateTime get _now => mockNow ?? DateTime.now();

  VehicleInteractionRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    String? authUserIdOverride,
  })  : _firestore = firestore,
        _auth = auth,
        _authUserIdOverride = authUserIdOverride;

  FirebaseFirestore? get _firestoreInstance {
    try {
      if (Firebase.apps.isNotEmpty) {
        return _firestore ?? FirebaseFirestore.instance;
      }
    } catch (_) {}
    return null;
  }

  FirebaseAuth? get _authInstance {
    try {
      if (Firebase.apps.isNotEmpty) {
        return _auth ?? FirebaseAuth.instance;
      }
    } catch (_) {}
    return null;
  }

  String? _resolveUserId() {
    if (_authUserIdOverride != null && _authUserIdOverride.isNotEmpty) {
      return _authUserIdOverride;
    }
    try {
      final auth = _authInstance;
      if (auth != null) {
        final authUid = auth.currentUser?.uid;
        if (authUid != null && authUid.isNotEmpty) {
          return authUid;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Records a vehicle view event asynchronously with 5-minute rolling deduplication per user and vehicle.
  /// Uses a Firestore transaction for atomic concurrent deduplication checks.
  Future<void> recordView(String vehicleId) async {
    if (vehicleId.isEmpty) return;
    final uid = _resolveUserId();
    if (uid == null) {
      debugPrint('[VehicleInteraction] No authenticated user. Skipping view recording.');
      return;
    }

    final now = _now;
    final dedupKey = '${uid}_$vehicleId';

    // 1. In-memory test storage & rolling 5-minute deduplication check
    _testStorage.putIfAbsent(uid, () => []);
    final userInteractions = _testStorage[uid]!;

    final lastViewed = _testDedup[dedupKey];
    if (lastViewed != null) {
      final diffMinutes = now.difference(lastViewed).inMinutes;
      if (diffMinutes < 5) {
        debugPrint('[VehicleInteraction] Duplicate view within 5 mins (in-memory) for user $uid, vehicle $vehicleId');
        return;
      }
    }

    // Update in-memory dedup and storage
    _testDedup[dedupKey] = now;
    final interaction = VehicleInteractionModel(
      userId: uid,
      vehicleId: vehicleId,
      eventType: 'view',
      timestamp: now,
    );
    userInteractions.add(interaction);

    // 2. Firestore persistence with transactional deduplication (prevents concurrent race conditions)
    final firestore = _firestoreInstance;
    if (firestore == null) return;

    try {
      final dedupRef = firestore.collection('vehicle_interactions_dedup').doc(dedupKey);
      final eventRef = firestore.collection('vehicle_interactions').doc();

      await firestore.runTransaction((transaction) async {
        final dedupSnapshot = await transaction.get(dedupRef);
        final currentTimestamp = Timestamp.fromDate(now);

        if (dedupSnapshot.exists) {
          final data = dedupSnapshot.data() as Map<String, dynamic>;
          final lastViewedAt = data['lastViewedAt'];
          if (lastViewedAt is Timestamp) {
            final difference = now.difference(lastViewedAt.toDate());
            if (difference.inMinutes < 5) {
              return; // Within 5 minutes - skip recording
            }
          }
        }

        transaction.set(dedupRef, {'lastViewedAt': currentTimestamp});
        transaction.set(eventRef, {
          'userId': uid,
          'vehicleId': vehicleId,
          'eventType': 'view',
          'timestamp': currentTimestamp,
        });
      });

      debugPrint('[VehicleInteraction] Recorded view event (Transaction) for user $uid, vehicle $vehicleId');
    } catch (e) {
      debugPrint('[VehicleInteraction] Error recording view event: $e');
    }
  }

  @visibleForTesting
  static List<VehicleInteractionModel> getRecordedEventsForUser(String uid) {
    return _testStorage[uid] ?? [];
  }

  @visibleForTesting
  static void clearTestStorage() {
    _testStorage.clear();
    _testDedup.clear();
    mockNow = null;
  }
}
