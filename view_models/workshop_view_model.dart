import 'package:flutter/foundation.dart';
import 'package:automate/models/workshop_model.dart';
import 'package:automate/repositories/workshop_repository.dart';

/// Base class with loading/error state management for view models.
abstract class BaseViewModel extends ChangeNotifier {
  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;

  void setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @protected
  Future<T> runGuarded<T>(Future<T> Function() action) async {
    setLoading(true);
    clearError();
    try {
      final result = await action();
      setLoading(false);
      return result;
    } catch (e) {
      setError(e.toString());
      setLoading(false);
      rethrow;
    }
  }
}

/// ViewModel for workshop browsing and search state.
class WorkshopBrowseViewModel extends BaseViewModel {
  final WorkshopRepository _repository;

  String _searchQuery = '';
  String _selectedLocation = '';
  String _selectedService = '';

  List<Workshop> _workshops = [];
  List<Workshop> _filteredWorkshops = [];
  bool _isLoadingInitial = true;

  WorkshopBrowseViewModel({
    WorkshopRepository? repository,
  }) : _repository = repository ?? FirebaseWorkshopRepository() {
    _loadWorkshops();
  }

  String get searchQuery => _searchQuery;
  String get selectedLocation => _selectedLocation;
  String get selectedService => _selectedService;
  List<Workshop> get workshops => _filteredWorkshops;
  int get workshopCount => _filteredWorkshops.length;
  bool get isLoadingInitial => _isLoadingInitial;
  bool get hasResults => _filteredWorkshops.isNotEmpty;

  /// Loads all active workshops.
  Future<void> _loadWorkshops() async {
    setLoading(true);
    setError(null);
    _isLoadingInitial = true;

    try {
      await for (final workshops in _repository.watchWorkshops()) {
        _workshops = workshops;
        _applyFilters();
        _isLoadingInitial = false;
        notifyListeners();
      }
    } catch (e) {
      setError(e.toString());
    } finally {
      setLoading(false);
      _isLoadingInitial = false;
    }
  }

  /// Updates search query and filters results.
  void updateSearchQuery(String query) {
    _searchQuery = query;
    _applyFilters();
    notifyListeners();
  }

  /// Updates selected location filter.
  void updateSelectedLocation(String location) {
    _selectedLocation = location;
    _applyFilters();
    notifyListeners();
  }

  /// Updates selected service filter.
  void updateSelectedService(String service) {
    _selectedService = service;
    _applyFilters();
    notifyListeners();
  }

  /// Applies search and filter criteria to workshops.
  void _applyFilters() {
    if (_searchQuery.isEmpty &&
        _selectedLocation.isEmpty &&
        _selectedService.isEmpty) {
      _filteredWorkshops = _workshops;
      return;
    }

    _filteredWorkshops = _workshops.where((workshop) {
      // Search query filter (name, description, address, services)
      final searchLower = _searchQuery.toLowerCase().trim();
      final matchesSearch = searchQuery.isEmpty ||
          workshop.name.toLowerCase().contains(searchLower) ||
          workshop.description.toLowerCase().contains(searchLower) ||
          workshop.address.toLowerCase().contains(searchLower) ||
          workshop.services.any(
              (s) => s.toLowerCase().contains(searchQuery.toLowerCase()));

      // Location filter
      final matchesLocation = selectedLocation.isEmpty ||
          workshop.address.toLowerCase().contains(selectedLocation.toLowerCase());

      // Service filter
      final matchesService = selectedService.isEmpty ||
          workshop.services.contains(selectedService);

      return matchesSearch && matchesLocation && matchesService;
    }).toList();
  }

  /// Refreshes workshop data.
  Future<void> refresh() async {
    setError(null);
    _filteredWorkshops = _workshops;
    notifyListeners();
  }

  /// Gets unique services from all workshops.
  List<String> get uniqueServices {
    final services = <String>{};
    for (final workshop in _workshops) {
      services.addAll(workshop.services);
    }
    return services.toList()..sort();
  }

  /// Gets unique locations from all workshops.
  List<String> get uniqueLocations {
    final locations = <String>{};
    for (final workshop in _workshops) {
      if (workshop.address.isNotEmpty) {
        locations.add(workshop.address.split(',')[0]);
      }
    }
    return locations.toList()..sort();
  }

  /// Fetches service packages for a specific workshop.
  Future<List<ServicePackage>> getServicePackagesByWorkshop(String workshopId) async {
    setLoading(true);
    setError(null);

    try {
      final packages = await _repository.getServicePackagesByWorkshop(workshopId);
      setLoading(false);
      return packages;
    } catch (e) {
      setError(e.toString());
      setLoading(false);
      rethrow;
    }
  }
}
