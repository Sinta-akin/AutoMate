import 'package:cloud_firestore/cloud_firestore.dart';

/// Model representing an uploaded knowledge document for RAG.
class KnowledgeDocument {
  final String id;
  final String userId;
  final String fileName;
  final String fileUrl;
  final int fileSizeBytes;
  final DateTime uploadedAt;

  const KnowledgeDocument({
    required this.id,
    required this.userId,
    required this.fileName,
    required this.fileUrl,
    required this.fileSizeBytes,
    required this.uploadedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'fileSizeBytes': fileSizeBytes,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
    };
  }

  factory KnowledgeDocument.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return KnowledgeDocument(
      id: (map['id'] as String?) ?? documentId ?? '',
      userId: (map['userId'] as String?) ?? '',
      fileName: (map['fileName'] as String?) ?? '',
      fileUrl: (map['fileUrl'] as String?) ?? '',
      fileSizeBytes: (map['fileSizeBytes'] as num?)?.toInt() ?? 0,
      uploadedAt: _parseDate(map['uploadedAt']),
    );
  }

  static DateTime _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.now();
  }
}

/// Model representing a semantic chunk and its vector embedding.
class DocumentChunk {
  final String id;
  final String documentId;
  final int chunkIndex;
  final String text;
  final List<double> embedding;
  final String documentName;
  final int pageNumber;

  const DocumentChunk({
    required this.id,
    required this.documentId,
    required this.chunkIndex,
    required this.text,
    required this.embedding,
    this.documentName = '',
    this.pageNumber = 1,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'documentId': documentId,
      'chunkIndex': chunkIndex,
      'text': text,
      'embedding': embedding,
      'documentName': documentName,
      'pageNumber': pageNumber,
    };
  }

  factory DocumentChunk.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return DocumentChunk(
      id: (map['id'] as String?) ?? documentId ?? '',
      documentId: (map['documentId'] as String?) ?? '',
      chunkIndex: (map['chunkIndex'] as num?)?.toInt() ?? 0,
      text: (map['text'] as String?) ?? '',
      embedding: (map['embedding'] as List<dynamic>?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          [],
      documentName: (map['documentName'] as String?) ?? '',
      pageNumber: (map['pageNumber'] as num?)?.toInt() ?? 1,
    );
  }
}
