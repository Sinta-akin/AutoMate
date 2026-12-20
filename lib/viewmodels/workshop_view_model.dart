import 'package:flutter/material.dart';
import 'package:automate/models/service_request_model.dart';
import 'package:automate/repositories/workshop_repository.dart';

class WorkshopViewModel extends ChangeNotifier {
  final WorkshopRepository _repo = WorkshopRepository();
  final String workshopId;

  WorkshopViewModel({required this.workshopId});

  List<ServiceRequestModel> _requests = [];
  bool _isLoading = false;

  List<ServiceRequestModel> get requests => _requests;
  bool get isLoading => _isLoading;

  void init() {
    _isLoading = true;
    notifyListeners();
    
    _repo.getRequestsStream(workshopId).listen((data) {
      _requests = data;
      _isLoading = false;
      notifyListeners();
    });
  }

  Future<void> acceptRequest(String requestId) async {
    await _repo.updateStatus(requestId, ServiceRequestStatus.accepted);
  }

  Future<void> rejectRequest(String requestId, String reason) async {
    await _repo.updateStatus(requestId, ServiceRequestStatus.rejected, rejectionReason: reason);
  }

  Future<void> updateProgress(String requestId, ServiceRequestStatus status) async {
    await _repo.updateProgress(requestId, status);
  }
}
