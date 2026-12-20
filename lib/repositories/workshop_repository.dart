import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:automate/models/service_request_model.dart';

class WorkshopRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'service_requests';

  // Get requests for a specific workshop
  Stream<List<ServiceRequestModel>> getRequestsStream(String workshopId) {
    return _firestore
        .collection(_collection)
        .where('workshopId', isEqualTo: workshopId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ServiceRequestModel.fromMap(doc.data()))
            .toList());
  }

  // Workshop accepts/rejects a request
  Future<void> updateStatus(String requestId, ServiceRequestStatus status, {String? rejectionReason}) async {
    final Map<String, dynamic> updateData = {'status': status.name};
    if (rejectionReason != null) {
      updateData['rejectionReason'] = rejectionReason;
    }
    
    await _firestore.collection(_collection).doc(requestId).update(updateData);
  }

  // Update service progress status
  Future<void> updateProgress(String requestId, ServiceRequestStatus newStatus) async {
    await _firestore.collection(_collection).doc(requestId).update({
      'status': newStatus.name,
      if (newStatus == ServiceRequestStatus.completed)
        'completedAt': DateTime.now().toIso8601String(),
    });
  }
}
