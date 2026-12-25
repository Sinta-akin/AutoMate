import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:automate/features/vehicle_rental/model/vehicle.dart';
import 'package:automate/features/vehicle_rental/model/recently_viewed_model.dart';
import 'package:flutter/foundation.dart';

/// Repository for managing recently viewed vehicles history (US-M1-15).
class RecentlyViewedRepository {
  static final RecentlyViewedRepository instance = RecentlyViewedRepository();
  final FirebaseFirestore? _firestore;
  static final Map<String, List<Map<String, dynamic>>> _testStorage = {};

  RecentlyViewedRepository({FirebaseFirestore? firestore}) : _firestore = firestore;

  FirebaseFirestore? get _firestoreInstance {
    try {
      if (Firebase.apps.isNotEmpty) {
        return _firestore ?? FirebaseFirestore.instance;
      }
    } catch (_) {}
    return null;
  }

  String _resolveUserId() {
    try {
      if (Firebase.apps.isNotEmpty) {
        final authUid = FirebaseAuth.instance.currentUser?.uid;
        if (authUid != null && authUid.isNotEmpty) {
          return authUid;
        }
      }
    } catch (_) {}
    return 'default_user';
  }

  /// Records a vehicle view when its details page is opened.
  /// Keeps latest 10 viewed, sorted newest first, deduplicating and updating timestamp.
  Future<void> recordView(Vehicle vehicle) async {
    final uid = _resolveUserId();
    final imageUrl = vehicle.images.isNotEmpty ? vehicle.images.first : '';
    final item = RecentlyViewedVehicle(
      id: vehicle.id,
      title: vehicle.title,
      category: vehicle.categoryName,
      pricePerDay: vehicle.dailyPrice.toDouble(),
      imageUrl: imageUrl,
      viewedAt: DateTime.now(),
    );

    // In-memory test storage fallback
    _testStorage.putIfAbsent(uid, () => []);
    _testStorage[uid]!.removeWhere((element) => element['id'] == vehicle.id);
    _testStorage[uid]!.insert(0, item.toMap());
    if (_testStorage[uid]!.length > 10) {
      _testStorage[uid] = _testStorage[uid]!.sublist(0, 10);
    }

    final firestore = _firestoreInstance;
    if (firestore == null) return;

    try {
      final collectionRef = firestore.collection('users').doc(uid).collection('recently_viewed');
      await collectionRef.doc(vehicle.id).set({
        'id': vehicle.id,
        'title': vehicle.title,
        'category': vehicle.categoryName,
        'pricePerDay': vehicle.dailyPrice.toDouble(),
        'imageUrl': imageUrl,
        'viewedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Prune list to keep only latest 10
      final snapshot = await collectionRef.orderBy('viewedAt', descending: true).get();
      if (snapshot.docs.length > 10) {
        for (int i = 10; i < snapshot.docs.length; i++) {
          await snapshot.docs[i].reference.delete();
        }
      }
    } catch (e) {
      debugPrint('[RecentlyViewed] Error recording view: $e');
    }
  }

  /// Retrieves the latest 10 viewed vehicles sorted newest first.
  Future<List<RecentlyViewedVehicle>> getRecentlyViewed() async {
    final uid = _resolveUserId();
    final firestore = _firestoreInstance;

    if (firestore == null) {
      final list = _testStorage[uid] ?? [];
      return list.map((e) => RecentlyViewedVehicle.fromMap(e)).toList();
    }

    try {
      final snapshot = await firestore
          .collection('users')
          .doc(uid)
          .collection('recently_viewed')
          .orderBy('viewedAt', descending: true)
          .limit(10)
          .get();

      if (snapshot.docs.isEmpty) {
        final list = _testStorage[uid] ?? [];
        return list.map((e) => RecentlyViewedVehicle.fromMap(e)).toList();
      }

      return snapshot.docs.map((doc) {
        final data = doc.data();
        if (data['viewedAt'] == null) {
          data['viewedAt'] = Timestamp.now();
        }
        return RecentlyViewedVehicle.fromMap(data);
      }).toList();
    } catch (e) {
      debugPrint('[RecentlyViewed] Error fetching recently viewed: $e');
      final list = _testStorage[uid] ?? [];
      return list.map((e) => RecentlyViewedVehicle.fromMap(e)).toList();
    }
  }
}
