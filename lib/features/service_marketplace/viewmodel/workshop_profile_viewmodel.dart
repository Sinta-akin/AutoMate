import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:automate/features/service_marketplace/model/service_appointment_model.dart';
import 'package:automate/features/service_marketplace/model/service_package_model.dart';
import 'package:automate/features/service_marketplace/model/workshop_model.dart';
import 'package:automate/features/service_marketplace/repository/service_package_repository.dart';
import 'package:automate/features/service_marketplace/repository/workshop_repository.dart';

/// ViewModel for the Workshop Profile screen (US-M3-25 C, US-M3-26 C, US-M3-27).
///
/// Supports both:
/// - Owner Mode (default when no [workshopId] / [initialWorkshop] is passed):
///   loads the authenticated owner's workshop, allows editing and package CRUD.
/// - Customer / Browse Mode (when viewing a workshop from the marketplace):
///   shows workshop info and lets customers book service packages with
///   booking-time snapshot preservation.
class WorkshopProfileViewModel extends ChangeNotifier {
  final WorkshopRepository _workshopRepository;
  final ServicePackageRepository _packageRepository;

  WorkshopModel? _workshop;
  List<ServicePackageModel> _packages = const [];
  List<ServiceAppointmentModel> _appointments = const [];

  bool _isLoading = false;
  bool _isOwnerRole = false;
  bool _isUnauthenticated = false;
  String? _deletingPackageId;
  String? _bookingPackageId;
  String? _errorMessage;
  String? _actionMessage;

  StreamSubscription<List<ServicePackageModel>>? _packagesSubscription;
  StreamSubscription<List<ServiceAppointmentModel>>? _appointmentsSubscription;

  WorkshopProfileViewModel({
    WorkshopRepository? workshopRepository,
    ServicePackageRepository? packageRepository,
    WorkshopModel? initialWorkshop,
  }) : _workshopRepository = workshopRepository ?? FirebaseWorkshopRepository(),
       _packageRepository =
           packageRepository ?? FirebaseServicePackageRepository(),
       _workshop = initialWorkshop;

  // MARK: - Getters

  WorkshopModel? get workshop => _workshop;
  List<ServicePackageModel> get packages => _packages;
  List<ServiceAppointmentModel> get appointments => _appointments;

  bool get isLoading => _isLoading;
  bool get isOwnerRole => _isOwnerRole;
  bool get isUnauthenticated => _isUnauthenticated;
  String? get deletingPackageId => _deletingPackageId;
  String? get bookingPackageId => _bookingPackageId;
  String? get errorMessage => _errorMessage;
  String? get actionMessage => _actionMessage;

  String? get currentUserId => _workshopRepository.currentUserId;

  /// True only when the currently signed-in user owns the displayed workshop
  /// AND has the Workshop Owner role.
  bool get isCurrentUserOwner {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty || _workshop == null) return false;
    return _workshop!.ownerId == uid && _isOwnerRole;
  }

  // MARK: - Loading & Streams

  Future<void> loadProfile({
    String? workshopId,
    WorkshopModel? initialWorkshop,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _actionMessage = null;
    notifyListeners();

    try {
      final uid = _workshopRepository.currentUserId;
      _isUnauthenticated = uid == null || uid.isEmpty;

      if (!_isUnauthenticated) {
        _isOwnerRole = await _workshopRepository.isCurrentUserWorkshopOwner();
      } else {
        _isOwnerRole = false;
      }

      WorkshopModel? target = initialWorkshop ?? _workshop;
      if (workshopId != null && workshopId.trim().isNotEmpty) {
        target = await _workshopRepository.getWorkshopById(workshopId);
      } else if (target != null && target.workshopId.isNotEmpty) {
        final refreshed = await _workshopRepository.getWorkshopById(
          target.workshopId,
        );
        if (refreshed != null) target = refreshed;
      } else if (!_isUnauthenticated) {
        target = await _workshopRepository.getWorkshopByOwner(ownerId: uid);
      }

      _workshop = target;

      if (_workshop != null) {
        _subscribeToPackages(_workshop!.workshopId);
        if (isCurrentUserOwner) {
          _subscribeToWorkshopAppointments(_workshop!.workshopId);
        }
      } else {
        _packages = const [];
        _appointments = const [];
      }
    } on ServiceMarketplaceException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Failed to load workshop profile.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _subscribeToPackages(String workshopId) {
    _packagesSubscription?.cancel();
    _packagesSubscription = _packageRepository
        .watchPackagesByWorkshop(workshopId)
        .listen(
          (items) {
            // Guard strictly so only packages belonging to this workshop appear.
            _packages = items
                .where((pkg) => pkg.workshopId == workshopId)
                .toList(growable: false);
            notifyListeners();
          },
          onError: (Object error) {
            _errorMessage = error is ServiceMarketplaceException
                ? error.message
                : 'Failed to load service packages.';
            notifyListeners();
          },
        );
  }

  void _subscribeToWorkshopAppointments(String workshopId) {
    _appointmentsSubscription?.cancel();
    _appointmentsSubscription = _packageRepository
        .watchWorkshopAppointments(workshopId)
        .listen((items) {
          _appointments = items;
          notifyListeners();
        }, onError: (_) {});
  }

  /// Refreshes packages manually (useful after navigation return).
  Future<void> refreshPackages() async {
    final wid = _workshop?.workshopId;
    if (wid == null || wid.isEmpty) return;
    try {
      final list = await _packageRepository.getPackagesByWorkshop(wid);
      _packages = list.where((p) => p.workshopId == wid).toList();
      notifyListeners();
    } on ServiceMarketplaceException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
    }
  }

  // MARK: - Package Deletion (US-M3-27 B)

  Future<bool> deletePackage(ServicePackageModel package) async {
    if (_deletingPackageId != null) return false;
    if (!isCurrentUserOwner) {
      _errorMessage =
          'Only the workshop owner can delete this service package.';
      notifyListeners();
      return false;
    }

    _deletingPackageId = package.packageId;
    _errorMessage = null;
    _actionMessage = null;
    notifyListeners();

    try {
      await _packageRepository.deletePackage(package.packageId);
      _packages = _packages
          .where((p) => p.packageId != package.packageId)
          .toList(growable: false);
      _actionMessage = '"${package.packageName}" has been deleted.';
      return true;
    } on ServiceMarketplaceException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Failed to delete service package. Please try again.';
      return false;
    } finally {
      _deletingPackageId = null;
      notifyListeners();
    }
  }

  // MARK: - Book Service Appointment with Snapshot (US-M3-27 C)

  Future<ServiceAppointmentModel?> bookPackage({
    required ServicePackageModel package,
    required DateTime scheduledAt,
  }) async {
    if (_workshop == null || _bookingPackageId != null) return null;

    _bookingPackageId = package.packageId;
    _errorMessage = null;
    _actionMessage = null;
    notifyListeners();

    try {
      final appointment = await _packageRepository.createAppointment(
        workshop: _workshop!,
        package: package,
        scheduledAt: scheduledAt,
      );
      _actionMessage =
          'Booked "${appointment.packageNameSnapshot}" at ${appointment.formattedPrice}.';
      return appointment;
    } on ServiceMarketplaceException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Failed to book service appointment.';
      return null;
    } finally {
      _bookingPackageId = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _packagesSubscription?.cancel();
    _appointmentsSubscription?.cancel();
    super.dispose();
  }
}
