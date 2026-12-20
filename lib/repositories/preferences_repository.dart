import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:automate/models/user_preferences.dart';

/// Storage contract for user preferences.
abstract class PreferencesRepository {
  static PreferencesRepository instance = FirestorePreferencesRepository();

  Future<UserPreferences> load(String userId);
  Future<void> save(String userId, UserPreferences preferences);
}

/// Stores preferences in Firestore.
class FirestorePreferencesRepository implements PreferencesRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'user_preferences';

  @override
  Future<UserPreferences> load(String userId) async {
    final doc = await _firestore.collection(_collection).doc(userId).get();
    
    if (!doc.exists || doc.data() == null) {
      return const UserPreferences();
    }
    
    return UserPreferences.fromMap(doc.data()!);
  }

  @override
  Future<void> save(String userId, UserPreferences preferences) async {
    await _firestore.collection(_collection).doc(userId).set(
      preferences.toMap(),
      SetOptions(merge: true),
    );
  }
}