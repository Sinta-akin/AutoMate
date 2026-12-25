import 'package:flutter/material.dart';

import 'package:automate/features/service_marketplace/constants/service_marketplace_constants.dart';
import 'package:automate/features/service_marketplace/model/workshop_model.dart';
import 'package:automate/features/service_marketplace/repository/workshop_repository.dart';

/// Outcome of submitting the workshop registration or edit form.
enum WorkshopSubmissionOutcome {
  success,
  requiresAuth,
  requiresWorkshopRole,
  validationError,
  failure,
}

/// ViewModel managing Workshop Registration (US-M3-25 A/B) and
/// Workshop Profile Editing (US-M3-25 D).
class WorkshopRegistrationViewModel extends ChangeNotifier {
  final WorkshopRepository _repository;
  final WorkshopModel? existingWorkshop;

  final List<String> _selectedDays = [];
  TimeOfDay? _openingTime;
  TimeOfDay? _closingTime;

  bool _isCheckingAuthorization = false;
  bool _isSubmitting = false;
  bool? _isAuthorizedWorkshopOwner;
  bool _hasExistingWorkshop = false;

  String? _daysError;
  String? _hoursError;
  String? _errorMessage;
  String? _successMessage;
  WorkshopModel? _savedWorkshop;

  WorkshopRegistrationViewModel({
    WorkshopRepository? repository,
    this.existingWorkshop,
  }) : _repository = repository ?? FirebaseWorkshopRepository() {
    if (existingWorkshop != null) {
      _selectedDays.addAll(existingWorkshop!.workingDays);
      _openingTime = ServiceMarketplaceConstants.parseTimeOfDay(
        existingWorkshop!.openingTime,
      );
      _closingTime = ServiceMarketplaceConstants.parseTimeOfDay(
        existingWorkshop!.closingTime,
      );
      _savedWorkshop = existingWorkshop;
    }
  }

  // MARK: - Getters

  bool get isEditMode => existingWorkshop != null;
  List<String> get selectedDays => List.unmodifiable(_selectedDays);
  TimeOfDay? get openingTime => _openingTime;
  TimeOfDay? get closingTime => _closingTime;

  bool get isCheckingAuthorization => _isCheckingAuthorization;
  bool get isSubmitting => _isSubmitting;
  bool get isLoading => _isCheckingAuthorization || _isSubmitting;
  bool? get isAuthorizedWorkshopOwner => _isAuthorizedWorkshopOwner;
  bool get hasExistingWorkshop => _hasExistingWorkshop;

  String? get daysError => _daysError;
  String? get hoursError => _hoursError;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  WorkshopModel? get savedWorkshop => _savedWorkshop;

  bool get isAuthenticated =>
      _repository.currentUserId != null &&
      _repository.currentUserId!.isNotEmpty;

  // MARK: - Authorization Precheck

