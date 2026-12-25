import 'package:flutter/material.dart';
import 'package:automate/features/service_marketplace/model/service_request_model.dart';
import 'package:automate/features/ai_chatbot/viewmodel/customer_service_view_model.dart';

class CustomerServiceTrackingScreen extends StatefulWidget {
  final String customerId;
  const CustomerServiceTrackingScreen({super.key, required this.customerId});

  @override
  State<CustomerServiceTrackingScreen> createState() =>
      _CustomerServiceTrackingScreenState();
}

class _CustomerServiceTrackingScreenState
    extends State<CustomerServiceTrackingScreen> {
  late final CustomerServiceViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = CustomerServiceViewModel(customerId: widget.customerId);
    _viewModel.init();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Service Status Tracking')),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          if (_viewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_viewModel.requests.isEmpty) {
            return const Center(child: Text('No service requests found'));
          }

          return ListView.builder(
            itemCount: _viewModel.requests.length,
            itemBuilder: (context, index) {
              final req = _viewModel.requests[index];
              return Card(
                margin: const EdgeInsets.all(8),
                child: ListTile(
                  leading: const Icon(Icons.build, color: Colors.blue),
                  title: Text('${req.serviceType}'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Workshop: ${req.workshopName}'),
                      Text('Vehicle: ${req.vehicleName} (${req.licensePlate})'),
                      Text('Status: ${req.status.label}'),
                      if (req.status == ServiceRequestStatus.completed)
                        const Text(
                          '✓ Service Completed',
                          style: TextStyle(color: Colors.green),
                        ),
                    ],
                  ),
                  trailing: _getStatusChip(req.status),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _getStatusChip(ServiceRequestStatus status) {
    Color color;
    switch (status) {
      case ServiceRequestStatus.pending:
        color = Colors.orange;
        break;
      case ServiceRequestStatus.accepted:
      case ServiceRequestStatus.inProgress:
        color = Colors.blue;
        break;
      case ServiceRequestStatus.readyForPickup:
        color = Colors.green;
        break;
      case ServiceRequestStatus.completed:
        color = Colors.teal;
        break;
      case ServiceRequestStatus.rejected:
      case ServiceRequestStatus.cancelled:
        color = Colors.red;
        break;
    }
    return Chip(
      label: Text(status.label),
      backgroundColor: color.withOpacity(0.2),
    );
  }
}
