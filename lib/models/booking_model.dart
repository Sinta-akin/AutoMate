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
  final Timestamp startDate;
  final Timestamp endDate;
  final num totalPrice;
  final String status; // 'pending', 'confirmed', 'active', 'completed', 'cancelled'
  final List<StatusHistoryEntry> statusHistory;
  final Timestamp createdAt;
  final Timestamp updatedAt;

  const BookingModel({
    required this.bookingId,
    required this.userId,
    required this.providerId,
    required this.itemId,
    required this.itemTitle,
    this.itemImageUrl,
    required this.bookingType,
    required this.startDate,
    required this.endDate,
    required this.totalPrice,
    required this.status,
    required this.statusHistory,
    required this.createdAt,
    required this.updatedAt,
  });

  factory BookingModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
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
      startDate: data['startDate'] ?? Timestamp.now(),
      endDate: data['endDate'] ?? Timestamp.now(),
      totalPrice: data['totalPrice'] ?? 0,
      status: data['status'] ?? 'pending',
      statusHistory: history,
      createdAt: data['createdAt'] ?? Timestamp.now(),
      updatedAt: data['updatedAt'] ?? Timestamp.now(),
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
      'startDate': startDate,
      'endDate': endDate,
      'totalPrice': totalPrice,
      'status': status,
      'statusHistory': statusHistory.map((e) => e.toMap()).toList(),
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  BookingModel copyWith({
    String? status,
    List<StatusHistoryEntry>? statusHistory,
    Timestamp? updatedAt,
  }) {
    return BookingModel(
      bookingId: bookingId,
      userId: userId,
      providerId: providerId,
      itemId: itemId,
      itemTitle: itemTitle,
      itemImageUrl: itemImageUrl,
      bookingType: bookingType,
      startDate: startDate,
      endDate: endDate,
      totalPrice: totalPrice,
      status: status ?? this.status,
      statusHistory: statusHistory ?? this.statusHistory,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
