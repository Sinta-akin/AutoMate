import 'package:flutter/material.dart';
import 'package:automate/models/service_request_model.dart';
import 'package:automate/repositories/workshop_repository.dart';

class CustomerServiceViewModel extends ChangeNotifier {
  final WorkshopRepository _repo = WorkshopRepository();
  final String customerId;

  CustomerServiceViewModel({required this.customerId});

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
