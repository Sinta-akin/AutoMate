import 'package:cloud_firestore/cloud_firestore.dart';

class KnowledgeDocumentModel {
  final String id;
  final String title;
  final String category; // 'Manual', 'Service Guide', 'FAQ'
  final String source;
  final DateTime uploadDate;
  final String status; // 'Uploaded', 'Processing', 'Ready', 'Failed'
  final String? uploaderId;
  final String originalFilename;
  final String fileType; // 'pdf' or 'txt'
  final int fileSize; // in bytes
  final String? storageRef;
  final String? fileUrl;
  final bool isDemo;

  const KnowledgeDocumentModel({
    required this.id,
    required this.title,
    required this.category,
    required this.source,
    required this.uploadDate,
    required this.status,
    this.uploaderId,
    required this.originalFilename,
    required this.fileType,
    required this.fileSize,
    this.storageRef,
    this.fileUrl,
    this.isDemo = false,
  });

  factory KnowledgeDocumentModel.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return KnowledgeDocumentModel(
      id: (map['id'] as String?) ?? documentId ?? '',
      title: (map['title'] as String?) ?? 'Untitled Document',
      category: (map['category'] as String?) ?? 'Service Guide',
      source: (map['source'] as String?) ?? 'Automotive Knowledge Base',
      uploadDate: (map['uploadDate'] is Timestamp)
          ? (map['uploadDate'] as Timestamp).toDate()
          : DateTime.tryParse(map['uploadDate']?.toString() ?? '') ?? DateTime.now(),
      status: (map['status'] as String?) ?? 'Ready',
      uploaderId: map['uploaderId'] as String?,
      originalFilename: (map['originalFilename'] as String?) ?? 'document.pdf',
      fileType: (map['fileType'] as String?) ?? 'pdf',
      fileSize: (map['fileSize'] as num?)?.toInt() ?? 1024,
      storageRef: map['storageRef'] as String?,
      fileUrl: map['fileUrl'] as String?,
      isDemo: (map['isDemo'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'source': source,
      'uploadDate': Timestamp.fromDate(uploadDate),
      'status': status,
      if (uploaderId != null) 'uploaderId': uploaderId,
      'originalFilename': originalFilename,
      'fileType': fileType,
      'fileSize': fileSize,
      if (storageRef != null) 'storageRef': storageRef,
      if (fileUrl != null) 'fileUrl': fileUrl,
      'isDemo': isDemo,
    };
  }
}
