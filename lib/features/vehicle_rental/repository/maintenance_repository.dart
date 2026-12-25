import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:automate/features/vehicle_rental/model/maintenance_record_model.dart';

class MaintenanceRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'maintenance_records';

  Future<void> addRecord(MaintenanceRecordModel record) async {
    await _firestore.collection(_collection).add(record.toMap());
  }

  Future<List<MaintenanceRecordModel>> getRecords(String vehicleId) async {
    final snapshot = await _firestore
        .collection(_collection)
        .where('vehicleId', isEqualTo: vehicleId)
        .orderBy('date', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => MaintenanceRecordModel.fromMap(doc.data()))
        .toList();
  }
}
