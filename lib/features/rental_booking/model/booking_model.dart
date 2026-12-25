import 'package:cloud_firestore/cloud_firestore.dart';

class StatusHistoryEntry {
  final String status;
  final Timestamp timestamp;
  final String? note;

  const StatusHistoryEntry({
    required this.status,
    required this.timestamp,
    this.note,
  });

  factory StatusHistoryEntry.fromMap(Map<String, dynamic> map) {
    return StatusHistoryEntry(
      status: map['status'] ?? 'pending',
      timestamp: map['timestamp'] ?? Timestamp.now(),
      note: map['note'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'status': status,
      'timestamp': timestamp,
      if (note != null) 'note': note,
    };
  }
}

class BookingModel {
  final String bookingId;
  final String userId;
  final String providerId;
  final String itemId;
  final String itemTitle;
  final String? itemImageUrl;
  final String bookingType; // 'rental' or 'service'
  final String vehicleId;
  final String vehicleTitle;
  final String renterId;
  final String renterName;
  final String ownerId;
  final String ownerName;
  final num dailyPrice;
  final num totalPrice;
  final String
  status; // 'pending', 'confirmed', 'active', 'completed', 'cancelled'
  final List<StatusHistoryEntry> statusHistory;
  final Timestamp createdAt;
  final Timestamp updatedAt;
  final String? notes;

  const BookingModel({
    required this.bookingId,
    required this.userId,
    required this.providerId,
    required this.itemId,
    required this.itemTitle,
    this.itemImageUrl,
    required this.bookingType,
    required this.vehicleId,
    required this.vehicleTitle,
    required this.renterId,
    required this.renterName,
    required this.ownerId,
    required this.ownerName,
    required this.dailyPrice,
    required this.totalPrice,
    required this.status,
    required this.statusHistory,
    required this.createdAt,
    required this.updatedAt,
    this.notes,
  });

  String get id => bookingId;
  DateTime get startDate => createdAt.toDate();
  DateTime get endDate => updatedAt.toDate();

  factory BookingModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final rawHistory = data['statusHistory'] as List<dynamic>? ?? [];
    final history = rawHistory
        .map((e) => StatusHistoryEntry.fromMap(e as Map<String, dynamic>))
        .toList();

    return BookingModel(
      bookingId: doc.id,
      userId: data['userId'] ?? '',
      providerId: data['providerId'] ?? '',
      itemId: data['itemId'] ?? '',
      itemTitle: data['itemTitle'] ?? 'Untitled Listing',
      itemImageUrl: data['itemImageUrl'],
      bookingType: data['bookingType'] ?? 'rental',
      vehicleId: data['vehicleId'] ?? '',
      vehicleTitle: data['vehicleTitle'] ?? '',
      renterId: data['renterId'] ?? '',
      renterName: data['renterName'] ?? '',
      ownerId: data['ownerId'] ?? '',
      ownerName: data['ownerName'] ?? '',
      dailyPrice: (data['dailyPrice'] ?? 0).toDouble(),
      totalPrice: data['totalPrice'] ?? 0,
      status: data['status'] ?? 'pending',
      statusHistory: history,
      createdAt: data['createdAt'] ?? Timestamp.now(),
      updatedAt: data['updatedAt'] ?? Timestamp.now(),
      notes: data['notes'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'providerId': providerId,
      'itemId': itemId,
      'itemTitle': itemTitle,
      'itemImageUrl': itemImageUrl,
      'bookingType': bookingType,
      'vehicleId': vehicleId,
      'vehicleTitle': vehicleTitle,
      'renterId': renterId,
      'renterName': renterName,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'dailyPrice': dailyPrice,
      'totalPrice': totalPrice,
      'status': status,
      'statusHistory': statusHistory.map((e) => e.toMap()).toList(),
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'notes': notes,
    };
  }

  BookingModel copyWith({
    String? status,
    List<StatusHistoryEntry>? statusHistory,
    Timestamp? updatedAt,
    String? notes,
  }) {
    return BookingModel(
      bookingId: bookingId,
      userId: userId,
      providerId: providerId,
      itemId: itemId,
      itemTitle: itemTitle,
      itemImageUrl: itemImageUrl,
      bookingType: bookingType,
      vehicleId: vehicleId,
      vehicleTitle: vehicleTitle,
      renterId: renterId,
      renterName: renterName,
      ownerId: ownerId,
      ownerName: ownerName,
      dailyPrice: dailyPrice,
      totalPrice: totalPrice,
      status: status ?? this.status,
      statusHistory: statusHistory ?? this.statusHistory,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      notes: notes ?? this.notes,
    );
  }

  int get totalDays =>
      updatedAt.toDate().difference(createdAt.toDate()).inDays + 1;

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
}
