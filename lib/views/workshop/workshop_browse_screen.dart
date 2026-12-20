import 'package:flutter/material.dart';
import 'package:automate/core/theme/app_theme.dart';
import 'package:automate/core/widgets/common_widgets.dart';
import 'package:automate/models/workshop_model.dart';
import 'package:automate/view_models/workshop_view_model.dart';
import 'package:automate/views/workshop/workshop_details_screen.dart';

/// Workshop Browse Screen - displays list of workshops with search and filters.
class WorkshopBrowseScreen extends StatefulWidget {
  const WorkshopBrowseScreen({super.key});

  @override
  State<WorkshopBrowseScreen> createState() => _WorkshopBrowseScreenState();
}

class _WorkshopBrowseScreenState extends State<WorkshopBrowseScreen> {
  late final WorkshopBrowseViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = WorkshopBrowseViewModel();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            if (_viewModel.isLoadingInitial) {
              return _buildLoadingState();
            }

            if (_viewModel.hasError) {
              return _buildErrorState();
            }

            return _buildContent();
          },
        ),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.scaffoldBackground,
      elevation: 0,
      title: const Text(
        'Find Workshops',
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.search, color: AppTheme.textPrimary),
          onPressed: () => _showSearchSheet(),
        ),
      ],
    );
  }

  Widget _buildContent() {
    final workshops = _viewModel.workshops;

    if (workshops.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      children: [
        // Filters section
        _buildFilters(),
        const SizedBox(height: 16),

        // Results count
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${workshops.length} workshops found',
                style: AppTheme.labelMedium,
              ),
              if (workshops.length > 1)
                TextButton.icon(
                  onPressed: () => _showSortOptions(),
                  icon: const Icon(Icons.sort, size: 16, color: AppTheme.primaryBlue),
                  label: const Text(
                    'Sort',
                    style: TextStyle(color: AppTheme.primaryBlue),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Workshop list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: workshops.length,
            itemBuilder: (context, index) {
              return WorkshopCard(
                workshop: workshops[index],
                onTap: () => _navigateToWorkshopDetails(workshops[index]),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFilters() {
    final services = _viewModel.uniqueServices;
    final locations = _viewModel.uniqueLocations;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Service filter chips
        if (services.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Services',
                  style: AppTheme.sectionSubtitle,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 36,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: services.length,
                    itemBuilder: (context, index) {
                      final service = services[index];
                      final isSelected = _viewModel.selectedService == service;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(service),
                          selected: isSelected,
                          onSelected: (selected) {
                            _viewModel.updateSelectedService(
                              selected ? service : '',
                            );
                          },
                          backgroundColor: AppTheme.surface,
                          selectedColor: AppTheme.primaryBlue.withValues(alpha: 0.15),
                          labelStyle: TextStyle(
                            color: isSelected ? AppTheme.primaryBlue : AppTheme.textSecondary,
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(
                              color: isSelected ? AppTheme.primaryBlue : AppTheme.border,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        if (services.isNotEmpty && locations.isNotEmpty)
          const SizedBox(height: 12),

        // Location filter chips
        if (locations.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Locations',
                  style: AppTheme.sectionSubtitle,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 36,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: locations.length,
                    itemBuilder: (context, index) {
                      final location = locations[index];
                      final isSelected = _viewModel.selectedLocation == location;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(location),
                          selected: isSelected,
                          onSelected: (selected) {
                            _viewModel.updateSelectedLocation(
                              selected ? location : '',
                            );
                          },
                          backgroundColor: AppTheme.surface,
                          selectedColor: AppTheme.primaryBlue.withValues(alpha: 0.15),
                          labelStyle: TextStyle(
                            color: isSelected ? AppTheme.primaryBlue : AppTheme.textSecondary,
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(
                              color: isSelected ? AppTheme.primaryBlue : AppTheme.border,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.primaryBlue.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: CircularProgressIndicator(
                color: AppTheme.primaryBlue,
                strokeWidth: 2,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Loading workshops...',
            style: AppTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppTheme.errorRed.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.error_outline,
                  color: AppTheme.errorRed,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Oops! Something went wrong',
              style: AppTheme.headline2,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _viewModel.errorMessage ?? 'Failed to load workshops.',
              style: AppTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              text: 'Try Again',
              onPressed: () => _viewModel.refresh(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final hasActiveFilters = _viewModel.searchQuery.isNotEmpty ||
        _viewModel.selectedLocation.isNotEmpty ||
        _viewModel.selectedService.isNotEmpty;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.textSecondary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.search_off,
                  color: AppTheme.textSecondary,
                  size: 40,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              hasActiveFilters ? 'No workshops found' : 'No workshops available',
              style: AppTheme.headline2,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              hasActiveFilters
                  ? 'Try adjusting your filters or search query'
                  : 'Check back later for new workshops',
              style: AppTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (hasActiveFilters) ...[
              const SizedBox(height: 24),
              SecondaryButton(
                text: 'Clear Filters',
                onPressed: () {
                  _viewModel.updateSearchQuery('');
                  _viewModel.updateSelectedLocation('');
                  _viewModel.updateSelectedService('');
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showSearchSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusLg)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Search input
              AppTextField(
                label: 'Search workshops',
                hint: 'Find by name, service, or location',
                controller: TextEditingController(text: _viewModel.searchQuery),
                prefixIcon: Icons.search_outlined,
                keyboardType: TextInputType.text,
                validator: null,
              ),
              const SizedBox(height: 24),
              // Actions
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      text: 'Clear',
                      onPressed: () {
                        _viewModel.updateSearchQuery('');
                        Navigator.pop(context);
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: PrimaryButton(
                      text: 'Search',
                      onPressed: () {
                        _viewModel.updateSearchQuery(_viewModel.searchQuery);
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppTheme.radiusLg)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Sort By',
              style: AppTheme.headline2,
            ),
            const SizedBox(height: 24),
            _buildSortOption('Rating (High to Low)', () {
              // TODO: Implement sorting by rating
              Navigator.pop(context);
            }),
            const SizedBox(height: 12),
            _buildSortOption('Reviews (High to Low)', () {
              // TODO: Implement sorting by review count
              Navigator.pop(context);
            }),
            const SizedBox(height: 12),
            _buildSortOption('Closest First', () {
              // TODO: Implement sorting by distance
              Navigator.pop(context);
            }),
            const SizedBox(height: 12),
            _buildSortOption('Price (Low to High)', () {
              // TODO: Implement sorting by price
              Navigator.pop(context);
            }),
            const SizedBox(height: 24),
            PrimaryButton(
              text: 'Cancel',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSortOption(String label, VoidCallback onTap) {
    return ListTile(
      leading: const Icon(Icons.sort, color: AppTheme.primaryBlue),
      title: Text(
        label,
        style: const TextStyle(color: AppTheme.textPrimary),
      ),
      trailing: const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
      onTap: onTap,
    );
  }

  void _navigateToWorkshopDetails(Workshop workshop) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WorkshopDetailsScreen(workshop: workshop),
      ),
    );
  }
}

/// Card widget for displaying workshop summary.
class WorkshopCard extends StatelessWidget {
  final Workshop workshop;
  final VoidCallback onTap;

  const WorkshopCard({
    super.key,
    required this.workshop,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            // Workshop image placeholder
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppTheme.primaryBlue.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: workshop.imageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      child: Image.network(
                        workshop.imageUrl!,
                        fit: BoxFit.cover,
                      ),
                    )
                  : const Center(
                      child: Icon(
                        Icons.business_outlined,
                        color: AppTheme.primaryBlue,
                        size: 32,
                      ),
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          workshop.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.star,
                            size: 14,
                            color: AppTheme.accentOrange,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            workshop.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          workshop.address,
                          style: AppTheme.labelMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (workshop.services.isNotEmpty)
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: workshop.services.take(2).map((service) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppTheme.border,
                            ),
                          ),
                          child: Text(
                            service,
                            style: AppTheme.labelMedium,
                          ),
                        );
                      }).toList(),
                    ),
                  if (workshop.services.length > 2)
                    Text(
                      '+${workshop.services.length - 2} more',
                      style: AppTheme.labelMedium,
                    ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppTheme.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
