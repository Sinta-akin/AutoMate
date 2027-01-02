import 'package:flutter/material.dart';
import 'package:automate/features/vehicle_rental/model/maintenance_record_model.dart';
import 'package:automate/features/vehicle_rental/repository/maintenance_repository.dart';

class MaintenanceViewModel extends ChangeNotifier {
  final MaintenanceRepository _repo = MaintenanceRepository();
  bool _isLoading = false;
  List<MaintenanceRecordModel> _records = [];

  bool get isLoading => _isLoading;
  List<MaintenanceRecordModel> get records => _records;

  Future<void> loadRecords(String vehicleId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _records = await _repo.getRecords(vehicleId);
    } catch (e) {
      debugPrint("Error loading records: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addRecord(MaintenanceRecordModel record) async {
    await _repo.addRecord(record);
    await loadRecords(record.vehicleId);
  }
}
