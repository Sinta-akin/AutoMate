import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SplashRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> determineInitialRoute() async {
    final user = _auth.currentUser;
    if (user == null) {
      return '/landing';
    }

    final doc = await _firestore.collection('users').doc(user.uid).get();
    if (!doc.exists || doc.data() == null) {
      return '/customer-dashboard';
    }

    final data = doc.data()!;
    String role = (data['role'] ?? data['userType'] ?? 'customer').toString().toLowerCase();
    if (data['isWorkshopOwner'] == true) role = 'workshop';

    return _routeForRole(role);
  }

  String _routeForRole(String role) {
    if (role.contains('owner') || role.contains('vehicle')) return '/dashboard';
    if (role.contains('workshop') || role.contains('shop')) return '/workshop-profile';
    return '/customer-dashboard';
  }
}