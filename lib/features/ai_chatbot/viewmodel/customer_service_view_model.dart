import 'package:flutter/material.dart';
import 'package:automate/features/service_marketplace/model/service_request_model.dart';
import 'package:automate/features/service_marketplace/repository/workshop_repository.dart';

class CustomerServiceViewModel extends ChangeNotifier {
  final WorkshopRepository _repo;
  final String customerId;

  CustomerServiceViewModel({required this.customerId, WorkshopRepository? repo})
    : _repo = repo ?? FirebaseWorkshopRepository();

  List<ServiceRequestModel> _requests = [];
  bool _isLoading = false;

  List<ServiceRequestModel> get requests => _requests;
  bool get isLoading => _isLoading;

  void init() {
    _isLoading = true;
    notifyListeners();

    _repo.getCustomerRequests(customerId).listen((data) {
      _requests = data;
      _isLoading = false;
      notifyListeners();
    });
  }
}
