import 'package:flutter/foundation.dart';
import 'package:automate/features/rental_booking/model/rental_vehicle_model.dart';
import 'package:automate/features/vehicle_rental/repository/vehicle_rental_repository.dart';

class VehicleSearchViewModel extends ChangeNotifier {
  final VehicleRentalRepository _repository;

  List<RentalVehicleModel> _allVehicles = [];
  List<RentalVehicleModel> _results = [];

  String _keyword = '';
  double _minPrice = 0;
  double _maxPrice = 20000;
  Set<String> _selectedCategories = {};
  int _minSeats = 1;

  bool _isLoading = false;

  static const double minAllowedPrice = 0;
  static const double maxAllowedPrice = 20000;
  static const List<String> categories = [
    'SUV',
    'Sedan',
    'Hatchback',
    'Luxury',
    'Electric',
    'Van',
    'Pickup',
    'Bike',
    'Scooter',
  ];

  VehicleSearchViewModel({VehicleRentalRepository? repository})
      : _repository = repository ?? VehicleRentalRepository() {
    _loadVehicles();
  }

  List<RentalVehicleModel> get results => _results;
  bool get isLoading => _isLoading;
  String get keyword => _keyword;
  double get minPrice => _minPrice;
  double get maxPrice => _maxPrice;
  Set<String> get selectedCategories => _selectedCategories;
  int get minSeats => _minSeats;

  int get resultCount => _results.length;

  bool get hasActiveFilters {
    return _keyword.isNotEmpty ||
        _minPrice > minAllowedPrice ||
        _maxPrice < maxAllowedPrice ||
        _selectedCategories.isNotEmpty ||
        _minSeats > 1;
  }

  int get activeFilterCount {
    int count = 0;
    if (_keyword.isNotEmpty) count++;
    if (_minPrice > minAllowedPrice || _maxPrice < maxAllowedPrice) count++;
    if (_selectedCategories.isNotEmpty) count += _selectedCategories.length;
    if (_minSeats > 1) count++;
    return count;
  }

  Future<void> _loadVehicles() async {
    _isLoading = true;
    notifyListeners();

    try {
      _allVehicles = await _repository.getAllListings();
      _applyFilterLogic();
    } catch (_) {
      _allVehicles = [];
      _results = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void updateKeyword(String query) {
    _keyword = query.trim();
    _applyFilterLogic();
    notifyListeners();
  }

  void applyFilters({
    required double minPrice,
    required double maxPrice,
    required dynamic categories,
    int? minSeats,
  }) {
    _minPrice = minPrice;
    _maxPrice = maxPrice;
    if (categories is List) {
      _selectedCategories = categories.map((e) => e.toString()).toSet();
    } else if (categories is Set) {
      _selectedCategories = categories.map((e) => e.toString()).toSet();
    }
    _minSeats = minSeats ?? 1;
    _applyFilterLogic();
    notifyListeners();
  }

  void clearFilters() {
    _minPrice = minAllowedPrice;
    _maxPrice = maxAllowedPrice;
    _selectedCategories.clear();
    _minSeats = 1;
    _applyFilterLogic();
    notifyListeners();
  }

  void resetAll() {
    _keyword = '';
    clearFilters();
  }

  void _applyFilterLogic() {
    _results = _allVehicles.where((vehicle) {
      if (_keyword.isNotEmpty) {
        final query = _keyword.toLowerCase();
        final matchesTitle = vehicle.name.toLowerCase().contains(query);
        final matchesCat = (vehicle.category ?? '').toLowerCase().contains(
          query,
        );
        final matchesLoc = vehicle.location.toLowerCase().contains(query);
        final matchesBrand = vehicle.brand.toLowerCase().contains(query);
        final matchesModel = vehicle.model.toLowerCase().contains(query);
        if (!matchesTitle &&
            !matchesCat &&
            !matchesLoc &&
            !matchesBrand &&
            !matchesModel) {
          return false;
        }
      }

      if (vehicle.dailyPrice < _minPrice || vehicle.dailyPrice > _maxPrice) {
        return false;
      }

      if (_selectedCategories.isNotEmpty) {
        final vehicleCat = (vehicle.category ?? 'SUV').toLowerCase().trim();
        final matchesCat = _selectedCategories.any(
          (selected) => selected.toLowerCase().trim() == vehicleCat,
        );
        if (!matchesCat) {
          return false;
        }
      }

      if (_minSeats > 1) {
        if (vehicle.seats < _minSeats) {
          return false;
        }
      }

      return true;
    }).toList();
  }
}
