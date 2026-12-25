import 'package:cloud_firestore/cloud_firestore.dart';

/// User role enumeration supporting Customer, Vehicle Owner, and Workshop.
enum UserRole {
  customer('customer'),
  vehicleOwner('vehicle_owner'),
  workshop('workshop');

  final String value;
  const UserRole(this.value);

  static UserRole fromString(String? raw) {
    if (raw == null) return UserRole.customer;
    final normalized = raw.trim().toLowerCase();
    if (normalized.contains('owner') || normalized.contains('vehicle')) {
      return UserRole.vehicleOwner;
    }
    if (normalized.contains('workshop') || normalized.contains('shop')) {
      return UserRole.workshop;
    }
    return UserRole.customer;
  }
}

/// Data model representing an authenticated AutoMate user profile.
class UserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String? photoUrl;
  final String? bio; // Optional field
  final String? address; // Optional field
  final UserRole role;
  final bool isWorkshopOwner;
  final DateTime? createdAt;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.phone = '',
    this.photoUrl,
    this.bio,
    this.address,
    required this.role,
    this.isWorkshopOwner = false,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'phoneNumber': phone,
      'photoUrl': photoUrl,
      'profilePhotoUrl': photoUrl,
      'bio': bio,
      'address': address,
      'role': role.value,
      'userType': role.value,
      'isWorkshopOwner': role == UserRole.workshop || isWorkshopOwner,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final rawRole = map['role'] ?? map['userType'] ?? 'customer';
    return UserModel(
      uid: id ?? map['uid'] ?? '',
      name: map['name'] ?? map['fullName'] ?? '',
      email: map['email'] ?? '',
      phone: (map['phone'] as String?) ?? (map['phoneNumber'] as String?) ?? '',
      photoUrl: (map['photoUrl'] as String?) ?? (map['profilePhotoUrl'] as String?),
      bio: map['bio'] as String?,
      address: map['address'] as String?,
      role: UserRole.fromString(rawRole.toString()),
      isWorkshopOwner:
          map['isWorkshopOwner'] == true ||
          UserRole.fromString(rawRole.toString()) == UserRole.workshop,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : (map['createdAt'] is DateTime ? map['createdAt'] : null),
    );
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? phone,
    String? photoUrl,
    String? bio,
    String? address,
    UserRole? role,
    bool? isWorkshopOwner,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      bio: bio ?? this.bio,
      address: address ?? this.address,
      role: role ?? this.role,
      isWorkshopOwner: isWorkshopOwner ?? this.isWorkshopOwner,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
