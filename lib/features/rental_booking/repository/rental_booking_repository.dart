import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'package:automate/features/rental_booking/constants/rental_booking_constants.dart';
import 'package:automate/features/rental_booking/model/rental_booking_model.dart';
import 'package:automate/features/rental_booking/model/rental_vehicle_model.dart';

/// Exception thrown when a booking operation cannot proceed due to missing
/// authentication, validation failure, or missing driving licence.
class BookingException implements Exception {
  final String message;
  final bool requiresAuth;
  final bool requiresDrivingLicence;

  const BookingException(
    this.message, {
    this.requiresAuth = false,
    this.requiresDrivingLicence = false,
  });

  @override
  String toString() => message;
}

/// Repository contract for rental booking and driving licence operations.
abstract class RentalBookingRepository {
  String? get currentUserId;
  String get currentUserName;
  String get currentUserEmail;

  Future<bool> hasUploadedDrivingLicence({String? userId});

  Future<String> uploadDrivingLicence({
    required Uint8List bytes,
    required String fileName,
    required String extension,
  });

  Future<RentalBookingModel> createBooking({
    required RentalVehicleModel vehicle,
    required DateTime startDate,
    required DateTime endDate,
  });

  Future<void> cancelBooking({required String bookingId});

  Future<void> approveBooking({required String bookingId, String? ownerId});

  Future<void> rejectBooking({
    required String bookingId,
    String? ownerId,
    String? reason,
  });

  Stream<List<RentalBookingModel>> watchActiveVehicleBookings(String vehicleId);

  Stream<List<RentalBookingModel>> watchOwnerBookingRequests(String ownerId);

  Stream<List<RentalBookingModel>> watchRenterBookings(String renterId);

  Future<RentalBookingModel?> getBookingById(String bookingId);
}

/// Firebase implementation of [RentalBookingRepository].
class FirebaseRentalBookingRepository implements RentalBookingRepository {
  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _firestoreOverride;
  final FirebaseStorage? _storageOverride;

  FirebaseRentalBookingRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _authOverride = auth,
       _firestoreOverride = firestore,
       _storageOverride = storage;

  bool get _isFirebaseReady => Firebase.apps.isNotEmpty;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;
  FirebaseStorage get _storage => _storageOverride ?? FirebaseStorage.instance;

  @override
  String? get currentUserId {
    if (!_isFirebaseReady && _authOverride == null) return null;
    return _auth.currentUser?.uid;
  }

