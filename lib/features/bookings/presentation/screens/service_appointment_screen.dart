import 'package:automate/features/rental_booking/model/rental_vehicle_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:automate/core/theme/app_theme.dart';
import 'package:automate/core/widgets/common_widgets.dart';
import 'package:automate/features/bookings/state/service_appointment_viewmodel.dart';
import 'package:automate/features/rental_booking/constants/rental_booking_constants.dart';

class ServiceAppointmentScreen extends ConsumerStatefulWidget {
  final String workshopId;
  final String workshopName;
  final String packageId;
  final String packageName;
  final double packagePrice;
  final int durationMinutes;

  const ServiceAppointmentScreen({
    super.key,
    required this.workshopId,
    required this.workshopName,
    required this.packageId,
    required this.packageName,
    required this.packagePrice,
    this.durationMinutes = 60,
  });

  @override
  ConsumerState<ServiceAppointmentScreen> createState() =>
      _ServiceAppointmentScreenState();
}

class _ServiceAppointmentScreenState
    extends ConsumerState<ServiceAppointmentScreen> {
  late final ServiceAppointmentViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = ServiceAppointmentViewModel(
      workshopId: widget.workshopId,
      workshopName: widget.workshopName,
      packageId: widget.packageId,
      packageName: widget.packageName,
      packagePrice: widget.packagePrice,
      durationMinutes: widget.durationMinutes,
    );
    _viewModel.addListener(_onViewModelChanged);
  }

  @override
  void dispose() {
    _viewModel.removeListener(_onViewModelChanged);
    _viewModel.dispose();
    super.dispose();
  }

  void _onViewModelChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now.add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) {
      _viewModel.selectDate(picked);
    }
  }

  Future<void> _submit() async {
    final success = await _viewModel.submitAppointment();
    if (!mounted) return;

    if (success) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.surface,
          title: const Text('Appointment Confirmed',
              style: TextStyle(color: AppTheme.textPrimary)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your service appointment has been submitted successfully with status Pending.',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 12),
              Text('Workshop: ${widget.workshopName}',
                  style: const TextStyle(color: AppTheme.textPrimary)),
              Text('Package: ${widget.packageName}',
                  style: const TextStyle(color: AppTheme.textPrimary)),
              Text('Price: ${RentalBookingConstants.formatPrice(widget.packagePrice)}',
                  style: const TextStyle(color: AppTheme.textPrimary)),
              Text(
                'Date: ${_viewModel.selectedDate != null ? RentalBookingConstants.formatDate(_viewModel.selectedDate!) : ''}',
                style: const TextStyle(color: AppTheme.textPrimary),
              ),
              Text('Time: ${_viewModel.selectedTimeSlot}',
                  style: const TextStyle(color: AppTheme.textPrimary)),
            ],
          ),
          actions: [
            PrimaryButton(
              text: 'View Bookings',
              onPressed: () {
                Navigator.pop(ctx); // close dialog
                Navigator.pop(context, true); // return to previous screen
              },
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: const AppHeader(title: 'Book Service Appointment', showBack: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Workshop & Package Header Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.workshopName,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.packageName,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        RentalBookingConstants.formatPrice(widget.packagePrice),
                        style: const TextStyle(
                          color: AppTheme.accentOrange,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Duration: ${widget.durationMinutes} mins',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Vehicle Selection
            const Text(
              'Select Your Vehicle',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            _viewModel.userVehicles.isEmpty
                ? const Text('No vehicles registered. Please add a vehicle first.',
                    style: TextStyle(color: AppTheme.errorRed))
                : DropdownButtonFormField<RentalVehicleModel>(
                    value: _viewModel.selectedVehicle,
                    dropdownColor: AppTheme.surface,
                    style: const TextStyle(color: AppTheme.textPrimary),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppTheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        borderSide: const BorderSide(color: AppTheme.border),
                      ),
                    ),
                    items: _viewModel.userVehicles.map((vehicle) {
                      return DropdownMenuItem(
                        value: vehicle,
                        child: Text('${vehicle.brand} ${vehicle.model} (${vehicle.plateNumber ?? vehicle.location})'),
                      );
                    }).toList(),
                    onChanged: (v) {
                      if (v != null) _viewModel.selectVehicle(v);
                    },
                  ),
            const SizedBox(height: 24),

            // US-M3-07: Select Appointment Date
            const Text(
              'Select Appointment Date',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _viewModel.selectedDate != null
                          ? RentalBookingConstants.formatDate(_viewModel.selectedDate!)
                          : 'Choose a future date...',
                      style: TextStyle(
                        color: _viewModel.selectedDate != null
                            ? AppTheme.textPrimary
                            : AppTheme.textSecondary,
                        fontSize: 15,
                      ),
                    ),
                    const Icon(Icons.calendar_today, color: AppTheme.primaryBlue),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // US-M3-08: Select Appointment Time Slot
            const Text(
              'Select Time Slot',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            if (_viewModel.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_viewModel.selectedDate == null)
              const Text(
                'Please select a date first to view available time slots.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              )
            else if (_viewModel.availableTimeSlots.isEmpty)
              const Text(
                'No available time slots for this date. Please choose another date.',
                style: TextStyle(color: AppTheme.errorRed, fontSize: 13),
              )
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _viewModel.availableTimeSlots.map((slot) {
                  final isSelected = _viewModel.selectedTimeSlot == slot;
                  return ChoiceChip(
                    label: Text(slot),
                    selected: isSelected,
                    selectedColor: AppTheme.primaryBlue,
                    backgroundColor: AppTheme.surface,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppTheme.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => _viewModel.selectTimeSlot(slot),
                  );
                }).toList(),
              ),

            const SizedBox(height: 32),

            // Error message display
            if (_viewModel.errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.errorRed.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _viewModel.errorMessage!,
                  style: const TextStyle(color: AppTheme.errorRed, fontSize: 14),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // US-M3-09: Submit Service Appointment Button
            PrimaryButton(
              text: 'Confirm & Submit Appointment',
              onPressed: _viewModel.canSubmit ? _submit : null,
              isLoading: _viewModel.isSubmitting,
              icon: Icons.check_circle_outline,
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
