import 'package:flutter/foundation.dart';

import 'package:automate/features/service_marketplace/model/service_package_model.dart';
import 'package:automate/features/service_marketplace/model/workshop_model.dart';
import 'package:automate/features/service_marketplace/repository/service_package_repository.dart';
import 'package:automate/features/service_marketplace/repository/workshop_repository.dart';

/// Outcome of submitting a service package creation or edit form.
enum PackageSubmissionOutcome {
  success,
  requiresAuth,
  requiresWorkshopRole,
  requiresWorkshopProfile,
  validationError,
  failure,
}

/// ViewModel managing Service Package Creation (US-M3-26) and
/// Service Package Editing (US-M3-27 A).
class ServicePackageFormViewModel extends ChangeNotifier {
  final WorkshopRepository _workshopRepository;
  final ServicePackageRepository _packageRepository;
  final ServicePackageModel? existingPackage;

  WorkshopModel? _ownerWorkshop;
  int? _selectedDurationPresetMinutes;

  bool _isInitializing = false;
  bool _isSubmitting = false;
  bool _isAuthorized = true;

  String? _durationError;
  String? _errorMessage;
  String? _successMessage;
  ServicePackageModel? _savedPackage;

  ServicePackageFormViewModel({
    WorkshopRepository? workshopRepository,
    ServicePackageRepository? packageRepository,
    WorkshopModel? initialWorkshop,
    this.existingPackage,
  }) : _workshopRepository = workshopRepository ?? FirebaseWorkshopRepository(),
       _packageRepository =
           packageRepository ?? FirebaseServicePackageRepository(),
       _ownerWorkshop = initialWorkshop {
    if (existingPackage != null) {
      _selectedDurationPresetMinutes =
          existingPackage!.estimatedDurationMinutes;
      _savedPackage = existingPackage;
    }
  }

  // MARK: - Getters

  bool get isEditMode => existingPackage != null;
  WorkshopModel? get ownerWorkshop => _ownerWorkshop;
  int? get selectedDurationPresetMinutes => _selectedDurationPresetMinutes;

  bool get isInitializing => _isInitializing;
  bool get isSubmitting => _isSubmitting;
  bool get isLoading => _isInitializing || _isSubmitting;
  bool get isAuthorized => _isAuthorized;

  String? get durationError => _durationError;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  ServicePackageModel? get savedPackage => _savedPackage;

  // MARK: - Initialization & Authorization

  Future<void> initialize() async {
    _isInitializing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final uid = _workshopRepository.currentUserId;
      if (uid == null || uid.isEmpty) {
        _isAuthorized = false;
        _errorMessage =
            'Please sign in as a Workshop Owner to manage packages.';
        return;
      }

      final isOwner = await _workshopRepository.isCurrentUserWorkshopOwner();
      if (!isOwner) {
        _isAuthorized = false;
        _errorMessage =
            'Only Workshop Owners can create or edit service packages.';
        return;
      }

      _ownerWorkshop ??= await _workshopRepository.getWorkshopByOwner(
        ownerId: uid,
      );

      if (_ownerWorkshop == null) {
        _isAuthorized = false;
        _errorMessage = 'Please register your workshop profile before adding service packages.';
        return;
      }

      if (_ownerWorkshop!.ownerId != uid) {
        _isAuthorized = false;
        _errorMessage =
            'You cannot manage packages for another owner\'s workshop.';
        return;
      }

      if (isEditMode &&
          (existingPackage!.ownerId != uid ||
              existingPackage!.workshopId != _ownerWorkshop!.workshopId)) {
        _isAuthorized = false;
        _errorMessage = 'You can only edit service packages belonging to your own workshop.';
        return;
      }

      _isAuthorized = true;
    } on ServiceMarketplaceException catch (e) {
      _isAuthorized = false;
      _errorMessage = e.message;
    } catch (_) {
      _isAuthorized = false;
      _errorMessage = 'Unable to verify workshop ownership.';
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  void selectDurationPreset(int minutes) {
    _selectedDurationPresetMinutes = minutes;
    _durationError = null;
    _errorMessage = null;
    notifyListeners();
  }

  void clearDurationPresetSelection() {
    _selectedDurationPresetMinutes = null;
    notifyListeners();
  }

  // MARK: - Field Validation

  static String? validatePackageName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Package name is required';
    }
    return null;
  }

  static String? validateDescription(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Package description is required';
    }
    return null;
  }

  static String? validatePrice(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Fixed price is required';
    }
    final parsed = double.tryParse(value.trim());
    if (parsed == null || parsed.isNaN || parsed.isInfinite) {
      return 'Enter a valid numeric price';
    }
    if (parsed <= 0) {
      return 'Price must be greater than zero';
    }
    return null;
  }

  static String? validateDurationMinutes(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Estimated duration is required';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null) {
      return 'Enter duration in whole minutes (e.g. 60)';
    }
    if (parsed <= 0) {
      return 'Duration must be greater than zero minutes';
    }
    return null;
  }

  // MARK: - Submit

  Future<PackageSubmissionOutcome> submit({
    required String packageName,
    required String description,
    required String fixedPriceText,
    required String durationMinutesText,
  }) async {
    if (_isSubmitting) return PackageSubmissionOutcome.validationError;

    _errorMessage = null;
    _successMessage = null;
    _durationError = null;

    final nameErr = validatePackageName(packageName);
    final descErr = validateDescription(description);
    final priceErr = validatePrice(fixedPriceText);
    final durErr = validateDurationMinutes(durationMinutesText);

    if (durErr != null) {
      _durationError = durErr;
    }

    if (nameErr != null ||
        descErr != null ||
        priceErr != null ||
        durErr != null) {
      notifyListeners();
      return PackageSubmissionOutcome.validationError;
    }

    if (_ownerWorkshop == null) {
      _errorMessage =
          'No registered workshop found. Please register your workshop first.';
      notifyListeners();
      return PackageSubmissionOutcome.requiresWorkshopProfile;
    }

    final parsedPrice = double.parse(fixedPriceText.trim());
    final parsedDuration = int.parse(durationMinutesText.trim());

    _isSubmitting = true;
    notifyListeners();

    try {
      if (isEditMode) {
        final updated = await _packageRepository.updatePackage(
          packageId: existingPackage!.packageId,
          packageName: packageName.trim(),
          description: description.trim(),
          fixedPrice: parsedPrice,
          estimatedDurationMinutes: parsedDuration,
        );
        _savedPackage = updated;
        _successMessage = 'Service package updated successfully!';
      } else {
        final created = await _packageRepository.createPackage(
          workshopId: _ownerWorkshop!.workshopId,
          packageName: packageName.trim(),
          description: description.trim(),
          fixedPrice: parsedPrice,
          estimatedDurationMinutes: parsedDuration,
        );
        _savedPackage = created;
        _successMessage = 'Service package created successfully!';
      }
      return PackageSubmissionOutcome.success;
    } on ServiceMarketplaceException catch (e) {
      _errorMessage = e.message;
      if (e.requiresAuth) return PackageSubmissionOutcome.requiresAuth;
      if (e.requiresWorkshopRole) {
        return PackageSubmissionOutcome.requiresWorkshopRole;
      }
      return PackageSubmissionOutcome.failure;
    } catch (_) {
      _errorMessage = isEditMode
          ? 'Could not update service package. Please try again.'
          : 'Could not create service package. Please try again.';
      return PackageSubmissionOutcome.failure;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
