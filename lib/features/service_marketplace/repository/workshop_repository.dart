import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:automate/features/service_marketplace/constants/service_marketplace_constants.dart';
import 'package:automate/features/service_marketplace/model/workshop_model.dart';
import 'package:automate/features/service_marketplace/model/service_request_model.dart';

/// Domain exception thrown by Service Marketplace repositories when
/// authentication, role authorization, ownership, or validation fails.
class ServiceMarketplaceException implements Exception {
  final String message;
  final bool requiresAuth;
  final bool requiresWorkshopRole;

  const ServiceMarketplaceException(
    this.message, {
    this.requiresAuth = false,
    this.requiresWorkshopRole = false,
  });

  @override
  String toString() => message;
}

/// Repository contract for Workshop registration, profile, and browsing.
abstract class WorkshopRepository {
  String? get currentUserId;
  String get currentUserName;

  Future<bool> isCurrentUserWorkshopOwner();

  Future<WorkshopModel> createWorkshop({
    required String workshopName,
    required String address,
    required String phoneNumber,
    required List<String> workingDays,
    required String openingTime,
    required String closingTime,
  });

  Future<WorkshopModel?> getWorkshopByOwner({String? ownerId});

  Future<WorkshopModel?> getWorkshopById(String workshopId);

  Future<List<WorkshopModel>> getAllWorkshops();

  Stream<List<WorkshopModel>> watchAllWorkshops();

  Future<WorkshopModel> updateWorkshop({
    required String workshopId,
    required String workshopName,
    required String address,
    required String phoneNumber,
    required List<String> workingDays,
    required String openingTime,
    required String closingTime,
  });

  Stream<List<ServiceRequestModel>> getRequestsStream(String workshopId);
  Stream<List<ServiceRequestModel>> getCustomerRequests(String customerId);
  Future<void> updateStatus(String requestId, ServiceRequestStatus status, {String? rejectionReason});
  Future<void> updateProgress(String requestId, ServiceRequestStatus status);
}

/// Firebase Firestore + Auth implementation of [WorkshopRepository].
class FirebaseWorkshopRepository implements WorkshopRepository {
  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _firestoreOverride;

  FirebaseWorkshopRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _authOverride = auth,
      _firestoreOverride = firestore;

  bool get _isFirebaseReady => Firebase.apps.isNotEmpty;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  String? get currentUserId {
    if (!_isFirebaseReady && _authOverride == null) return null;
    return _auth.currentUser?.uid;
  }

