import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:automate/features/service_marketplace/constants/service_marketplace_constants.dart';
import 'package:automate/features/service_marketplace/model/service_appointment_model.dart';
import 'package:automate/features/service_marketplace/model/service_package_model.dart';
import 'package:automate/features/service_marketplace/model/workshop_model.dart';
import 'package:automate/features/service_marketplace/repository/workshop_repository.dart';

/// Repository contract for managing workshop service packages and
/// booking-time service appointment snapshots.
abstract class ServicePackageRepository {
  String? get currentUserId;
  String get currentUserName;

  Future<ServicePackageModel> createPackage({
    required String workshopId,
    required String packageName,
    required String description,
    required double fixedPrice,
    required int estimatedDurationMinutes,
  });

  Future<List<ServicePackageModel>> getPackagesByWorkshop(String workshopId);

  Stream<List<ServicePackageModel>> watchPackagesByWorkshop(String workshopId);

  Future<ServicePackageModel?> getPackageById(String packageId);

  Future<ServicePackageModel> updatePackage({
    required String packageId,
    required String packageName,
    required String description,
    required double fixedPrice,
    required int estimatedDurationMinutes,
  });

  Future<void> deletePackage(String packageId);

  Future<ServiceAppointmentModel> createAppointment({
    required WorkshopModel workshop,
    required ServicePackageModel package,
    required DateTime scheduledAt,
  });

  Stream<List<ServiceAppointmentModel>> watchCustomerAppointments(
    String customerId,
  );

  Stream<List<ServiceAppointmentModel>> watchWorkshopAppointments(
    String workshopId,
  );
}

/// Firebase implementation of [ServicePackageRepository].
class FirebaseServicePackageRepository implements ServicePackageRepository {
  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _firestoreOverride;
  final WorkshopRepository? _workshopRepositoryOverride;

  FirebaseServicePackageRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    WorkshopRepository? workshopRepository,
  }) : _authOverride = auth,
       _firestoreOverride = firestore,
       _workshopRepositoryOverride = workshopRepository;

  bool get _isFirebaseReady => Firebase.apps.isNotEmpty;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  WorkshopRepository get _workshopRepo =>
      _workshopRepositoryOverride ??
      FirebaseWorkshopRepository(
        auth: _authOverride,
        firestore: _firestoreOverride,
      );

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

  Future<String> _requireAuthorizedWorkshopOwner() async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) {
      throw const ServiceMarketplaceException(
        'Please sign in to manage service packages.',
        requiresAuth: true,
      );
    }

    final isOwner = await _workshopRepo.isCurrentUserWorkshopOwner();
    if (!isOwner) {
      throw const ServiceMarketplaceException(
        'Only Workshop Owners can create, edit, or delete service packages.',
        requiresWorkshopRole: true,
      );
    }
    return uid;
  }

  void _validatePackageFields({
    required String packageName,
    required String description,
    required double fixedPrice,
    required int estimatedDurationMinutes,
  }) {
    if (packageName.trim().isEmpty) {
      throw const ServiceMarketplaceException('Package name is required.');
    }
    if (description.trim().isEmpty) {
      throw const ServiceMarketplaceException(
        'Package description is required.',
      );
    }
    if (fixedPrice.isNaN || fixedPrice.isInfinite || fixedPrice <= 0) {
      throw const ServiceMarketplaceException(
        'Fixed price must be greater than zero.',
      );
    }
    if (estimatedDurationMinutes <= 0) {
      throw const ServiceMarketplaceException(
        'Estimated duration must be greater than zero.',
      );
    }
  }

  @override
  Future<ServicePackageModel> createPackage({
    required String workshopId,
    required String packageName,
    required String description,
    required double fixedPrice,
    required int estimatedDurationMinutes,
  }) async {
    final uid = await _requireAuthorizedWorkshopOwner();

    if (workshopId.trim().isEmpty) {
      throw const ServiceMarketplaceException(
        'A registered workshop is required before creating packages.',
      );
    }

    _validatePackageFields(
      packageName: packageName,
      description: description,
      fixedPrice: fixedPrice,
      estimatedDurationMinutes: estimatedDurationMinutes,
    );

    try {
      final workshop = await _workshopRepo.getWorkshopById(workshopId);
      if (workshop == null) {
        throw const ServiceMarketplaceException(
          'Workshop not found. Please register your workshop first.',
        );
      }

      if (workshop.ownerId != uid) {
        throw const ServiceMarketplaceException(
          'You cannot create service packages for another owner\'s workshop.',
          requiresWorkshopRole: true,
        );
      }

      final docRef = _firestore
          .collection(ServiceMarketplaceConstants.servicePackagesCollection)
          .doc();
      final now = DateTime.now();

      final package = ServicePackageModel(
        packageId: docRef.id,
        workshopId: workshop.workshopId,
        ownerId: uid,
        packageName: packageName.trim(),
        description: description.trim(),
        fixedPrice: fixedPrice,
        estimatedDurationMinutes: estimatedDurationMinutes,
        createdAt: now,
        updatedAt: now,
      );

      await docRef.set(package.toMap());
      return package;
    } on ServiceMarketplaceException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServiceMarketplaceException(
        e.message ?? 'Failed to create service package. Please try again.',
      );
    }
  }

  @override
  Future<List<ServicePackageModel>> getPackagesByWorkshop(
    String workshopId,
  ) async {
    if (workshopId.trim().isEmpty) return const [];
    try {
      final snapshot = await _firestore
          .collection(ServiceMarketplaceConstants.servicePackagesCollection)
          .where('workshopId', isEqualTo: workshopId)
          .get();

      final list = snapshot.docs
          .map(
            (doc) =>
                ServicePackageModel.fromMap(doc.data(), documentId: doc.id),
          )
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    } on FirebaseException catch (e) {
      throw ServiceMarketplaceException(
        e.message ?? 'Failed to load service packages.',
      );
    }
  }

  @override
  Stream<List<ServicePackageModel>> watchPackagesByWorkshop(String workshopId) {
    if (workshopId.trim().isEmpty ||
        (!_isFirebaseReady && _firestoreOverride == null)) {
      return Stream.value(const []);
    }

    return _firestore
        .collection(ServiceMarketplaceConstants.servicePackagesCollection)
        .where('workshopId', isEqualTo: workshopId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map(
                (doc) =>
                    ServicePackageModel.fromMap(doc.data(), documentId: doc.id),
              )
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  @override
  Future<ServicePackageModel?> getPackageById(String packageId) async {
    if (packageId.trim().isEmpty) return null;
    try {
      final doc = await _firestore
          .collection(ServiceMarketplaceConstants.servicePackagesCollection)
          .doc(packageId)
          .get();
      if (!doc.exists || doc.data() == null) return null;
      return ServicePackageModel.fromMap(doc.data()!, documentId: doc.id);
    } on FirebaseException catch (e) {
      throw ServiceMarketplaceException(
        e.message ?? 'Failed to load service package.',
      );
    }
  }

  @override
  Future<ServicePackageModel> updatePackage({
    required String packageId,
    required String packageName,
    required String description,
    required double fixedPrice,
    required int estimatedDurationMinutes,
  }) async {
    final uid = await _requireAuthorizedWorkshopOwner();

    if (packageId.trim().isEmpty) {
      throw const ServiceMarketplaceException('Invalid package reference.');
    }

    _validatePackageFields(
      packageName: packageName,
      description: description,
      fixedPrice: fixedPrice,
      estimatedDurationMinutes: estimatedDurationMinutes,
    );

    try {
      final docRef = _firestore
          .collection(ServiceMarketplaceConstants.servicePackagesCollection)
          .doc(packageId);
      final snapshot = await docRef.get();

      if (!snapshot.exists || snapshot.data() == null) {
        throw const ServiceMarketplaceException('Service package not found.');
      }

      final existing = ServicePackageModel.fromMap(
        snapshot.data()!,
        documentId: snapshot.id,
      );

      final workshop = await _workshopRepo.getWorkshopById(existing.workshopId);
      final ownsPackage =
          existing.ownerId == uid &&
          (workshop == null || workshop.ownerId == uid);
      if (!ownsPackage) {
        throw const ServiceMarketplaceException(
          'You can only edit service packages belonging to your own workshop.',
          requiresWorkshopRole: true,
        );
      }

      final updated = existing.copyWith(
        packageName: packageName.trim(),
        description: description.trim(),
        fixedPrice: fixedPrice,
        estimatedDurationMinutes: estimatedDurationMinutes,
        updatedAt: DateTime.now(),
      );

      // Only updates the service_packages document. Existing appointments
      // retain their booking-time snapshots untouched.
      await docRef.update({
        'packageName': updated.packageName,
        'description': updated.description,
        'fixedPrice': updated.fixedPrice,
        'estimatedDuration': updated.estimatedDurationMinutes,
        'estimatedDurationMinutes': updated.estimatedDurationMinutes,
        'updatedAt': Timestamp.fromDate(updated.updatedAt),
      });

      return updated;
    } on ServiceMarketplaceException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServiceMarketplaceException(
        e.message ?? 'Failed to update service package. Please try again.',
      );
    }
  }

  @override
  Future<void> deletePackage(String packageId) async {
    final uid = await _requireAuthorizedWorkshopOwner();

    if (packageId.trim().isEmpty) {
      throw const ServiceMarketplaceException('Invalid package reference.');
    }

    try {
      final docRef = _firestore
          .collection(ServiceMarketplaceConstants.servicePackagesCollection)
          .doc(packageId);
      final snapshot = await docRef.get();

      if (!snapshot.exists || snapshot.data() == null) {
        throw const ServiceMarketplaceException('Service package not found.');
      }

      final existing = ServicePackageModel.fromMap(
        snapshot.data()!,
        documentId: snapshot.id,
      );

      final workshop = await _workshopRepo.getWorkshopById(existing.workshopId);
      final ownsPackage =
          existing.ownerId == uid &&
          (workshop == null || workshop.ownerId == uid);
      if (!ownsPackage) {
        throw const ServiceMarketplaceException(
          'You can only delete service packages belonging to your own workshop.',
          requiresWorkshopRole: true,
        );
      }

      // Deletes only the package document; historical appointments keep their
      // own immutable snapshots and remain readable.
      await docRef.delete();
    } on ServiceMarketplaceException {
      rethrow;
    } on FirebaseException catch (e) {
      throw ServiceMarketplaceException(
        e.message ?? 'Failed to delete service package. Please try again.',
      );
    }
  }

  @override
  Future<ServiceAppointmentModel> createAppointment({
    required WorkshopModel workshop,
    required ServicePackageModel package,
    required DateTime scheduledAt,
  }) async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) {
      throw const ServiceMarketplaceException(
        'Please sign in to book a service appointment.',
        requiresAuth: true,
      );
    }

    if (package.packageId.trim().isEmpty ||
        workshop.workshopId.trim().isEmpty) {
      throw const ServiceMarketplaceException(
        'Workshop or package information is incomplete.',
      );
    }

    try {
      final docRef = _firestore
          .collection(ServiceMarketplaceConstants.appointmentsCollection)
          .doc();

      final appointment = ServiceAppointmentModel.fromPackageBooking(
        appointmentId: docRef.id,
        workshop: workshop,
        package: package,
        customerId: uid,
        customerName: currentUserName,
        scheduledAt: scheduledAt,
      );

      await docRef.set(appointment.toMap());
      return appointment;
    } on FirebaseException catch (e) {
      throw ServiceMarketplaceException(
        e.message ?? 'Failed to book service appointment. Please try again.',
      );
    }
  }

  @override
  Stream<List<ServiceAppointmentModel>> watchCustomerAppointments(
    String customerId,
  ) {
    if (customerId.trim().isEmpty ||
        (!_isFirebaseReady && _firestoreOverride == null)) {
      return Stream.value(const []);
    }

    return _firestore
        .collection(ServiceMarketplaceConstants.appointmentsCollection)
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map(
                (doc) => ServiceAppointmentModel.fromMap(
                  doc.data(),
                  documentId: doc.id,
                ),
              )
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  @override
  Stream<List<ServiceAppointmentModel>> watchWorkshopAppointments(
    String workshopId,
  ) {
    if (workshopId.trim().isEmpty ||
        (!_isFirebaseReady && _firestoreOverride == null)) {
      return Stream.value(const []);
    }

    return _firestore
        .collection(ServiceMarketplaceConstants.appointmentsCollection)
        .where('workshopId', isEqualTo: workshopId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map(
                (doc) => ServiceAppointmentModel.fromMap(
                  doc.data(),
                  documentId: doc.id,
                ),
              )
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }
}
