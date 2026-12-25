import 'package:cloud_firestore/cloud_firestore.dart';

/// Data model representing a recently viewed vehicle listing (US-M1-15).
class RecentlyViewedVehicle {
  final String id;
  final String title;
  final String category;
  final double pricePerDay;
  final String imageUrl;
  final DateTime viewedAt;

  const RecentlyViewedVehicle({
    required this.id,
    required this.title,
    required this.category,
    required this.pricePerDay,
    required this.imageUrl,
    required this.viewedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'pricePerDay': pricePerDay,
      'imageUrl': imageUrl,
      'viewedAt': Timestamp.fromDate(viewedAt),
    };
  }

  factory RecentlyViewedVehicle.fromMap(Map<String, dynamic> map) {
    return RecentlyViewedVehicle(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      category: map['category'] ?? '',
      pricePerDay: (map['pricePerDay'] as num?)?.toDouble() ?? 0.0,
      imageUrl: map['imageUrl'] ?? '',
      viewedAt: map['viewedAt'] is Timestamp
          ? (map['viewedAt'] as Timestamp).toDate()
          : (map['viewedAt'] is DateTime ? map['viewedAt'] : DateTime.now()),
    );
  }
}
