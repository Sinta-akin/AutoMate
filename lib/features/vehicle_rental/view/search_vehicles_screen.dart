import 'dart:io';

import 'package:flutter/material.dart';
import 'package:automate/core/constants/app_constants.dart';
import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/core/widgets/common_widgets.dart';
import 'package:automate/features/rental_booking/model/rental_vehicle_model.dart';
import 'package:automate/features/vehicle_rental/viewmodel/vehicle_search_viewmodel.dart';

/// Screen for searching and filtering available rental vehicles.
///
/// Covers:
/// - US-M2-05: Search vehicles by keyword (title, category, location),
///   case-insensitive, 30+ demo dataset, "No vehicles found" + reset option.
/// - US-M2-06: Filter by price range, multiple categories, and seats
///   combined with keyword search using AND logic, live result count,
///   and clear filters restoring the full list.
///
/// Teacher concepts (from AI39A):
/// - MVVM: Screen listens to VehicleSearchViewModel (ChangeNotifier)
/// - ListenableBuilder to rebuild only when ViewModel calls notifyListeners()
/// - TextEditingController + dispose() for search input
/// - ListView.builder for rendering 30+ items efficiently
/// - showModalBottomSheet for the filter panel
class SearchVehiclesScreen extends StatefulWidget {
  final bool showBack;
  final VehicleSearchViewModel? viewModel;

  const SearchVehiclesScreen({
    super.key,
    this.showBack = true,
    this.viewModel,
  });

  @override
  State<SearchVehiclesScreen> createState() => _SearchVehiclesScreenState();
}

