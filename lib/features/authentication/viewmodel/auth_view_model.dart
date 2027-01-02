import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:automate/core/utils/base_view_model.dart';
import 'package:automate/features/authentication/model/user_model.dart';
import 'package:automate/features/authentication/repository/auth_repository.dart';

/// ViewModel managing authentication state, login, registration, password reset, and verification.
class AuthViewModel extends BaseViewModel {
  final AuthRepository _repository;
  UserModel? _currentUserProfile;

  AuthViewModel({AuthRepository? repository})
    : _repository = repository ?? AuthRepository();

  UserModel? get currentUserProfile => _currentUserProfile;
  User? get firebaseUser => _repository.currentUser;

  Future<void> loadCurrentUserProfile() async {
    await runGuarded(() async {
      _currentUserProfile = await _repository.getCurrentUserProfile();
      notifyListeners();
    });
  }

  Future<UserCredential?> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    return await runGuarded(() async {
      final credential = await _repository.signUp(
        email: email,
        password: password,
        name: name,
      );
      notifyListeners();
      return credential;
    });
  }

  Future<void> updateUserRole(UserRole role) async {
    await runGuarded(() async {
      await _repository.updateUserRole(role);
      _currentUserProfile = await _repository.getCurrentUserProfile();
      notifyListeners();
    });
  }

  Future<UserCredential?> signIn({
    required String email,
    required String password,
  }) async {
    return await runGuarded(() async {
      final credential = await _repository.signIn(
        email: email,
        password: password,
      );
      _currentUserProfile = await _repository.getCurrentUserProfile();
      notifyListeners();
      return credential;
    });
  }

  Future<void> signOut() async {
    await runGuarded(() async {
      await _repository.signOut();
      _currentUserProfile = null;
      notifyListeners();
    });
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await runGuarded(() async {
      await _repository.sendPasswordResetEmail(email);
    });
  }

  Future<void> sendEmailVerification() async {
    await runGuarded(() async {
      await _repository.sendEmailVerification();
    });
  }

  Future<bool> checkEmailVerification() async {
    return await runGuarded(() async {
      return await _repository.checkEmailVerification();
    });
  }

  Future<void> updateUserProfile({
    required String name,
    required String phone,
    String? photoUrl,
    String? bio,
    String? address,
  }) async {
    await runGuarded(() async {
      await _repository.updateUserProfile(
        name: name,
        phone: phone,
        photoUrl: photoUrl,
        bio: bio,
        address: address,
      );
      _currentUserProfile = await _repository.getCurrentUserProfile();
      notifyListeners();
    });
  }

  Future<String?> uploadProfilePhoto(Uint8List bytes, String fileName) async {
    return await runGuarded(() async {
      final url = await _repository.uploadProfilePhoto(bytes, fileName);
      _currentUserProfile = await _repository.getCurrentUserProfile();
      notifyListeners();
      return url;
    });
  }
}
