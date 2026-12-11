import 'package:flutter/material.dart';

import 'package:automate/core/constants/app_constants.dart';
import 'package:automate/core/theme/app_theme.dart';
import 'package:automate/core/widgets/common_widgets.dart';
import 'package:automate/features/service_marketplace/repository/service_package_repository.dart';
import 'package:automate/features/service_marketplace/repository/workshop_repository.dart';
import 'package:automate/features/service_marketplace/view/widgets/workshop_card.dart';
import 'package:automate/features/service_marketplace/viewmodel/workshop_browse_viewmodel.dart';

/// Customer-facing Service Marketplace browsing screen listing registered
/// workshops and their available fixed-price service packages (US-M3-25 E).
class WorkshopBrowseScreen extends StatefulWidget {
  final bool showBack;
  final WorkshopRepository? workshopRepository;
  final ServicePackageRepository? packageRepository;

  const WorkshopBrowseScreen({
    super.key,
    this.showBack = true,
    this.workshopRepository,
    this.packageRepository,
  });

  @override
  State<WorkshopBrowseScreen> createState() => _WorkshopBrowseScreenState();
}

class _WorkshopBrowseScreenState extends State<WorkshopBrowseScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final WorkshopBrowseViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = WorkshopBrowseViewModel(
      workshopRepository: widget.workshopRepository,
      packageRepository: widget.packageRepository,
    );
    _viewModel.startListening();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppHeader(title: 'Service Workshops', showBack: widget.showBack),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            final workshops = _viewModel.workshops;

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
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
                            hintText: 'Search workshops, address, or service...',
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
                                      _viewModel.clearSearch();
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
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusMd),
                              borderSide:
                                  const BorderSide(color: AppTheme.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusMd),
                              borderSide:
                                  const BorderSide(color: AppTheme.border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusMd),
                              borderSide: const BorderSide(
                                color: AppTheme.primaryBlue,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton(
                        tooltip: 'My Service Appointments',
                        onPressed: () => Navigator.pushNamed(
                          context,
                          AppConstants.serviceAppointments,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.surface,
                          side: const BorderSide(color: AppTheme.border),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusMd),
                          ),
                          fixedSize: const Size(48, 48),
                        ),
                        icon: const Icon(
                          Icons.receipt_long_outlined,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${workshops.length} ${workshops.length == 1 ? 'workshop' : 'workshops'} available',
                        style: AppTheme.labelMedium,
                      ),
                      if (_viewModel.keyword.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchController.clear();
                            _viewModel.clearSearch();
                          },
                          child: const Text(
                            'Reset search',
                            style: TextStyle(
                              color: AppTheme.primaryBlue,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: _viewModel.isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppTheme.primaryBlue,
                          ),
                        )
                      : _viewModel.errorMessage != null && workshops.isEmpty
                          ? _buildStateMessage(
                              icon: Icons.error_outline,
                              color: AppTheme.errorRed,
                              title: 'Unable to Load Workshops',
                              message: _viewModel.errorMessage!,
                              buttonText: 'Retry',
                              onPressed: _viewModel.refresh,
                            )
                          : workshops.isEmpty
                              ? _buildStateMessage(
                                  icon: Icons.storefront_outlined,
                                  color: AppTheme.primaryBlue,
                                  title: _viewModel.keyword.isNotEmpty
                                      ? 'No Matching Workshops'
                                      : 'No Workshops Registered Yet',
                                  message: _viewModel.keyword.isNotEmpty
                                      ? 'Try another workshop name, address, or service keyword.'
                                      : 'Registered workshops and their service packages will appear here.',
                                  buttonText: _viewModel.keyword.isNotEmpty
                                      ? 'Reset'
                                      : 'Refresh',
                                  onPressed: () {
                                    if (_viewModel.keyword.isNotEmpty) {
                                      _searchController.clear();
                                      _viewModel.clearSearch();
                                    } else {
                                      _viewModel.refresh();
                                    }
                                  },
                                )
                              : RefreshIndicator(
                                  color: AppTheme.primaryBlue,
                                  onRefresh: _viewModel.refresh,
                                  child: ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(
                                      20,
                                      8,
                                      20,
                                      28,
                                    ),
                                    itemCount: workshops.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 12),
                                    itemBuilder: (context, index) {
                                      final workshop = workshops[index];
                                      final packages = _viewModel
                                          .packagesForWorkshop(
                                              workshop.workshopId);
                                      return WorkshopCard(
                                        workshop: workshop,
                                        packages: packages,
                                        onTap: () => Navigator.pushNamed(
                                          context,
                                          AppConstants.workshopProfile,
                                          arguments: workshop,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildStateMessage({
    required IconData icon,
    required Color color,
    required String title,
    required String message,
    required String buttonText,
    required VoidCallback onPressed,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(height: 16),
            Text(title, style: AppTheme.headline2, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 160,
              child: SecondaryButton(
                text: buttonText,
                onPressed: onPressed,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
