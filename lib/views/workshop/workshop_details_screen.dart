import 'package:flutter/material.dart';
import 'package:automate/core/theme/app_theme.dart';
import 'package:automate/core/widgets/common_widgets.dart';
import 'package:automate/models/workshop_model.dart';
import 'package:automate/view_models/workshop_view_model.dart';

/// Workshop Details Screen - displays full workshop profile and service packages.
class WorkshopDetailsScreen extends StatefulWidget {
  final Workshop workshop;

  const WorkshopDetailsScreen({
    super.key,
    required this.workshop,
  });

  @override
  State<WorkshopDetailsScreen> createState() => _WorkshopDetailsScreenState();
}

class _WorkshopDetailsScreenState extends State<WorkshopDetailsScreen> {
  late final WorkshopBrowseViewModel _viewModel;
  final List<ServicePackage> _servicePackages = [];

  @override
  void initState() {
    super.initState();
    _viewModel = WorkshopBrowseViewModel();
    _loadServicePackages();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadServicePackages() async {
    try {
      final packages = await _viewModel.getServicePackagesByWorkshop(widget.workshop.id);
      if (mounted) {
        setState(() => _servicePackages.addAll(packages));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load service packages: $e'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: _servicePackages.isEmpty
            ? _buildLoadingState()
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildWorkshopHeader(),
                    const SizedBox(height: 24),
                    _buildWorkshopInfo(),
                    const SizedBox(height: 24),
                    _buildServicePackages(),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: AppTheme.scaffoldBackground,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        widget.workshop.name,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      ),
      centerTitle: true,
    );
  }

  Widget _buildWorkshopHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Workshop name and rating
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.workshop.name,
                    style: AppTheme.headline2,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.star,
                        size: 20,
                        color: AppTheme.accentOrange,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        widget.workshop.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '(${widget.workshop.reviewCount} reviews)',
                        style: AppTheme.bodyMedium,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (widget.workshop.imageUrl != null)
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  child: Image.network(
                    widget.workshop.imageUrl!,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // Action buttons
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                text: 'Call',
                onPressed: () => _makePhoneCall(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PrimaryButton(
                text: 'View Packages',
                onPressed: () {
                  final packageList = _servicePackages;
                  if (packageList.isNotEmpty) {
                    _navigateToServicePackageSelection(packageList);
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWorkshopInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Contact info card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.info_outlined,
                    color: AppTheme.primaryBlue,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Workshop Information',
                    style: AppTheme.sectionHeading,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildInfoRow(
                Icons.location_on_outlined,
                'Address',
                widget.workshop.address,
              ),
              const SizedBox(height: 12),
              _buildInfoRow(
                Icons.phone_outlined,
                'Phone',
                widget.workshop.phone,
                isAction: true,
                onTap: () => _makePhoneCall(),
              ),
              if (widget.workshop.email != null) ...[
                const SizedBox(height: 12),
                _buildInfoRow(
                  Icons.email_outlined,
                  'Email',
                  widget.workshop.email!,
                  isAction: true,
                  onTap: () => _sendEmail(),
                ),
              ],
              if (widget.workshop.website != null) ...[
                const SizedBox(height: 12),
                _buildInfoRow(
                  Icons.language_outlined,
                  'Website',
                  widget.workshop.website!,
                  isAction: true,
                  onTap: () => _openWebsite(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Operating hours card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.schedule_outlined,
                    color: AppTheme.accentOrange,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Operating Hours',
                    style: AppTheme.sectionHeading,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ...widget.workshop.operatingHours.entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDayName(entry.key),
                        style: AppTheme.bodyMedium,
                      ),
                      Text(
                        _formatHours(entry.value),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Services tag cloud
        if (widget.workshop.services.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.build_outlined,
                      color: AppTheme.successGreen,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Services Offered',
                      style: AppTheme.sectionHeading,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: widget.workshop.services.map((service) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.successGreen.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                        border: Border.all(
                          color: AppTheme.successGreen.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        service,
                        style: const TextStyle(
                          color: AppTheme.successGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildServicePackages() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Service Packages',
              style: AppTheme.headline2,
            ),
            TextButton(
              onPressed: () => _navigateToServicePackageSelection(_servicePackages),
              child: const Text(
                'Select Package',
                style: TextStyle(
                  color: AppTheme.primaryBlue,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ..._servicePackages.map((package) {
          return ServicePackageCard(
            package: package,
            onTap: () => _navigateToPackageDetails(package),
          );
        }).toList(),
      ],
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value, {
    bool isAction = false,
    VoidCallback? onTap,
  }) {
    return Row(
      children: [
        Icon(icon, color: AppTheme.textSecondary, size: 18),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTheme.labelMedium),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
        if (isAction)
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryBlue.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_forward_ios,
                color: AppTheme.primaryBlue,
                size: 14,
              ),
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
            'Loading workshop details...',
            style: AppTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  String _formatDayName(String key) {
    final days = {
      'monday': 'Monday',
      'tuesday': 'Tuesday',
      'wednesday': 'Wednesday',
      'thursday': 'Thursday',
      'friday': 'Friday',
      'saturday': 'Saturday',
      'sunday': 'Sunday',
    };
    return days[key.toLowerCase()] ?? key;
  }

  String _formatHours(dynamic value) {
    if (value is String) return value;
    if (value is Map<String, dynamic>) {
      final open = value['open'] ?? '';
      final close = value['close'] ?? '';
      if (open.isNotEmpty && close.isNotEmpty) return '$open - $close';
    }
    return '';
  }

  void _makePhoneCall() {
    // In production, use url_launcher to make actual call
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Calling ${widget.workshop.phone}...'),
        backgroundColor: AppTheme.successGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _sendEmail() {
    if (widget.workshop.email == null) return;
    // In production, use url_launcher to open email client
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opening email to ${widget.workshop.email}...'),
        backgroundColor: AppTheme.successGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openWebsite() {
    if (widget.workshop.website == null) return;
    // In production, use url_launcher to open website
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Opening ${widget.workshop.website}...'),
        backgroundColor: AppTheme.successGreen,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _navigateToServicePackageSelection(List<ServicePackage> packages) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServicePackageSelectionScreen(
          workshop: widget.workshop,
          servicePackages: packages,
        ),
      ),
    );
  }

  void _navigateToPackageDetails(ServicePackage package) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServicePackageDetailsScreen(
          workshop: widget.workshop,
          package: package,
        ),
      ),
    );
  }
}

/// Card widget for displaying service package summary.
class ServicePackageCard extends StatelessWidget {
  final ServicePackage package;
  final VoidCallback onTap;

  const ServicePackageCard({
    super.key,
    required this.package,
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
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppTheme.accentOrange.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: package.imageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      child: Image.network(
                        package.imageUrl!,
                        fit: BoxFit.cover,
                      ),
                    )
                  : const Center(
                      child: Icon(
                        Icons.build_outlined,
                        color: AppTheme.accentOrange,
                        size: 32,
                      ),
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    package.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    package.description,
                    style: AppTheme.bodyMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.successGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'NPR ${package.price.toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: AppTheme.successGreen,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.access_time_outlined,
                        size: 14,
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${package.estimatedDurationMinutes} min',
                        style: AppTheme.labelMedium,
                      ),
                    ],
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

/// Service Package Details Screen.
class ServicePackageDetailsScreen extends StatelessWidget {
  final Workshop workshop;
  final ServicePackage package;

  const ServicePackageDetailsScreen({
    super.key,
    required this.workshop,
    required this.package,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.scaffoldBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          package.title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Package image
              if (package.imageUrl != null)
                Container(
                  width: double.infinity,
                  height: 200,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    image: DecorationImage(
                      image: NetworkImage(package.imageUrl!),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              const SizedBox(height: 24),

              // Package title
              Text(
                package.title,
                style: AppTheme.headline2,
              ),
              const SizedBox(height: 8),

              // Price
              Row(
                children: [
                  Text(
                    'NPR ${package.price.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.successGreen,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '/ ${package.estimatedDurationMinutes} min',
                    style: AppTheme.bodyMedium,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Description
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.description_outlined,
                          color: AppTheme.primaryBlue,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Description',
                          style: AppTheme.sectionHeading,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      package.description,
                      style: AppTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Included items
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.check_circle_outlined,
                          color: AppTheme.successGreen,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'What\'s Included',
                          style: AppTheme.sectionHeading,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ...package.includedItems.map((item) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check,
                              color: AppTheme.successGreen,
                              size: 18,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item,
                                style: AppTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Workshop info
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.business_outlined,
                          color: AppTheme.accentOrange,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'At ${workshop.name}',
                          style: AppTheme.sectionHeading,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      workshop.address,
                      style: AppTheme.bodyMedium,
                    ),
                    if (workshop.phone.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Phone: ${workshop.phone}',
                        style: AppTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Primary action
              PrimaryButton(
                text: 'Select Package',
                onPressed: () {
                  Navigator.pop(context, package);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Service Package Selection Screen.
class ServicePackageSelectionScreen extends StatefulWidget {
  final Workshop workshop;
  final List<ServicePackage> servicePackages;

  const ServicePackageSelectionScreen({
    super.key,
    required this.workshop,
    required this.servicePackages,
  });

  @override
  State<ServicePackageSelectionScreen> createState() =>
      _ServicePackageSelectionScreenState();
}

class _ServicePackageSelectionScreenState
    extends State<ServicePackageSelectionScreen> {
  final Set<String> _selectedPackageIds = {};

  Set<ServicePackage> get selectedPackages {
    return widget.servicePackages
        .where((p) => _selectedPackageIds.contains(p.id))
        .toSet();
  }

  double get totalPrice {
    return selectedPackages.fold<double>(0, (sum, p) => sum + p.price);
  }

  void _togglePackageSelection(String packageId) {
    setState(() {
      if (_selectedPackageIds.contains(packageId)) {
        _selectedPackageIds.remove(packageId);
      } else {
        _selectedPackageIds.add(packageId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppBar(
        backgroundColor: AppTheme.scaffoldBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Select Package',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        centerTitle: true,
        actions: [
          if (_selectedPackageIds.isNotEmpty)
            TextButton(
              onPressed: () {
                setState(() => _selectedPackageIds.clear());
              },
              child: const Text(
                'Clear',
                style: TextStyle(color: AppTheme.errorRed),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Package list
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                itemCount: widget.servicePackages.length,
                itemBuilder: (context, index) {
                  final package = widget.servicePackages[index];
                  final isSelected = _selectedPackageIds.contains(package.id);
                  return ServicePackageSelectionCard(
                    package: package,
                    isSelected: isSelected,
                    onTap: () => _togglePackageSelection(package.id),
                  );
                },
              ),
            ),
            // Bottom summary bar
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppTheme.radiusLg),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 20,
                    offset: const Offset(0, -10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total',
                          style: AppTheme.labelMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'NPR ${totalPrice.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.successGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PrimaryButton(
                      text: _selectedPackageIds.length == 1
                          ? 'Select Package'
                          : 'Select ${_selectedPackageIds.length} Packages',
                      onPressed: _selectedPackageIds.isNotEmpty
                          ? () => _proceedToBooking()
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _proceedToBooking() {
    final selected = selectedPackages.toList();
    if (selected.isNotEmpty) {
      // Navigate to booking screen with workshop and packages
      Navigator.pop(context, {
        'workshop': widget.workshop,
        'packages': selected,
      });
    }
  }
}

/// Selection card widget for service packages.
class ServicePackageSelectionCard extends StatelessWidget {
  final ServicePackage package;
  final bool isSelected;
  final VoidCallback onTap;

  const ServicePackageSelectionCard({
    super.key,
    required this.package,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryBlue.withValues(alpha: 0.1)
              : AppTheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(
            color: isSelected
                ? AppTheme.primaryBlue
                : AppTheme.border,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? AppTheme.primaryBlue
                      : AppTheme.border,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Center(
                      child: Icon(
                        Icons.check,
                        color: AppTheme.primaryBlue,
                        size: 16,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    package.title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w600,
                      color: isSelected
                          ? AppTheme.primaryBlue
                          : AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'NPR ${package.price.toStringAsFixed(0)}',
                    style: AppTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
