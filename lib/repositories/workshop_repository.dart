import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:automate/models/workshop_model.dart';

/// Exception thrown when workshop operations fail.
class WorkshopException implements Exception {
  final String message;
  final bool requiresAuth;

  const WorkshopException(this.message, {this.requiresAuth = false});

  @override
  String toString() => message;
}

/// Repository contract for workshop and service package operations.
abstract class WorkshopRepository {
  String? get currentUserId;
  Stream<List<Workshop>> watchWorkshops();
  Future<List<Workshop>> searchWorkshops({
    String? query,
    String? location,
    String? serviceKeyword,
  });
  Future<Workshop?> getWorkshopById(String workshopId);
  Stream<List<ServicePackage>> watchServicePackages(String workshopId);
  Future<List<ServicePackage>> getServicePackagesByWorkshop(String workshopId);
}

/// Firebase implementation of [WorkshopRepository].
class FirebaseWorkshopRepository implements WorkshopRepository {
  final FirebaseFirestore? _firestoreOverride;
  final String? _authUserIdOverride;

  FirebaseWorkshopRepository({
    FirebaseFirestore? firestore,
    String? authUserId,
  })  : _firestoreOverride = firestore,
            _authUserIdOverride = authUserId;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  String? get currentUserId => _authUserIdOverride;

  @override
  Stream<List<Workshop>> watchWorkshops() {
    return _firestore
        .collection('workshops')
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Workshop.fromFirestore(doc))
            .toList());
  }

  @override
  Future<List<Workshop>> searchWorkshops({
    String? query,
    String? location,
    String? serviceKeyword,
  }) async {
    try {
      Query<Map<String, dynamic>> baseQuery = _firestore
          .collection('workshops')
          .where('isActive', isEqualTo: true);

      if (location != null && location.trim().isNotEmpty) {
        baseQuery = baseQuery
            .where('address', isGreaterThanOrEqualTo: location)
            .where('address', isLessThanOrEqualTo: '${location}\uf8ff');
      }

      if (serviceKeyword != null && serviceKeyword.trim().isNotEmpty) {
        baseQuery = baseQuery
            .where('services', arrayContains: serviceKeyword.trim());
      }

      if (query != null && query.trim().isNotEmpty) {
        final searchLower = query.toLowerCase().trim();
        final snapshot = await baseQuery.get();

        final filtered = snapshot.docs
            .where((doc) {
              final data = doc.data();
              final name = (data['name'] as String?)?.toLowerCase() ?? '';
              final description = (data['description'] as String?)?.toLowerCase() ?? '';
              final address = (data['address'] as String?)?.toLowerCase() ?? '';
              final services = List<String>.from(data['services'] ?? []);

              return name.contains(searchLower) ||
                  description.contains(searchLower) ||
                  address.contains(searchLower) ||
                  services.any((s) => s.toLowerCase().contains(searchLower));
            })
            .map((doc) => Workshop.fromFirestore(doc))
            .toList();

        return filtered;
      }

      final snapshot = await baseQuery.get();
      return snapshot.docs.map((doc) => Workshop.fromFirestore(doc)).toList();
    } on FirebaseException catch (e) {
      throw WorkshopException(
        e.message ?? 'Failed to search workshops.',
      );
    }
  }

  @override
  Future<Workshop?> getWorkshopById(String workshopId) async {
    if (workshopId.trim().isEmpty) return null;
    try {
      final doc = await _firestore
          .collection('workshops')
          .doc(workshopId)
          .get();

      if (!doc.exists || doc.data() == null) return null;
      return Workshop.fromFirestore(doc);
    } on FirebaseException catch (e) {
      throw WorkshopException(
        e.message ?? 'Failed to load workshop details.',
      );
    }
  }

  @override
  Stream<List<ServicePackage>> watchServicePackages(String workshopId) {
    if (workshopId.trim().isEmpty) {
      return Stream.value(const []);
    }

    return _firestore
        .collection('workshops')
        .doc(workshopId)
        .collection('servicePackages')
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ServicePackage.fromFirestore(doc))
            .toList());
  }

  @override
  Future<List<ServicePackage>> getServicePackagesByWorkshop(
    String workshopId,
  ) async {
    if (workshopId.trim().isEmpty) return [];
    try {
      final snapshot = await _firestore
          .collection('workshops')
          .doc(workshopId)
          .collection('servicePackages')
          .where('isActive', isEqualTo: true)
          .get();

      return snapshot.docs
          .map((doc) => ServicePackage.fromFirestore(doc))
          .toList();
    } on FirebaseException catch (e) {
      throw WorkshopException(
        e.message ?? 'Failed to load service packages.',
      );
    }
  }
}