class _SearchVehiclesScreenState extends State<SearchVehiclesScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final VehicleSearchViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = widget.viewModel ?? VehicleSearchViewModel();
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (widget.viewModel == null) {
      _viewModel.dispose();
    }
    super.dispose();
  }

  void _resetSearchAndFilters() {
    _searchController.clear();
    _viewModel.resetAll();
  }

  Future<void> _openFilterPanel() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FilterBottomSheet(
        initialMinPrice: _viewModel.minPrice,
        initialMaxPrice: _viewModel.maxPrice,
        initialCategories: _viewModel.selectedCategories.toList(),
        initialMinSeats: _viewModel.minSeats,
        onApply: (minPrice, maxPrice, categories, minSeats) {
          _viewModel.applyFilters(
            minPrice: minPrice,
            maxPrice: maxPrice,
            categories: categories,
            minSeats: minSeats,
          );
        },
        onClear: () {
          _viewModel.clearFilters();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppHeader(title: 'Search Vehicles', showBack: widget.showBack),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          final results = _viewModel.results;

          return Column(
            children: [
              // ── Search Bar + Filter Button ─────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: _viewModel.updateKeyword,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search title, category, or location...',
                          hintStyle: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 14,
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: AppTheme.textSecondary,
                          ),
                          suffixIcon: _viewModel.keyword.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.clear,
                                    color: AppTheme.textSecondary,
                                    size: 20,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    _viewModel.updateKeyword('');
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: AppTheme.surface,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppTheme.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppTheme.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppTheme.primaryBlue,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Filter button with active count badge
                    _FilterButton(
                      activeCount: _viewModel.activeFilterCount,
                      onTap: _openFilterPanel,
                    ),
                  ],
                ),
              ),

              // ── Result Count + Clear Filters Row (US-M2-06 AC3/AC4) ─
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_viewModel.resultCount} ${_viewModel.resultCount == 1 ? 'vehicle' : 'vehicles'} found',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (_viewModel.hasActiveFilters)
                      GestureDetector(
                        onTap: _viewModel.clearFilters,
                        child: const Text(
                          'Clear filters',
                          style: TextStyle(
                            color: AppTheme.primaryBlue,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // ── Vehicle Results or Empty State (US-M2-05 AC3) ──────
              Expanded(
                child: results.isEmpty
                    ? _EmptySearchState(onReset: _resetSearchAndFilters)
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: results.length,
                        itemBuilder: (context, index) {
                          return _SearchVehicleCard(vehicle: results[index]);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ── Filter Button with Badge ──────────────────────────────────────────────
class _FilterButton extends StatelessWidget {
  final int activeCount;
  final VoidCallback onTap;

  const _FilterButton({required this.activeCount, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasFilters = activeCount > 0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: hasFilters ? AppTheme.primaryBlue : AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasFilters ? AppTheme.primaryBlue : AppTheme.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.tune,
              color: hasFilters ? Colors.white : AppTheme.textPrimary,
              size: 20,
            ),
            if (hasFilters) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$activeCount',
                  style: const TextStyle(
                    color: AppTheme.primaryBlue,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Empty State ("No vehicles found" + Reset) ─────────────────────────────
class _EmptySearchState extends StatelessWidget {
  final VoidCallback onReset;

  const _EmptySearchState({required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                color: AppTheme.surface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off,
                color: AppTheme.textSecondary,
                size: 36,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'No vehicles found',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Try a different keyword or reset your filters to view all available vehicles.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: 180,
              child: PrimaryButton(
                text: 'Reset',
                icon: Icons.refresh,
                onPressed: onReset,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Vehicle Search Result Card ────────────────────────────────────────────
class _SearchVehicleCard extends StatelessWidget {
  final RentalVehicleModel vehicle;

  const _SearchVehicleCard({required this.vehicle});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppConstants.vehicleDetails,
          arguments: vehicle,
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppTheme.radiusMd),
                bottomLeft: Radius.circular(AppTheme.radiusMd),
              ),
              child: _buildThumbnail(),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title + Category chip
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            vehicle.title,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBlue.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            (vehicle.category ?? 'SUV'),
                            style: const TextStyle(
                              color: AppTheme.primaryBlue,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Price per day
                    Row(
                      children: [
                        const Icon(
                          Icons.currency_rupee,
                          size: 14,
                          color: AppTheme.accentOrange,
                        ),
                        Text(
                          '${vehicle.pricePerDay.toStringAsFixed(0)} / day',
                          style: const TextStyle(
                            color: AppTheme.accentOrange,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Location + Seats
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            vehicle.pickupLocation,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.event_seat_outlined,
                          size: 13,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${vehicle.seats} seats',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnail() {
    if (vehicle.effectiveImageUrls.isNotEmpty) {
      final path = vehicle.effectiveImageUrls.first;
      final isLocal = path.startsWith('/') || path.contains(':\\');
      final file = File(path);
      if (isLocal && file.existsSync()) {
        return Image.file(file, width: 100, height: 100, fit: BoxFit.cover);
      }
    }

    return Container(
      width: 100,
      height: 100,
      color: const Color(0xFF2A2A2A),
      child: const Icon(
        Icons.directions_car,
        color: AppTheme.textSecondary,
        size: 34,
      ),
    );
  }
}

// ── Filter Panel Bottom Sheet (US-M2-06) ──────────────────────────────────
class _FilterBottomSheet extends StatefulWidget {
  final double initialMinPrice;
  final double initialMaxPrice;
  final List<String> initialCategories;
  final int? initialMinSeats;
  final void Function(
    double minPrice,
    double maxPrice,
    List<String> categories,
    int? minSeats,
  )
  onApply;
  final VoidCallback onClear;

  const _FilterBottomSheet({
    required this.initialMinPrice,
    required this.initialMaxPrice,
    required this.initialCategories,
    required this.initialMinSeats,
    required this.onApply,
    required this.onClear,
  });

  @override
  State<_FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<_FilterBottomSheet> {
  late RangeValues _priceRange;
  late List<String> _selectedCategories;
  int? _selectedMinSeats;

  static const List<int?> _seatOptions = [null, 2, 4, 5, 7, 8];

  @override
  void initState() {
    super.initState();
    _priceRange = RangeValues(widget.initialMinPrice, widget.initialMaxPrice);
    _selectedCategories = List.from(widget.initialCategories);
    _selectedMinSeats = widget.initialMinSeats;
  }

  void _toggleCategory(String category) {
    setState(() {
      if (_selectedCategories.contains(category)) {
        _selectedCategories.remove(category);
      } else {
        _selectedCategories.add(category);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Filter Vehicles',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      widget.onClear();
                      Navigator.pop(context);
                    },
                    child: const Text(
                      'Clear All',
                      style: TextStyle(color: AppTheme.accentOrange),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 1. Price Range
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Price per Day',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'NPR ${_priceRange.start.round()} – ${_priceRange.end.round()}',
                    style: const TextStyle(
                      color: AppTheme.accentOrange,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              RangeSlider(
                values: _priceRange,
                min: VehicleSearchViewModel.minAllowedPrice,
                max: VehicleSearchViewModel.maxAllowedPrice,
                divisions: 18,
                activeColor: AppTheme.primaryBlue,
                inactiveColor: AppTheme.border,
                onChanged: (values) {
                  setState(() => _priceRange = values);
                },
              ),
              const SizedBox(height: 16),

              // 2. Multiple Vehicle Category Selection
              const Text(
                'Category (Select one or more)',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: VehicleSearchViewModel.categories.map((category) {
                  final isSelected = _selectedCategories.contains(category);
                  return FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (_) => _toggleCategory(category),
                    backgroundColor: AppTheme.scaffoldBackground,
                    selectedColor: AppTheme.primaryBlue,
                    checkmarkColor: Colors.white,
                    side: BorderSide(
                      color: isSelected
                          ? AppTheme.primaryBlue
                          : AppTheme.border,
                    ),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // 3. Number of Seats
              const Text(
                'Seats',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _seatOptions.map((seats) {
                  final isSelected = _selectedMinSeats == seats;
                  final label = seats == null ? 'Any' : '$seats+ seats';
                  return ChoiceChip(
                    label: Text(label),
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() => _selectedMinSeats = seats);
                    },
                    backgroundColor: AppTheme.scaffoldBackground,
                    selectedColor: AppTheme.primaryBlue,
                    side: BorderSide(
                      color: isSelected
                          ? AppTheme.primaryBlue
                          : AppTheme.border,
                    ),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 28),

              // Apply Filters button
              PrimaryButton(
                text: 'Apply Filters',
                onPressed: () {
                  widget.onApply(
                    _priceRange.start,
                    _priceRange.end,
                    _selectedCategories,
                    _selectedMinSeats,
                  );
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
