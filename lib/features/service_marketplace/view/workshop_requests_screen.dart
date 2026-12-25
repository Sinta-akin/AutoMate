import 'package:flutter/material.dart';
import 'package:automate/features/service_marketplace/model/service_request_model.dart';
import 'package:automate/features/service_marketplace/viewmodel/workshop_view_model.dart';

class WorkshopRequestsScreen extends StatefulWidget {
  final String workshopId;
  const WorkshopRequestsScreen({super.key, required this.workshopId});

  @override
  State<WorkshopRequestsScreen> createState() => _WorkshopRequestsScreenState();
}

class _WorkshopRequestsScreenState extends State<WorkshopRequestsScreen> {
  late final WorkshopViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = WorkshopViewModel(workshopId: widget.workshopId);
    _viewModel.init();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Service Requests')),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          if (_viewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_viewModel.requests.isEmpty) {
            return const Center(child: Text('No service requests'));
          }

          return ListView.builder(
            itemCount: _viewModel.requests.length,
            itemBuilder: (context, index) {
              final req = _viewModel.requests[index];
              return Card(
                margin: const EdgeInsets.all(8),
                child: ListTile(
                  title: Text('${req.serviceType} - ${req.vehicleName}'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Customer: ${req.customerName}'),
                      Text('Plate: ${req.licensePlate}'),
                      Text('Status: ${req.status.label}'),
                      if (req.rejectionReason != null)
                        Text(
                          'Reason: ${req.rejectionReason}',
                          style: const TextStyle(color: Colors.red),
                        ),
                    ],
                  ),
                  trailing: _getActionButtons(req),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _getActionButtons(ServiceRequestModel req) {
    if (req.isPending) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton(
            onPressed: () => _viewModel.acceptRequest(req.id),
            child: const Text('Accept'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () => _showRejectDialog(req.id),
            child: const Text('Reject'),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }

  void _showRejectDialog(String id) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Request'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Reason...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              _viewModel.rejectRequest(id, controller.text);
              Navigator.pop(ctx);
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }
}