  @override
  String get currentUserName {
    if (!_isFirebaseReady && _authOverride == null) return 'Renter';
    final user = _auth.currentUser;
    if (user == null) return 'Renter';
    final displayName = user.displayName?.trim();
    if (displayName != null && displayName.isNotEmpty) return displayName;
    final email = user.email?.trim();
    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }
    return 'Renter';
  }

  @override
  String get currentUserEmail {
    if (!_isFirebaseReady && _authOverride == null) return '';
    return _auth.currentUser?.email ?? '';
  }

  @override
  Future<bool> hasUploadedDrivingLicence({String? userId}) async {
    final uid = userId ?? currentUserId;
    if (uid == null || uid.isEmpty) {
      throw const BookingException(
        'Please sign in to verify your driving licence.',
        requiresAuth: true,
      );
    }

    try {
      final doc = await _firestore
          .collection(RentalBookingConstants.usersCollection)
          .doc(uid)
          .get();

      if (!doc.exists) return false;
      final data = doc.data();
      if (data == null) return false;

      // Check structured drivingLicence metadata map first.
      final licenceMap = data[RentalBookingConstants.drivingLicenceField];
      if (licenceMap is Map<String, dynamic>) {
        final url = licenceMap['url'] as String?;
        if (url != null && url.trim().isNotEmpty) {
          return true;
        }
      }

      // Fallback to direct drivingLicenceUrl field if present.
      final directUrl =
          data[RentalBookingConstants.drivingLicenceUrlField] as String?;
      return directUrl != null && directUrl.trim().isNotEmpty;
    } on FirebaseException catch (e) {
      throw BookingException(
        e.message ?? 'Failed to verify driving licence status.',
      );
    }
  }

  @override
  Future<String> uploadDrivingLicence({
    required Uint8List bytes,
    required String fileName,
    required String extension,
  }) async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) {
      throw const BookingException(
        'Please sign in before uploading your driving licence.',
        requiresAuth: true,
      );
    }

    try {
      final sanitizedName = fileName.replaceAll(
        RegExp(r'[^a-zA-Z0-9._-]'),
        '_',
      );
      final storagePath =
          '${RentalBookingConstants.drivingLicencesStorageFolder}/$uid/${DateTime.now().millisecondsSinceEpoch}_$sanitizedName';

      final ref = _storage.ref().child(storagePath);
      final contentType = _contentTypeForExtension(extension);
      final uploadTask = await ref.putData(
        bytes,
        SettableMetadata(contentType: contentType),
      );
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      await _firestore
          .collection(RentalBookingConstants.usersCollection)
          .doc(uid)
          .set({
            RentalBookingConstants.drivingLicenceUrlField: downloadUrl,
            RentalBookingConstants.drivingLicenceField: {
              'url': downloadUrl,
              'fileName': fileName,
              'extension': extension,
              'sizeBytes': bytes.length,
              'storagePath': storagePath,
              'uploadedAt': FieldValue.serverTimestamp(),
            },
          }, SetOptions(merge: true));

      return downloadUrl;
    } on FirebaseException catch (e) {
      throw BookingException(
        e.message ?? 'Failed to upload driving licence. Please try again.',
      );
    }
  }

  @override
  Future<RentalBookingModel> createBooking({
    required RentalVehicleModel vehicle,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) {
      throw const BookingException(
        'Please sign in to submit a booking request.',
        requiresAuth: true,
      );
    }

    if (vehicle.id.trim().isEmpty || vehicle.ownerId.trim().isEmpty) {
      throw const BookingException(
        'Selected vehicle details are incomplete. Please try another vehicle.',
      );
    }

    if (vehicle.dailyPrice <= 0) {
      throw const BookingException('Vehicle daily rental price is invalid.');
    }

    final normalizedStart = RentalBookingConstants.normalizeDate(startDate);
    final normalizedEnd = RentalBookingConstants.normalizeDate(endDate);
    final rentalDays = normalizedEnd.difference(normalizedStart).inDays;

    if (rentalDays < 1) {
      throw const BookingException(
        'End date must be at least 1 day after the start date.',
      );
    }

    // Re-check driving licence in Firestore before creating the booking.
    final hasLicence = await hasUploadedDrivingLicence(userId: uid);
    if (!hasLicence) {
      throw const BookingException(
        'Please upload your driving licence before submitting a booking request.',
        requiresDrivingLicence: true,
      );
    }

    final double totalPrice = rentalDays * vehicle.dailyPrice;

    try {
      // Ensure requested dates do not overlap with active Pending/Approved bookings.
      final activeSnapshot = await _firestore
          .collection(RentalBookingConstants.bookingsCollection)
          .where('vehicleId', isEqualTo: vehicle.id)
          .where(
            'status',
            whereIn: [
              BookingStatus.pending.value,
              BookingStatus.approved.value,
            ],
          )
          .get();

      for (final doc in activeSnapshot.docs) {
        final existing = RentalBookingModel.fromMap(
          doc.data(),
          documentId: doc.id,
        );
        final existingStart = RentalBookingConstants.normalizeDate(
          existing.startDate,
        );
        final existingEnd = RentalBookingConstants.normalizeDate(
          existing.endDate,
        );
        final overlaps =
            normalizedStart.isBefore(existingEnd) &&
            normalizedEnd.isAfter(existingStart);
        if (overlaps) {
          throw const BookingException(
            'Selected dates overlap with an existing booking for this vehicle.',
          );
        }
      }

      final docRef = _firestore
          .collection(RentalBookingConstants.bookingsCollection)
          .doc();

      final booking = RentalBookingModel(
        bookingId: docRef.id,
        renterId: uid,
        renterName: currentUserName,
        renterEmail: currentUserEmail,
        ownerId: vehicle.ownerId,
        vehicleId: vehicle.id,
        vehicleName: vehicle.name,
        startDate: normalizedStart,
        endDate: normalizedEnd,
        rentalDays: rentalDays,
        dailyPrice: vehicle.dailyPrice,
        totalPrice: totalPrice,
        status: BookingStatus.pending,
        createdAt: DateTime.now(),
      );

      await docRef.set(booking.toMap());
      return booking;
    } on BookingException {
      rethrow;
    } on FirebaseException catch (e) {
      throw BookingException(
        e.message ?? 'Could not submit booking request. Please try again.',
      );
    }
  }

  @override
  Future<void> cancelBooking({required String bookingId}) async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) {
      throw const BookingException(
        'Please sign in to cancel a booking.',
        requiresAuth: true,
      );
    }

    if (bookingId.trim().isEmpty) {
      throw const BookingException('Invalid booking reference.');
    }

    try {
      final docRef = _firestore
          .collection(RentalBookingConstants.bookingsCollection)
          .doc(bookingId);
      final snapshot = await docRef.get();

      if (!snapshot.exists || snapshot.data() == null) {
        throw const BookingException('Booking not found.');
      }

      final booking = RentalBookingModel.fromMap(
        snapshot.data()!,
        documentId: snapshot.id,
      );

      if (booking.renterId != uid) {
        throw const BookingException('You can only cancel your own bookings.');
      }

      if (!booking.blocksAvailability) {
        throw BookingException(
          'This booking is already ${booking.status.value.toLowerCase()}.',
        );
      }

      if (!booking.canCancel()) {
        throw const BookingException(
          'Bookings can only be cancelled before the rental start date.',
        );
      }

      await docRef.update({
        'status': BookingStatus.cancelled.value,
        'cancelledAt': Timestamp.fromDate(DateTime.now()),
      });
    } on BookingException {
      rethrow;
    } on FirebaseException catch (e) {
      throw BookingException(
        e.message ?? 'Failed to cancel booking. Please try again.',
      );
    }
  }

  @override
  Future<void> approveBooking({
    required String bookingId,
    String? ownerId,
  }) async {
    final uid = ownerId ?? currentUserId;
    if (uid == null || uid.isEmpty) {
      throw const BookingException(
        'Please sign in as a vehicle owner to approve bookings.',
        requiresAuth: true,
      );
    }

    if (bookingId.trim().isEmpty) {
      throw const BookingException('Invalid booking reference.');
    }

    final docRef = _firestore
        .collection(RentalBookingConstants.bookingsCollection)
        .doc(bookingId);

    try {
      await _firestore.runTransaction((transaction) async {
        final docSnap = await transaction.get(docRef);
        if (!docSnap.exists || docSnap.data() == null) {
          throw const BookingException('Booking request not found.');
        }

        final booking = RentalBookingModel.fromMap(
          docSnap.data()!,
          documentId: docSnap.id,
        );

        if (booking.ownerId != uid) {
          throw const BookingException(
            'Only the vehicle owner can approve this booking request.',
          );
        }

        if (booking.status != BookingStatus.pending) {
          throw BookingException(
            'Only pending bookings can be approved (current status: ${booking.status.value}).',
          );
        }

        // Query all existing Approved bookings for the vehicle
        final approvedQuery = await _firestore
            .collection(RentalBookingConstants.bookingsCollection)
            .where('vehicleId', isEqualTo: booking.vehicleId)
            .where('status', isEqualTo: BookingStatus.approved.value)
            .get();

        final targetStart = RentalBookingConstants.normalizeDate(
          booking.startDate,
        );
        final targetEnd = RentalBookingConstants.normalizeDate(
          booking.endDate,
        );

        for (final existingDoc in approvedQuery.docs) {
          if (existingDoc.id == bookingId) continue;
          final existing = RentalBookingModel.fromMap(
            existingDoc.data(),
            documentId: existingDoc.id,
          );
          final existingStart = RentalBookingConstants.normalizeDate(
            existing.startDate,
          );
          final existingEnd = RentalBookingConstants.normalizeDate(
            existing.endDate,
          );

          if (targetStart.isBefore(existingEnd) &&
              targetEnd.isAfter(existingStart)) {
            throw const BookingException(
              'Cannot approve: Selected dates overlap with an already approved booking.',
            );
          }
        }

        // Check owner blocked dates
        final availabilityDoc = await _firestore
            .collection('availability')
            .doc(booking.vehicleId)
            .get();

        if (availabilityDoc.exists && availabilityDoc.data() != null) {
          final List<dynamic> blockedDateStrings =
              availabilityDoc.data()!['blockedDates'] ?? [];
          final blockedSet = blockedDateStrings
              .map(
                (d) => RentalBookingConstants.normalizeDate(
                  DateTime.parse(d as String),
                ),
              )
              .toSet();

          var d = targetStart;
          while (d.isBefore(targetEnd)) {
            if (blockedSet.contains(d)) {
              throw const BookingException(
                'Cannot approve: Selected dates overlap with a manually blocked date.',
              );
            }
            d = d.add(const Duration(days: 1));
          }
        }

        transaction.update(docRef, {
          'status': BookingStatus.approved.value,
          'approvedAt': Timestamp.fromDate(DateTime.now()),
        });
      });
    } on BookingException {
      rethrow;
    } on FirebaseException catch (e) {
      throw BookingException(
        e.message ?? 'Failed to approve booking request.',
      );
    }
  }

  @override
  Future<void> rejectBooking({
    required String bookingId,
    String? ownerId,
    String? reason,
  }) async {
    final uid = ownerId ?? currentUserId;
    if (uid == null || uid.isEmpty) {
      throw const BookingException(
        'Please sign in as a vehicle owner to reject bookings.',
        requiresAuth: true,
      );
    }

    if (bookingId.trim().isEmpty) {
      throw const BookingException('Invalid booking reference.');
    }

    try {
      final docRef = _firestore
          .collection(RentalBookingConstants.bookingsCollection)
          .doc(bookingId);

      final docSnap = await docRef.get();
      if (!docSnap.exists || docSnap.data() == null) {
        throw const BookingException('Booking request not found.');
      }

      final booking = RentalBookingModel.fromMap(
        docSnap.data()!,
        documentId: docSnap.id,
      );

      if (booking.ownerId != uid) {
        throw const BookingException(
          'Only the vehicle owner can reject this booking request.',
        );
      }

      if (booking.status != BookingStatus.pending &&
          booking.status != BookingStatus.approved) {
        throw BookingException(
          'Cannot reject a booking with status ${booking.status.value}.',
        );
      }

      final map = <String, dynamic>{
        'status': BookingStatus.rejected.value,
        'rejectedAt': Timestamp.fromDate(DateTime.now()),
      };
      if (reason != null && reason.trim().isNotEmpty) {
        map['rejectionReason'] = reason.trim();
      }

      await docRef.update(map);
    } on BookingException {
      rethrow;
    } on FirebaseException catch (e) {
      throw BookingException(
        e.message ?? 'Failed to reject booking request.',
      );
    }
  }

  @override
  Stream<List<RentalBookingModel>> watchActiveVehicleBookings(
    String vehicleId,
  ) {
    if (vehicleId.trim().isEmpty) {
      return Stream.value(const []);
    }

    return _firestore
        .collection(RentalBookingConstants.bookingsCollection)
        .where('vehicleId', isEqualTo: vehicleId)
        .where(
          'status',
          whereIn: [BookingStatus.pending.value, BookingStatus.approved.value],
        )
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) =>
                    RentalBookingModel.fromMap(doc.data(), documentId: doc.id),
              )
              .toList(),
        );
  }

  @override
  Stream<List<RentalBookingModel>> watchOwnerBookingRequests(String ownerId) {
    if (ownerId.trim().isEmpty) {
      return Stream.value(const []);
    }

    return _firestore
        .collection(RentalBookingConstants.bookingsCollection)
        .where('ownerId', isEqualTo: ownerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) =>
                    RentalBookingModel.fromMap(doc.data(), documentId: doc.id),
              )
              .toList(),
        );
  }

  @override
  Stream<List<RentalBookingModel>> watchRenterBookings(String renterId) {
    if (renterId.trim().isEmpty) {
      return Stream.value(const []);
    }

    return _firestore
        .collection(RentalBookingConstants.bookingsCollection)
        .where('renterId', isEqualTo: renterId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) =>
                    RentalBookingModel.fromMap(doc.data(), documentId: doc.id),
              )
              .toList(),
        );
  }

  @override
  Future<RentalBookingModel?> getBookingById(String bookingId) async {
    if (bookingId.trim().isEmpty) return null;
    try {
      final doc = await _firestore
          .collection(RentalBookingConstants.bookingsCollection)
          .doc(bookingId)
          .get();
      if (!doc.exists || doc.data() == null) return null;
      return RentalBookingModel.fromMap(doc.data()!, documentId: doc.id);
    } on FirebaseException catch (e) {
      throw BookingException(e.message ?? 'Failed to load booking details.');
    }
  }

  String _contentTypeForExtension(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }
}
