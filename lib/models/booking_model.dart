class BookingModel {
  final String id;
  final String vehicleId;
  final String vehicleTitle;
  final String renterId;
  final String renterName;
  final String ownerId;
  final String ownerName;
  final DateTime startDate;
  final DateTime endDate;
  final int dailyPrice;
  final int totalPrice;
  final String status; // 'pending', 'approved', 'rejected', 'completed', 'cancelled'
  final DateTime createdAt;
  final String? notes;

  BookingModel({
    required this.id,
    required this.vehicleId,
    required this.vehicleTitle,
    required this.renterId,
    required this.renterName,
    required this.ownerId,
    required this.ownerName,
    required this.startDate,
    required this.endDate,
    required this.dailyPrice,
    required this.totalPrice,
    required this.status,
    required this.createdAt,
    this.notes,
  });

  int get totalDays {
    return endDate.difference(startDate).inDays + 1;
  }

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'vehicleId': vehicleId,
      'vehicleTitle': vehicleTitle,
      'renterId': renterId,
      'renterName': renterName,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'dailyPrice': dailyPrice,
      'totalPrice': totalPrice,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'notes': notes,
    };
  }

  factory BookingModel.fromMap(Map<String, dynamic> map) {
    return BookingModel(
      id: map['id'] as String? ?? '',
      vehicleId: map['vehicleId'] as String? ?? '',
      vehicleTitle: map['vehicleTitle'] as String? ?? '',
      renterId: map['renterId'] as String? ?? '',
      renterName: map['renterName'] as String? ?? '',
      ownerId: map['ownerId'] as String? ?? '',
      ownerName: map['ownerName'] as String? ?? '',
      startDate: map['startDate'] != null
          ? DateTime.parse(map['startDate'] as String)
          : DateTime.now(),
      endDate: map['endDate'] != null
          ? DateTime.parse(map['endDate'] as String)
          : DateTime.now(),
      dailyPrice: (map['dailyPrice'] as num?)?.toInt() ?? 0,
      totalPrice: (map['totalPrice'] as num?)?.toInt() ?? 0,
      status: map['status'] as String? ?? 'pending',
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'] as String)
          : DateTime.now(),
      notes: map['notes'] as String?,
    );
  }

  BookingModel copyWith({
    String? id,
    String? vehicleId,
    String? vehicleTitle,
    String? renterId,
    String? renterName,
    String? ownerId,
    String? ownerName,
    DateTime? startDate,
    DateTime? endDate,
    int? dailyPrice,
    int? totalPrice,
    String? status,
    DateTime? createdAt,
    String? notes,
  }) {
    return BookingModel(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      vehicleTitle: vehicleTitle ?? this.vehicleTitle,
      renterId: renterId ?? this.renterId,
      renterName: renterName ?? this.renterName,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      dailyPrice: dailyPrice ?? this.dailyPrice,
      totalPrice: totalPrice ?? this.totalPrice,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      notes: notes ?? this.notes,
    );
  }
}
