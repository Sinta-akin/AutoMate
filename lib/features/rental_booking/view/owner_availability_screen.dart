import 'package:flutter/material.dart';
import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/features/vehicle_rental/model/vehicle.dart';
import 'package:automate/features/vehicle_rental/model/vehicle_data.dart';
import 'package:automate/features/vehicle_rental/viewmodel/availability_view_model.dart';
import 'package:automate/features/vehicle_rental/view/availability_calendar.dart';

class OwnerAvailabilityScreen extends StatefulWidget {
  final Vehicle? vehicle;

  const OwnerAvailabilityScreen({super.key, this.vehicle});

  @override
  State<OwnerAvailabilityScreen> createState() =>
      _OwnerAvailabilityScreenState();
}

class _OwnerAvailabilityScreenState extends State<OwnerAvailabilityScreen> {
  late Vehicle _selectedVehicle;
  late final AvailabilityViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _selectedVehicle = widget.vehicle ?? VehicleData.vehicles.first;
    _viewModel = AvailabilityViewModel();
    _viewModel.loadAvailability(_selectedVehicle);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _handleDayTap(DateTime day) async {
    final tapped = DateTime(day.year, day.month, day.day);

    if (_viewModel.bookedDates.contains(tapped)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This date has an active renter booking and cannot be changed.',
          ),
          backgroundColor: AppTheme.surface,
        ),
      );
      return;
    }

    final isCurrentlyBlocked = _viewModel.blockedDates.contains(tapped);
    final success = await _viewModel.toggleDateBlock(
      _selectedVehicle.id,
      tapped,
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 1500),
          backgroundColor: isCurrentlyBlocked
              ? AppTheme.successGreen
              : AppTheme.surface,
          content: Text(
            isCurrentlyBlocked
                ? 'Date unblocked and made available for rental.'
                : 'Date blocked (reserved for personal use / maintenance).',
          ),
        ),
      );
    }
  }

  Widget _legendItem(Color color, String label, {bool isBorder = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: isBorder ? Colors.transparent : color,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: color, width: 1.5),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppTheme.scaffoldBackground,
          appBar: AppBar(
            backgroundColor: AppTheme.surface,
            elevation: 0,
            title: const Text(
              'Vehicle Availability',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
              onPressed: () => Navigator.maybePop(context),
            ),
          ),
          body: _viewModel.isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: AppTheme.primaryBlue),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(AppTheme.spacingMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Vehicle Selector Card
                      Container(
                        padding: const EdgeInsets.all(AppTheme.spacingMd),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusLg,
                          ),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusSm,
                              ),
                              child: Image.asset(
                                _selectedVehicle.imagePaths.first,
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 64,
                                  height: 64,
                                  color: AppTheme.border,
                                  child: const Icon(
                                    Icons.directions_car,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _selectedVehicle.title,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Owner: ${_selectedVehicle.ownerName} • Rs. ${_selectedVehicle.dailyPrice}/day',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Calendar Instruction
                      const Text(
                        'Manage Calendar Availability',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tap any date to block or unblock it. Blocked dates prevent renters from booking your vehicle on those days.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                          height: 1.4,
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Legend
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMd,
                          ),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Wrap(
                          spacing: 16,
                          runSpacing: 8,
                          children: [
                            _legendItem(
                              AppTheme.textPrimary,
                              'Available',
                              isBorder: true,
                            ),
                            _legendItem(AppTheme.errorRed, 'Blocked by You'),
                            _legendItem(AppTheme.primaryBlue, 'Renter Booked'),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Calendar Widget
                      AvailabilityCalendar(
                        unavailable: _viewModel.allUnavailable,
                        start: null,
                        end: null,
                        onDayTap: _handleDayTap,
                      ),

                      const SizedBox(height: 24),

                      // Quick Stats
                      Container(
                        padding: const EdgeInsets.all(AppTheme.spacingMd),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusLg,
                          ),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Days Blocked by Owner',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                Text(
                                  '${_viewModel.blockedDates.length} days',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.errorRed,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Confirmed Renter Bookings',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                Text(
                                  '${_viewModel.bookedDates.length} days',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryBlue,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
