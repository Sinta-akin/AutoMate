import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:automate/features/profile/model/verification_config.dart';
import 'package:automate/features/profile/model/verification_document.dart';

/// Repository handling document upload, validation, and persistence for user verification.
class VerificationRepository {
  // In-memory simulation store mapped by userId
  final Map<String, VerificationDocument> _store = {};

  /// Fetches existing verification document for user.
  Future<VerificationDocument?> getVerification(String userId) async {
    await Future.delayed(
      const Duration(milliseconds: 600),
    ); // Simulate network latency
    return _store[userId];
  }

  /// Validates file format and size.
  bool validateFile(String fileName, int fileSizeBytes, VerificationDocumentType type) {
    final extension = fileName.toLowerCase().contains('.')
        ? '.${fileName.split('.').last}'
        : '';
    if (fileSizeBytes > type.maxSizeBytes) {
      throw const FormatException(VerificationConstants.errorFileSize);
    }
    if (!type.allowedExtensions.contains(extension)) {
      throw const FormatException(VerificationConstants.errorInvalidFormat);
    }
    return true;
  }

  /// Uploads document (simulated storage + Firestore write).
  Future<VerificationDocument> uploadDocument({
    required String userId,
    required VerificationDocumentType documentType,
    required String fileName,
    Uint8List? fileBytes,
    required int fileSizeBytes,
  }) async {
    validateFile(fileName, fileSizeBytes, documentType);

    await Future.delayed(const Duration(seconds: 2)); // Simulate network upload

    final docId = 'doc_${DateTime.now().millisecondsSinceEpoch}';
    final doc = VerificationDocument(
      id: docId,
      userId: userId,
      documentType: documentType,
      fileName: fileName,
      fileUrl:
          'https://storage.googleapis.com/automate-verification/${VerificationConstants.staticPath(userId, documentType.code)}/$fileName',
      fileSizeBytes: fileSizeBytes,
      status: VerificationStatus.pendingReview,
      uploadedAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _store[userId] = doc;
    return doc;
  }

  /// Updates verification status (Admin / Compliance action).
  Future<VerificationDocument> updateStatus(
    String userId,
    VerificationStatus status, {
    String? rejectionReason,
  }) async {
    final existing = _store[userId];
    if (existing == null) {
      throw Exception('No verification document found for user $userId');
    }

    final updated = existing.copyWith(
      status: status,
      rejectionReason: rejectionReason,
      updatedAt: DateTime.now(),
    );

    _store[userId] = updated;
    return updated;
  }
}
