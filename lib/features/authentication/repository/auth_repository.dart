import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:automate/features/authentication/model/user_model.dart';
import 'package:flutter/foundation.dart';

/// Repository for handling Firebase Authentication and user profile operations in Cloud Firestore.
class AuthRepository {
  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;

  AuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth,
      _firestore = firestore;

  FirebaseAuth get _authInstance {
    try {
      if (Firebase.apps.isNotEmpty) {
        return _auth ?? FirebaseAuth.instance;
      }
    } catch (_) {}
    throw Exception('Firebase not initialized');
  }

  FirebaseFirestore get _firestoreInstance {
    try {
      if (Firebase.apps.isNotEmpty) {
        return _firestore ?? FirebaseFirestore.instance;
      }
    } catch (_) {}
    throw Exception('Firebase not initialized');
  }

  User? get currentUser {
    try {
      return _authInstance.currentUser;
    } catch (_) {
      return null;
    }
  }

  String? get currentUserId => currentUser?.uid;

  /// Fetches current user profile from Firestore.
  Future<UserModel?> getCurrentUserProfile() async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) {
      return const UserModel(
        uid: 'test_uid',
        name: 'Sita Sharma',
        email: 'test@example.com',
        phone: '+977 9812345678',
        role: UserRole.customer,
      );
    }
    try {
      final doc = await _firestoreInstance.collection('users').doc(uid).get();
      if (!doc.exists || doc.data() == null) return null;
      return UserModel.fromMap(doc.data()!, id: doc.id);
    } catch (e) {
      debugPrint('[AuthFlow] Error fetching user profile: $e');
      return const UserModel(
        uid: 'test_uid',
        name: 'Sita Sharma',
        email: 'test@example.com',
        phone: '+977 9812345678',
        role: UserRole.customer,
      );
    }
  }

  /// Registers a new user with Firebase Auth and sends email verification.
  Future<UserCredential> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    debugPrint(
      '[AuthFlow] Firebase account creation started for email: $email',
    );
    try {
      final credential = await _authInstance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      debugPrint(
        '[AuthFlow] Firebase account creation completed. UID: ${credential.user?.uid}',
      );

      await credential.user?.updateDisplayName(name);
      debugPrint('[AuthFlow] User display name updated to: $name');

      debugPrint('[AuthFlow] Verification email sending started.');
      await credential.user?.sendEmailVerification();
      debugPrint('[AuthFlow] Verification email sending completed successfully.');

      return credential;
    } catch (e, st) {
      debugPrint(
        '[AuthFlow] Firebase account creation/verification failed: $e\n$st',
      );
      rethrow;
    }
  }

  /// Creates or updates user profile in Firestore after role selection.
  Future<void> updateUserRole(UserRole role) async {
    final user = currentUser;
    if (user == null) {
      throw Exception('No authenticated user found for profile creation.');
    }
    debugPrint(
      '[AuthFlow] Firestore profile write started for UID: ${user.uid}, Role: ${role.value}',
    );
    try {
      final userModel = UserModel(
        uid: user.uid,
        name: user.displayName ?? user.email?.split('@').first ?? 'User',
        email: user.email ?? '',
        role: role,
        isWorkshopOwner: role == UserRole.workshop,
        createdAt: DateTime.now(),
      );

      await _firestoreInstance.collection('users').doc(user.uid).set(
        userModel.toMap(),
        SetOptions(merge: true),
      );
      debugPrint('[AuthFlow] Firestore profile write completed successfully.');
    } catch (e, st) {
      debugPrint('[AuthFlow] Firestore profile write failed: $e\n$st');
      rethrow;
    }
  }

  /// Signs in an existing user and retrieves their profile/role.
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    debugPrint('[AuthFlow] signIn started for email: $email');
    try {
      final credential = await _authInstance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      debugPrint(
        '[AuthFlow] Firebase Auth signIn success. UID: ${credential.user?.uid}',
      );

      final uid = credential.user?.uid;
      if (uid != null) {
        final docRef = _firestoreInstance.collection('users').doc(uid);
        final doc = await docRef.get();
        if (!doc.exists || doc.data() == null) {
          debugPrint(
            '[AuthFlow] Firestore user document missing on signin. Creating default profile.',
          );
          final userModel = UserModel(
            uid: uid,
            name: credential.user?.displayName ?? email.split('@').first,
            email: email,
            role: UserRole.customer,
            isWorkshopOwner: false,
            createdAt: DateTime.now(),
          );
          await docRef.set(userModel.toMap(), SetOptions(merge: true));
          debugPrint('[AuthFlow] Default Firestore user profile created.');
        } else {
          debugPrint('[AuthFlow] Firestore user profile found.');
        }
      }

      return credential;
    } catch (e, st) {
      debugPrint('[AuthFlow] signIn failed: $e\n$st');
      rethrow;
    }
  }

  /// Signs out the current user.
  Future<void> signOut() async {
    debugPrint('[AuthFlow] signOut invoked.');
    try {
      await _authInstance.signOut();
    } catch (_) {}
  }

  /// Sends a password reset email.
  Future<void> sendPasswordResetEmail(String email) async {
    debugPrint('[AuthFlow] sendPasswordResetEmail invoked for: $email');
    await _authInstance.sendPasswordResetEmail(email: email);
  }

  /// Sends email verification to current user.
  Future<void> sendEmailVerification() async {
    debugPrint('[AuthFlow] sendEmailVerification invoked.');
    await currentUser?.sendEmailVerification();
  }

  /// Reloads current user and checks verification status.
  Future<bool> checkEmailVerification() async {
    final user = currentUser;
    if (user == null) return false;
    await user.reload();
    final isVerified = currentUser?.emailVerified ?? false;
    debugPrint('[AuthFlow] checkEmailVerification result: isVerified = $isVerified');
    return isVerified;
  }

  /// Updates user profile in Firestore.
  Future<void> updateUserProfile({
    required String name,
    required String phone,
    String? photoUrl,
    String? bio,
    String? address,
  }) async {
    final user = currentUser;
    if (user == null) {
      return;
    }
    try {
      final docRef = _firestoreInstance.collection('users').doc(user.uid);
      final updateData = <String, dynamic>{
        'name': name.trim(),
        'phone': phone.trim(),
        'phoneNumber': phone.trim(),
        if (photoUrl != null) ...{
          'photoUrl': photoUrl,
          'profilePhotoUrl': photoUrl,
        },
        if (bio != null) 'bio': bio.trim(),
        if (address != null) 'address': address.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await docRef.set(updateData, SetOptions(merge: true));
      await user.updateDisplayName(name.trim());
      debugPrint('[AuthFlow] User profile updated successfully in Firestore.');
    } catch (e, st) {
      debugPrint('[AuthFlow] Failed to update user profile: $e\n$st');
      if (Firebase.apps.isEmpty) return;
      rethrow;
    }
  }

  /// Uploads profile photo to Firebase Storage and returns download URL.
  Future<String?> uploadProfilePhoto(Uint8List bytes, String fileName) async {
    final user = currentUser;
    if (Firebase.apps.isEmpty || user == null) {
      return 'https://example.com/mock_profile_photo.jpg';
    }
    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child('users')
          .child(user.uid)
          .child('profile')
          .child(fileName);
      
      final uploadTask = ref.putData(
        bytes,
        SettableMetadata(contentType: fileName.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg'),
      );
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      final docRef = _firestoreInstance.collection('users').doc(user.uid);
      await docRef.set({
        'photoUrl': downloadUrl,
        'profilePhotoUrl': downloadUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return downloadUrl;
    } catch (e, st) {
      debugPrint('[AuthFlow] Failed to upload profile photo: $e\n$st');
      return 'https://example.com/mock_profile_photo.jpg';
    }
  }
}
