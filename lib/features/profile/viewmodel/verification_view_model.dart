import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:automate/features/profile/model/verification_config.dart';
import 'package:automate/features/profile/model/verification_document.dart';
import 'package:automate/features/profile/repository/verification_repository.dart';

import 'package:automate/core/utils/base_view_model.dart';

class VerificationViewModel extends BaseViewModel {
  final VerificationRepository _repository;
  VerificationDocument? _document;

  VerificationViewModel({VerificationRepository? repository})
    : _repository = repository ?? VerificationRepository();

  VerificationDocument? get document => _document;

  Future<void> loadVerification(String userId) async {
    await runGuarded(() async {
      _document = await _repository.getVerification(userId);
      notifyListeners();
    });
  }

  Future<void> uploadDocument({
    required String userId,
    required VerificationDocumentType documentType,
    required String fileName,
    required int fileSizeBytes,
    Uint8List? fileBytes,
  }) async {
    await runGuarded(() async {
      final uploaded = await _repository.uploadDocument(
        userId: userId,
        documentType: documentType,
        fileName: fileName,
        fileSizeBytes: fileSizeBytes,
        fileBytes: fileBytes,
      );
      _document = uploaded;
      notifyListeners();
    });
  }

  Future<void> submitForReview(String userId) async {
    await runGuarded(() async {
      final updated = await _repository.updateStatus(
        userId,
        VerificationStatus.pendingReview,
      );
      _document = updated;
      notifyListeners();
    });
  }
}