  @override
  String get currentUserName {
    if (!_isFirebaseReady && _authOverride == null) return 'Customer';
    final user = _auth.currentUser;
    if (user == null) return 'Customer';
    final displayName = user.displayName?.trim();
    if (displayName != null && displayName.isNotEmpty) return displayName;
    final email = user.email?.trim();
    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }
    return 'Customer';
  }

  @override
  Future<bool> isCurrentUserWorkshopOwner() async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) return false;
    try {
      final userDoc = await _firestore
          .collection(ServiceMarketplaceConstants.usersCollection)
          .doc(uid)
          .get();
      if (!userDoc.exists || userDoc.data() == null) return false;
      final data = userDoc.data()!;
      if (data['isWorkshopOwner'] == true) return true;
      return ServiceMarketplaceConstants.isWorkshopRoleValue(data['role']) ||
          ServiceMarketplaceConstants.isWorkshopRoleValue(data['userType']) ||
          ServiceMarketplaceConstants.isWorkshopRoleValue(data['roles']);
    } on FirebaseException catch (e) {
      throw ServiceMarketplaceException(
        e.message ?? 'Failed to verify workshop owner role.',
      );
    }
  }

  Future<String> _requireAuthorizedWorkshopOwner() async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) {
      throw const ServiceMarketplaceException(
        'Please sign in to manage a workshop.',
        requiresAuth: true,
      );
    }

    final isOwner = await isCurrentUserWorkshopOwner();
    if (!isOwner) {
      throw const ServiceMarketplaceException(
        'Only users with the Workshop Owner role can perform this action.',
        requiresWorkshopRole: true,
      );
    }
    return uid;
  }

  void _validateWorkshopFields({
    required String workshopName,
    required String address,
    required String phoneNumber,
    required List<String> workingDays,
    required String openingTime,
    required String closingTime,
  }) {
    if (workshopName.trim().isEmpty) {
      throw const ServiceMarketplaceException('Workshop name is required.');
    }
    if (address.trim().isEmpty) {
      throw const ServiceMarketplaceException('Workshop address is required.');
    }
    final phoneError = ServiceMarketplaceConstants.validatePhone(phoneNumber);
    if (phoneError != null) {
      throw ServiceMarketplaceException(phoneError);
    }
    final cleanedDays = workingDays
        .map((d) => d.trim())
        .where((d) => d.isNotEmpty)
        .toList();
    if (cleanedDays.isEmpty) {
      throw const ServiceMarketplaceException(
        'Please select at least one working day.',
      );
    }
    final openTod = ServiceMarketplaceConstants.parseTimeOfDay(openingTime);
    final closeTod = ServiceMarketplaceConstants.parseTimeOfDay(closingTime);
    if (openTod == null || closeTod == null) {
      throw const ServiceMarketplaceException(
        'Please select valid opening and closing times.',
      );
    }
    final openMins = ServiceMarketplaceConstants.toMinutesSinceMidnight(
      openTod,
    );
    final closeMins = ServiceMarketplaceConstants.toMinutesSinceMidnight(
      closeTod,
    );
    if (closeMins <= openMins) {
      throw const ServiceMarketplaceException(
        'Closing time must be later than opening time.',
      );
    }
  }

  @override
  Future<WorkshopModel> createWorkshop({
    required String workshopName,
    required String address,
    required String phoneNumber,
    required List<String> workingDays,
    required String openingTime,
    required String closingTime,
  }) async {
    final uid = await _requireAuthorizedWorkshopOwner();

    _validateWorkshopFields(
      workshopName: workshopName,
      address: address,
      phoneNumber: phoneNumber,
      workingDays: workingDays,
      openingTime: openingTime,
      closingTime: closingTime,
    );

    try {
      // Prevent duplicate workshop registration for the same owner.
      final existing = await getWorkshopByOwner(ownerId: uid);
      if (existing != null) {
        throw const ServiceMarketplaceException(
          'You already have a registered workshop. You can edit your existing profile instead.',
        );
      }

      final docRef = _firestore
          .collection(ServiceMarketplaceConstants.workshopsCollection)
          .doc();
      final now = DateTime.now();
      final cleanedDays = workingDays
          .map((d) => d.trim())
          .where((d) => d.isNotEmpty)
          .toSet()
          .toList();

      final workshop = WorkshopModel(
        workshopId: docRef.id,
        ownerId: uid,
        workshopName: workshopName.trim(),
        address: address.trim(),
        phoneNumber: phoneNumber.trim(),
        workingDays: cleanedDays,
        openingTime: openingTime.trim(),
        closingTime: closingTime.trim(),
        createdAt: now,
        updatedAt: now,
      );

      await docRef.set(workshop.toMap());
      return workshop;
    } on ServiceMarketplaceException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServiceMarketplaceException(
        e.message ?? 'Failed to register workshop. Please try again.',
      );
    }
  }

  @override
  Future<WorkshopModel?> getWorkshopByOwner({String? ownerId}) async {
    final uid = ownerId ?? currentUserId;
    if (uid == null || uid.isEmpty) return null;

    try {
      final snapshot = await _firestore
          .collection(ServiceMarketplaceConstants.workshopsCollection)
          .where('ownerId', isEqualTo: uid)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;
      final doc = snapshot.docs.first;
      return WorkshopModel.fromMap(doc.data(), documentId: doc.id);
    } on FirebaseException catch (e) {
      throw ServiceMarketplaceException(
        e.message ?? 'Failed to load workshop profile.',
      );
    }
  }

  @override
  Future<WorkshopModel?> getWorkshopById(String workshopId) async {
    if (workshopId.trim().isEmpty) return null;
    try {
      final doc = await _firestore
          .collection(ServiceMarketplaceConstants.workshopsCollection)
          .doc(workshopId)
          .get();
      if (!doc.exists || doc.data() == null) return null;
      return WorkshopModel.fromMap(doc.data()!, documentId: doc.id);
    } on FirebaseException catch (e) {
      throw ServiceMarketplaceException(
        e.message ?? 'Failed to load workshop details.',
      );
    }
  }

  @override
  Future<List<WorkshopModel>> getAllWorkshops() async {
    try {
      final snapshot = await _firestore
          .collection(ServiceMarketplaceConstants.workshopsCollection)
          .get();
      final list = snapshot.docs
          .map((doc) => WorkshopModel.fromMap(doc.data(), documentId: doc.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    } on FirebaseException catch (e) {
      throw ServiceMarketplaceException(
        e.message ?? 'Failed to load workshops.',
      );
    }
  }

  @override
  Stream<List<WorkshopModel>> watchAllWorkshops() {
    if (!_isFirebaseReady && _firestoreOverride == null) {
      return Stream.value(const []);
    }
    return _firestore
        .collection(ServiceMarketplaceConstants.workshopsCollection)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map(
                (doc) => WorkshopModel.fromMap(doc.data(), documentId: doc.id),
              )
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  @override
  Future<WorkshopModel> updateWorkshop({
    required String workshopId,
    required String workshopName,
    required String address,
    required String phoneNumber,
    required List<String> workingDays,
    required String openingTime,
    required String closingTime,
  }) async {
    final uid = await _requireAuthorizedWorkshopOwner();

    if (workshopId.trim().isEmpty) {
      throw const ServiceMarketplaceException('Invalid workshop reference.');
    }

    _validateWorkshopFields(
      workshopName: workshopName,
      address: address,
      phoneNumber: phoneNumber,
      workingDays: workingDays,
      openingTime: openingTime,
      closingTime: closingTime,
    );

    try {
      final docRef = _firestore
          .collection(ServiceMarketplaceConstants.workshopsCollection)
          .doc(workshopId);
      final snapshot = await docRef.get();

      if (!snapshot.exists || snapshot.data() == null) {
        throw const ServiceMarketplaceException('Workshop not found.');
      }

      final existing = WorkshopModel.fromMap(
        snapshot.data()!,
        documentId: snapshot.id,
      );

      if (existing.ownerId != uid) {
        throw const ServiceMarketplaceException(
          'You can only edit your own workshop profile.',
          requiresWorkshopRole: true,
        );
      }

      final cleanedDays = workingDays
          .map((d) => d.trim())
          .where((d) => d.isNotEmpty)
          .toSet()
          .toList();

      final updated = existing.copyWith(
        workshopName: workshopName.trim(),
        address: address.trim(),
        phoneNumber: phoneNumber.trim(),
        workingDays: cleanedDays,
        openingTime: openingTime.trim(),
        closingTime: closingTime.trim(),
        updatedAt: DateTime.now(),
      );

      await docRef.update({
        'workshopName': updated.workshopName,
        'address': updated.address,
        'phoneNumber': updated.phoneNumber,
        'workingDays': updated.workingDays,
        'openingTime': updated.openingTime,
        'closingTime': updated.closingTime,
        'updatedAt': Timestamp.now(),
      });

      return updated;
    } on ServiceMarketplaceException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServiceMarketplaceException(
        e.message ?? 'Failed to update workshop profile. Please try again.',
      );
    }
  }

  @override
  Stream<List<ServiceRequestModel>> getRequestsStream(String workshopId) {
    return _firestore
        .collection('service_requests')
        .where('workshopId', isEqualTo: workshopId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => ServiceRequestModel.fromMap({...doc.data(), 'id': doc.id})).toList());
  }

  @override
  Stream<List<ServiceRequestModel>> getCustomerRequests(String customerId) {
    return _firestore
        .collection('service_requests')
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => ServiceRequestModel.fromMap({...doc.data(), 'id': doc.id})).toList());
  }

  @override
  Future<void> updateStatus(String requestId, ServiceRequestStatus status, {String? rejectionReason}) async {
    await _firestore.collection('service_requests').doc(requestId).update({
      'status': status.name,
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
      'updatedAt': Timestamp.now(),
    });
  }

  @override
  Future<void> updateProgress(String requestId, ServiceRequestStatus status) async {
    await updateStatus(requestId, status);
  }
}
