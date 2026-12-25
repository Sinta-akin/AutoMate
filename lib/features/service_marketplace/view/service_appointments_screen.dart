import 'package:flutter/material.dart';

import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/core/widgets/common_widgets.dart';
import 'package:automate/features/service_marketplace/constants/service_marketplace_constants.dart';
import 'package:automate/features/service_marketplace/model/service_appointment_model.dart';
import 'package:automate/features/service_marketplace/repository/service_package_repository.dart';

/// Displays historical and upcoming service appointments using their immutable
/// booking-time package snapshots (US-M3-27 C).
class ServiceAppointmentsScreen extends StatelessWidget {
  final String? workshopId;
  final String? workshopName;
  final ServicePackageRepository? packageRepository;

  const ServiceAppointmentsScreen({
    super.key,
    this.workshopId,
    this.workshopName,
    this.packageRepository,
  });

  @override
  Widget build(BuildContext context) {
    final repo = packageRepository ?? FirebaseServicePackageRepository();
    final isWorkshopView = workshopId != null && workshopId!.trim().isNotEmpty;
    final uid = repo.currentUserId;

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      appBar: AppHeader(
        title: isWorkshopView
            ? '${workshopName ?? 'Workshop'} Appointments'
            : 'Service Appointments',
        showBack: true,
      ),
      body: SafeArea(
        child: (!isWorkshopView && (uid == null || uid.isEmpty))
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Please sign in to view your service appointments.',
                    style: AppTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : StreamBuilder<List<ServiceAppointmentModel>>(
                stream: isWorkshopView
                    ? repo.watchWorkshopAppointments(workshopId!)
                    : repo.watchCustomerAppointments(uid!),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.primaryBlue,
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Failed to load appointments: ${snapshot.error}',
                          style: AppTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  final appointments = snapshot.data ?? const [];
                  if (appointments.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.event_note_outlined,
                              size: 48,
                              color: AppTheme.textSecondary,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'No Service Appointments Yet',
                              style: AppTheme.headline2,
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Booked workshop packages will appear here with their locked booking-time pricing.',
                              style: AppTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    itemCount: appointments.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      return _AppointmentSnapshotCard(
                        appointment: appointments[index],
                        showCustomer: isWorkshopView,
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}

class _AppointmentSnapshotCard extends StatelessWidget {
  final ServiceAppointmentModel appointment;
  final bool showCustomer;

  const _AppointmentSnapshotCard({
    required this.appointment,
    required this.showCustomer,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(appointment.status);
    final timeTod = TimeOfDay.fromDateTime(appointment.scheduledAt);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.packageNameSnapshot,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      showCustomer
                          ? 'Customer: ${appointment.customerName}'
                          : appointment.workshopNameSnapshot,
                      style: AppTheme.labelMedium,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                ),
                child: Text(
                  appointment.status.value,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (appointment.packageDescriptionSnapshot.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              appointment.packageDescriptionSnapshot,
              style: AppTheme.bodyMedium,
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(color: AppTheme.border, height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.event_outlined,
                    size: 15,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${ServiceMarketplaceConstants.formatDate(appointment.scheduledAt)} '
                    'at ${ServiceMarketplaceConstants.formatTimeOfDay(timeTod)}',
                    style: AppTheme.labelMedium,
                  ),
                ],
              ),
              Text(
                appointment.formattedPrice,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryBlue,
                ),
              ),
            ],
          ),
          if (appointment.durationSnapshot > 0) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.timer_outlined,
                  size: 14,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(width: 6),
                Text(
                  'Estimated duration: ${appointment.formattedDuration}',
                  style: AppTheme.labelMedium,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Color _statusColor(AppointmentStatus status) {
    switch (status) {
      case AppointmentStatus.pending:
        return AppTheme.accentOrange;
      case AppointmentStatus.accepted:
      case AppointmentStatus.confirmed:
      case AppointmentStatus.completed:
        return AppTheme.successGreen;
      case AppointmentStatus.inProgress:
        return AppTheme.primaryBlue;
      case AppointmentStatus.rejected:
      case AppointmentStatus.cancelled:
        return AppTheme.errorRed;
    }
  }
}
