import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:automate/features/preferences/model/user_preferences.dart';

class UserPreferencesRepository {
  final FirebaseFirestore? _firestore;
  static final Map<String, Map<String, dynamic>> _testStorage = {};

  UserPreferencesRepository({FirebaseFirestore? firestore}) : _firestore = firestore;

  FirebaseFirestore? get _firestoreInstance {
    try {
      if (Firebase.apps.isNotEmpty) {
        return _firestore ?? FirebaseFirestore.instance;
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveUserPreferences(UserPreferences prefs) async {
    final uid = prefs.userId ?? 'default_user';
    _testStorage[uid] = prefs.toJson();

    final firestore = _firestoreInstance;
    if (firestore == null) return;

    try {
      await firestore
          .collection('user_preferences')
          .doc(uid)
          .set(prefs.toJson(), SetOptions(merge: true));
    } catch (_) {}
  }

  Future<UserPreferences?> getUserPreferences(String userId) async {
    final firestore = _firestoreInstance;
    if (firestore == null) {
      final map = _testStorage[userId];
      if (map == null) return null;
      return UserPreferences.fromJson(map);
    }

    try {
      final doc = await firestore
          .collection('user_preferences')
          .doc(userId)
          .get();
      if (!doc.exists || doc.data() == null) {
        final map = _testStorage[userId];
        if (map == null) return null;
        return UserPreferences.fromJson(map);
      }
      return UserPreferences.fromJson(doc.data()!);
    } catch (_) {
      final map = _testStorage[userId];
      if (map == null) return null;
      return UserPreferences.fromJson(map);
    }
  }

  Stream<UserPreferences?> watchUserPreferences(String userId) {
    final firestore = _firestoreInstance;
    if (firestore == null) {
      return Stream.value(_testStorage[userId] != null ? UserPreferences.fromJson(_testStorage[userId]!) : null);
    }
    return firestore
        .collection('user_preferences')
        .doc(userId)
        .snapshots()
        .map(
          (doc) => doc.exists ? UserPreferences.fromJson(doc.data()!) : null,
        );
  }
}
