import 'package:cloud_firestore/cloud_firestore.dart';

/// Model representing a vehicle interaction event (e.g., view, click) for recommendation learning (US-M5-02).
class VehicleInteractionModel {
  final String userId;
  final String vehicleId;
  final String eventType;
  final DateTime? timestamp;

  const VehicleInteractionModel({
    required this.userId,
    required this.vehicleId,
    required this.eventType,
    this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'vehicleId': vehicleId,
      'eventType': eventType,
      'timestamp': timestamp != null ? Timestamp.fromDate(timestamp!) : FieldValue.serverTimestamp(),
    };
  }

  factory VehicleInteractionModel.fromMap(Map<String, dynamic> map) {
    DateTime? parsedTimestamp;
    final ts = map['timestamp'];
    if (ts is Timestamp) {
      parsedTimestamp = ts.toDate();
    } else if (ts is DateTime) {
      parsedTimestamp = ts;
    }

    return VehicleInteractionModel(
      userId: map['userId'] ?? '',
      vehicleId: map['vehicleId'] ?? '',
      eventType: map['eventType'] ?? 'view',
      timestamp: parsedTimestamp,
    );
  }
}
