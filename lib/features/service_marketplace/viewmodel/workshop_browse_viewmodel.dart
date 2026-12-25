import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:automate/features/service_marketplace/model/service_package_model.dart';
import 'package:automate/features/service_marketplace/model/workshop_model.dart';
import 'package:automate/features/service_marketplace/repository/service_package_repository.dart';
import 'package:automate/features/service_marketplace/repository/workshop_repository.dart';

/// ViewModel for customer-facing Workshop Browsing / Listing (US-M3-25 E).
class WorkshopBrowseViewModel extends ChangeNotifier {
  final WorkshopRepository _workshopRepository;
  final ServicePackageRepository _packageRepository;

  List<WorkshopModel> _allWorkshops = const [];
  final Map<String, List<ServicePackageModel>> _packagesByWorkshop = {};
  String _keyword = '';
  bool _isLoading = false;
  String? _errorMessage;

  StreamSubscription<List<WorkshopModel>>? _workshopsSubscription;

  WorkshopBrowseViewModel({
    WorkshopRepository? workshopRepository,
    ServicePackageRepository? packageRepository,
  }) : _workshopRepository = workshopRepository ?? FirebaseWorkshopRepository(),
       _packageRepository =
           packageRepository ?? FirebaseServicePackageRepository();

  String get keyword => _keyword;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<WorkshopModel> get workshops {
    final query = _keyword.trim().toLowerCase();
    if (query.isEmpty) return _allWorkshops;
    return _allWorkshops
        .where((w) {
          final matchesWorkshop =
              w.workshopName.toLowerCase().contains(query) ||
              w.address.toLowerCase().contains(query);
          if (matchesWorkshop) return true;
          final pkgs = _packagesByWorkshop[w.workshopId] ?? const [];
          return pkgs.any((p) => p.packageName.toLowerCase().contains(query));
        })
        .toList(growable: false);
  }

  List<ServicePackageModel> packagesForWorkshop(String workshopId) {
    return _packagesByWorkshop[workshopId] ?? const [];
  }

  Future<List<ServicePackageModel>> getServicePackagesByWorkshop(String workshopId) async {
    return _packageRepository.getPackagesByWorkshop(workshopId);
  }

  void startListening() {
    _workshopsSubscription?.cancel();
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _workshopsSubscription = _workshopRepository.watchAllWorkshops().listen(
      (list) async {
        _allWorkshops = list;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
        await _loadPackagesForWorkshops(list);
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = error is ServiceMarketplaceException
            ? error.message
            : 'Failed to load workshops. Please try again.';
        notifyListeners();
      },
    );
  }

  Future<void> refresh() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final list = await _workshopRepository.getAllWorkshops();
      _allWorkshops = list;
      await _loadPackagesForWorkshops(list);
    } on ServiceMarketplaceException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Failed to refresh workshops.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadPackagesForWorkshops(List<WorkshopModel> workshops) async {
    for (final w in workshops) {
      try {
        final pkgs = await _packageRepository.getPackagesByWorkshop(
          w.workshopId,
        );
        _packagesByWorkshop[w.workshopId] = pkgs;
      } catch (_) {
        // Keep browsing resilient if one workshop's packages fail to prefetch.
      }
    }
    notifyListeners();
  }

  void updateKeyword(String value) {
    _keyword = value;
    notifyListeners();
  }

  void clearSearch() {
    _keyword = '';
    notifyListeners();
  }

  @override
  void dispose() {
    _workshopsSubscription?.cancel();
    super.dispose();
  }
}
