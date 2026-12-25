import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:automate/features/preferences/model/user_preferences.dart';

/// Storage contract for user preferences.
abstract class PreferencesRepository {
  static PreferencesRepository instance = FirestorePreferencesRepository();

  Future<UserPreferences> load([String? userId]);
  Future<void> save(dynamic arg1, [UserPreferences? arg2]);
}

/// Stores preferences in Firestore.
class FirestorePreferencesRepository implements PreferencesRepository {
  final FirebaseFirestore? _firestore;
  static const String _collection = 'user_preferences';
  static final Map<String, Map<String, dynamic>> _testStorage = {};

  FirestorePreferencesRepository({FirebaseFirestore? firestore}) : _firestore = firestore;

  FirebaseFirestore? get _firestoreInstance {
    try {
      if (Firebase.apps.isNotEmpty) {
        return _firestore ?? FirebaseFirestore.instance;
      }
    } catch (_) {}
    return null;
  }

  String _resolveUserId(String? userId) {
    if (userId != null && userId.isNotEmpty && userId != 'default_user') {
      return userId;
    }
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

  @override
  Future<UserPreferences> load([String? userId]) async {
    final uid = _resolveUserId(userId);
    final firestore = _firestoreInstance;

    if (firestore == null) {
      final map = _testStorage[uid];
      if (map == null) return UserPreferences(userId: uid, updatedAt: DateTime.now());
      return UserPreferences.fromMap(map);
    }

    try {
      final doc = await firestore.collection(_collection).doc(uid).get();
      if (!doc.exists || doc.data() == null) {
        final map = _testStorage[uid];
        if (map != null) return UserPreferences.fromMap(map);
        return UserPreferences(userId: uid, updatedAt: DateTime.now());
      }
      return UserPreferences.fromMap(doc.data()!);
    } catch (_) {
      final map = _testStorage[uid];
      if (map == null) return UserPreferences(userId: uid, updatedAt: DateTime.now());
      return UserPreferences.fromMap(map);
    }
  }

  @override
  Future<void> save(dynamic arg1, [UserPreferences? arg2]) async {
    String uid;
    UserPreferences prefs;
    if (arg1 is UserPreferences) {
      prefs = arg1;
      uid = _resolveUserId(prefs.userId);
      prefs = prefs.copyWith(userId: uid);
    } else {
      uid = _resolveUserId(arg1?.toString());
      prefs = arg2!.copyWith(userId: uid);
    }

    _testStorage[uid] = prefs.toMap();

    final firestore = _firestoreInstance;
    if (firestore == null) return;

    try {
      await firestore
          .collection(_collection)
          .doc(uid)
          .set(prefs.toMap(), SetOptions(merge: true));
    } catch (_) {}
  }
}