  Future<void> checkAuthorization() async {
    _isCheckingAuthorization = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final uid = _repository.currentUserId;
      if (uid == null || uid.isEmpty) {
        _isAuthorizedWorkshopOwner = false;
        _errorMessage = 'Please sign in as a Workshop Owner to continue.';
        return;
      }

      final isOwner = await _repository.isCurrentUserWorkshopOwner();
      _isAuthorizedWorkshopOwner = isOwner;

      if (!isOwner) {
        _errorMessage = 'Access restricted: only Workshop Owner accounts can register or edit a workshop.';
        return;
      }

      if (isEditMode) {
        if (existingWorkshop!.ownerId != uid) {
          _isAuthorizedWorkshopOwner = false;
          _errorMessage = 'You can only edit your own workshop profile.';
        }
      } else {
        final existing = await _repository.getWorkshopByOwner(ownerId: uid);
        _hasExistingWorkshop = existing != null;
        if (existing != null) {
          _savedWorkshop = existing;
        }
      }
    } on ServiceMarketplaceException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Unable to verify workshop owner permissions.';
    } finally {
      _isCheckingAuthorization = false;
      notifyListeners();
    }
  }

  // MARK: - Working Days & Hours Selection

  void toggleDay(String day) {
    if (_selectedDays.contains(day)) {
      _selectedDays.remove(day);
    } else {
      // Keep canonical weekday ordering.
      _selectedDays.add(day);
      _selectedDays.sort(
        (a, b) => ServiceMarketplaceConstants.allWeekDays
            .indexOf(a)
            .compareTo(ServiceMarketplaceConstants.allWeekDays.indexOf(b)),
      );
    }
    _daysError = _selectedDays.isEmpty
        ? 'Please select at least one working day.'
        : null;
    _errorMessage = null;
    notifyListeners();
  }

  void setPresetDays(List<String> days) {
    _selectedDays
      ..clear()
      ..addAll(days);
    _daysError = null;
    _errorMessage = null;
    notifyListeners();
  }

  void selectOpeningTime(TimeOfDay time) {
    _openingTime = time;
    _validateHours();
    _errorMessage = null;
    notifyListeners();
  }

  void selectClosingTime(TimeOfDay time) {
    _closingTime = time;
    _validateHours();
    _errorMessage = null;
    notifyListeners();
  }

  bool _validateDays() {
    if (_selectedDays.isEmpty) {
      _daysError = 'Please select at least one working day.';
      return false;
    }
    _daysError = null;
    return true;
  }

  bool _validateHours() {
    if (_openingTime == null || _closingTime == null) {
      _hoursError = 'Please select both opening and closing times.';
      return false;
    }
    final openMins = ServiceMarketplaceConstants.toMinutesSinceMidnight(
      _openingTime!,
    );
    final closeMins = ServiceMarketplaceConstants.toMinutesSinceMidnight(
      _closingTime!,
    );
    if (closeMins <= openMins) {
      _hoursError = 'Closing time must be later than opening time.';
      return false;
    }
    _hoursError = null;
    return true;
  }

  /// Validates working days and working hours selections.
  bool validateScheduleFields() {
    final daysOk = _validateDays();
    final hoursOk = _validateHours();
    notifyListeners();
    return daysOk && hoursOk;
  }

  // MARK: - Submit

  Future<WorkshopSubmissionOutcome> submit({
    required String workshopName,
    required String address,
    required String phoneNumber,
  }) async {
    if (_isSubmitting) return WorkshopSubmissionOutcome.validationError;

    _errorMessage = null;
    _successMessage = null;

    final scheduleValid = validateScheduleFields();
    if (!scheduleValid ||
        workshopName.trim().isEmpty ||
        address.trim().isEmpty ||
        ServiceMarketplaceConstants.validatePhone(phoneNumber) != null) {
      notifyListeners();
      return WorkshopSubmissionOutcome.validationError;
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      final openStr = ServiceMarketplaceConstants.encodeTimeOfDay(
        _openingTime!,
      );
      final closeStr = ServiceMarketplaceConstants.encodeTimeOfDay(
        _closingTime!,
      );

      if (isEditMode) {
        final updated = await _repository.updateWorkshop(
          workshopId: existingWorkshop!.workshopId,
          workshopName: workshopName.trim(),
          address: address.trim(),
          phoneNumber: phoneNumber.trim(),
          workingDays: List<String>.from(_selectedDays),
          openingTime: openStr,
          closingTime: closeStr,
        );
        _savedWorkshop = updated;
        _successMessage = 'Workshop profile updated successfully!';
      } else {
        final created = await _repository.createWorkshop(
          workshopName: workshopName.trim(),
          address: address.trim(),
          phoneNumber: phoneNumber.trim(),
          workingDays: List<String>.from(_selectedDays),
          openingTime: openStr,
          closingTime: closeStr,
        );
        _savedWorkshop = created;
        _successMessage = 'Workshop registered successfully!';
      }
      return WorkshopSubmissionOutcome.success;
    } on ServiceMarketplaceException catch (e) {
      _errorMessage = e.message;
      if (e.requiresAuth) return WorkshopSubmissionOutcome.requiresAuth;
      if (e.requiresWorkshopRole) {
        return WorkshopSubmissionOutcome.requiresWorkshopRole;
      }
      return WorkshopSubmissionOutcome.failure;
    } catch (_) {
      _errorMessage = isEditMode
          ? 'Could not update workshop profile. Please try again.'
          : 'Could not register workshop. Please try again.';
      return WorkshopSubmissionOutcome.failure;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
