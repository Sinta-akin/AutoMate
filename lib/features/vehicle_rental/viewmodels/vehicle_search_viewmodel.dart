import 'package:flutter/material.dart';
import 'package:automate/features/vehicle_rental/models/vehicle_listing.dart';
import 'package:automate/features/vehicle_rental/services/vehicle_service.dart';

/// ViewModel for Search Vehicles (US-M2-05) and Filter by Price,
/// Category, and Seats (US-M2-06).
///
/// Teacher concept (from AI39A UserViewModel):
/// - Extends ChangeNotifier so the UI updates automatically via notifyListeners()
/// - Holds search/filter state and delegates data fetching to VehicleService
class VehicleSearchViewModel extends ChangeNotifier {
  final VehicleService _vehicleService;

  VehicleSearchViewModel({VehicleService? vehicleService})
      : _vehicleService = vehicleService ?? VehicleService() {
    _applySearchAndFilters();
  }

  // Price bounds for the demo dataset
  static const double minAllowedPrice = 1000;
  static const double maxAllowedPrice = 10000;

  // ── Search & Filter State ──────────────────────────────────────────
  String _keyword = '';
  double _minPrice = minAllowedPrice;
  double _maxPrice = maxAllowedPrice;
  final List<String> _selectedCategories = [];
  int? _minSeats;
  List<VehicleListing> _results = [];

  // ── Getters ────────────────────────────────────────────────────────
  String get keyword => _keyword;
  double get minPrice => _minPrice;
  double get maxPrice => _maxPrice;
  List<String> get selectedCategories => List.unmodifiable(_selectedCategories);
  int? get minSeats => _minSeats;
  List<VehicleListing> get results => List.unmodifiable(_results);
  int get resultCount => _results.length;
  int get totalCount => _vehicleService.getAllSearchableListings().length;

  /// True when any filter (price, category, or seats) is active.
  bool get hasActiveFilters =>
      _minPrice > minAllowedPrice ||
      _maxPrice < maxAllowedPrice ||
      _selectedCategories.isNotEmpty ||
      _minSeats != null;

  /// True when either a search keyword or any filter is active.
  bool get hasSearchOrFilters => _keyword.trim().isNotEmpty || hasActiveFilters;

  /// Number of active filter groups (shown as a badge on the filter button).
  int get activeFilterCount {
    int count = 0;
    if (_minPrice > minAllowedPrice || _maxPrice < maxAllowedPrice) count++;
    if (_selectedCategories.isNotEmpty) count++;
    if (_minSeats != null) count++;
    return count;
  }

  // ── Actions ────────────────────────────────────────────────────────

  /// Updates the search keyword and refreshes results immediately (US-M2-05).
  void updateKeyword(String value) {
    _keyword = value;
    _applySearchAndFilters();
  }

  /// Applies all selected filters from the filter panel (US-M2-06).
  void applyFilters({
    required double minPrice,
    required double maxPrice,
    required List<String> categories,
    required int? minSeats,
  }) {
    _minPrice = minPrice;
    _maxPrice = maxPrice;
    _selectedCategories
      ..clear()
      ..addAll(categories);
    _minSeats = minSeats;
    _applySearchAndFilters();
  }

  /// Clears only the filter panel selections while keeping the keyword.
  void clearFilters() {
    _minPrice = minAllowedPrice;
    _maxPrice = maxAllowedPrice;
    _selectedCategories.clear();
    _minSeats = null;
    _applySearchAndFilters();
  }

  /// Resets both search keyword and all filters (used on empty state Reset).
  void resetAll() {
    _keyword = '';
    _minPrice = minAllowedPrice;
    _maxPrice = maxAllowedPrice;
    _selectedCategories.clear();
    _minSeats = null;
    _applySearchAndFilters();
  }

  /// Re-runs the search/filter query (useful when new listings are added).
  void refresh() {
    _applySearchAndFilters();
  }

  void _applySearchAndFilters() {
    _results = _vehicleService.searchVehicles(
      keyword: _keyword,
      minPrice: _minPrice > minAllowedPrice ? _minPrice : null,
      maxPrice: _maxPrice < maxAllowedPrice ? _maxPrice : null,
      categories: _selectedCategories,
      minSeats: _minSeats,
    );
    notifyListeners();
  }
}
