import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:automate/features/ai_chatbot/model/knowledge_document.dart';

class ScoredChunk {
  final String text;
  final String documentName;
  final int pageNumber;
  final double similarity;

  const ScoredChunk({
    required this.text,
    required this.documentName,
    required this.pageNumber,
    required this.similarity,
  });
}

class DocumentVectorStats {
  final int chunkCount;
  final int vectorCount;

  const DocumentVectorStats({
    required this.chunkCount,
    required this.vectorCount,
  });

  bool get isConsistent => chunkCount == vectorCount;
}

/// Repository handling knowledge document upload, PDF/TXT text extraction,
/// chunking, embedding generation using gemini-embedding-001, and Firestore persistence.
class KnowledgeRepository {
  static const String embeddingModelName = 'gemini-embedding-001';
  static const String _envApiKey = String.fromEnvironment('GEMINI_API_KEY');

  final FirebaseFirestore? _firestoreOverride;
  final FirebaseStorage? _storageOverride;
  final String? _authUserIdOverride;
  final Future<List<double>> Function(String text)? _embedTextOverride;

  KnowledgeRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    String? authUserId,
    Future<List<double>> Function(String text)? embedText,
  })  : _firestoreOverride = firestore,
        _storageOverride = storage,
        _authUserIdOverride = authUserId,
        _embedTextOverride = embedText;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  FirebaseStorage get _storage =>
      _storageOverride ?? FirebaseStorage.instance;

  String? get currentUserId =>
      _authUserIdOverride ?? FirebaseAuth.instance.currentUser?.uid;

  /// Uploads a knowledge document (PDF or TXT), extracts text page by page, chunks it, generates embeddings, and stores in Firestore.
  Future<KnowledgeDocument> processAndStoreKnowledgeDocument({
    required String fileName,
    required Uint8List fileBytes,
    required int fileSizeBytes,
  }) async {
    final userId = currentUserId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    // 1. Upload file to Firebase Storage (with graceful fallback if storage is unconfigured)
    String fileUrl = '';
    try {
      final storagePath = 'users/$userId/knowledge_docs/${DateTime.now().millisecondsSinceEpoch}_$fileName';
      final ref = _storage.ref().child(storagePath);
      final uploadTask = ref.putData(
        fileBytes,
        SettableMetadata(contentType: _getContentType(fileName)),
      );
      final snapshot = await uploadTask;
      fileUrl = await snapshot.ref.getDownloadURL();
    } catch (e) {
      // Graceful fallback if Firebase Storage bucket is uninitialized or unavailable
      fileUrl = 'local://knowledge_doc_${DateTime.now().millisecondsSinceEpoch}_$fileName';
    }

    // 2. Extract text page by page
    final ext = fileName.split('.').last.toLowerCase();
    List<MapEntry<int, String>> pageTexts = [];

    if (ext == 'txt') {
      final text = utf8.decode(fileBytes);
      pageTexts.add(MapEntry(1, text));
    } else if (ext == 'pdf') {
      try {
        final PdfDocument document = PdfDocument(inputBytes: fileBytes);
        for (int i = 0; i < document.pages.count; i++) {
          final PdfTextExtractor extractor = PdfTextExtractor(document);
          final String pageText = extractor.extractText(startPageIndex: i, endPageIndex: i);
          if (pageText.trim().isNotEmpty) {
            pageTexts.add(MapEntry(i + 1, pageText));
          }
        }
        document.dispose();
      } catch (e) {
        pageTexts.add(MapEntry(1, ''));
      }
    }

    // 3. Generate embeddings using gemini-embedding-001
    final embeddingModel = _embedTextOverride == null && _envApiKey.isNotEmpty
        ? GenerativeModel(model: embeddingModelName, apiKey: _envApiKey)
        : null;

    final docId = _firestore.collection('users').doc(userId).collection('knowledge_documents').doc().id;
    final now = DateTime.now();

    final knowledgeDoc = KnowledgeDocument(
      id: docId,
      userId: userId,
      fileName: fileName,
      fileUrl: fileUrl,
      fileSizeBytes: fileSizeBytes,
      uploadedAt: now,
    );

    WriteBatch batch = _firestore.batch();
    final docRef = _firestore
        .collection('users')
        .doc(userId)
        .collection('knowledge_documents')
        .doc(docId);

    batch.set(docRef, knowledgeDoc.toMap());

    int opCount = 1;
    int chunkGlobalIndex = 0;

    for (final pageEntry in pageTexts) {
      final pageNum = pageEntry.key;
      final pageText = pageEntry.value;
      final chunks = _chunkText(pageText);

      for (int i = 0; i < chunks.length; i++) {
        final chunkText = chunks[i];
        final embedding = await _generateEmbedding(
          chunkText,
          model: embeddingModel,
        );

        final chunkId = docRef.collection('chunks').doc().id;
        final chunk = DocumentChunk(
          id: chunkId,
          documentId: docId,
          chunkIndex: chunkGlobalIndex++,
          text: chunkText,
          embedding: embedding,
          documentName: fileName,
          pageNumber: pageNum,
        );

        final chunkRef = docRef.collection('chunks').doc(chunkId);
        batch.set(chunkRef, chunk.toMap());
        opCount++;

        if (opCount >= 400) {
          await batch.commit();
          batch = _firestore.batch();
          opCount = 0;
        }
      }
    }

    if (opCount > 0) {
      await batch.commit();
    }

    return knowledgeDoc;
  }

  Future<List<double>> _generateEmbedding(
    String text, {
    GenerativeModel? model,
  }) async {
    if (_embedTextOverride != null) {
      return await _embedTextOverride(text);
    }
    if (_envApiKey.isEmpty) return const [];
    try {
      final activeModel =
          model ?? GenerativeModel(model: embeddingModelName, apiKey: _envApiKey);
      final result = await activeModel.embedContent(Content.text(text));
      return result.embedding.values;
    } catch (_) {
      return const [];
    }
  }

  /// Exposes text chunking for verification and testing.
  List<String> chunkText(String text, {int chunkSize = 500, int overlap = 100}) =>
      _chunkText(text, chunkSize: chunkSize, overlap: overlap);

  String _getContentType(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    if (ext == 'pdf') return 'application/pdf';
    if (ext == 'txt') return 'text/plain';
    return 'application/octet-stream';
  }

  List<String> _chunkText(String text, {int chunkSize = 500, int overlap = 100}) {
    final cleaned = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.isEmpty) return [];

    final List<String> chunks = [];
    int start = 0;
    while (start < cleaned.length) {
      int end = start + chunkSize;
      if (end > cleaned.length) {
        end = cleaned.length;
      } else {
        int lastSpace = cleaned.lastIndexOf(' ', end);
        if (lastSpace > start + (chunkSize ~/ 2)) {
          end = lastSpace + 1;
        }
      }
      chunks.add(cleaned.substring(start, end).trim());
      start = end - overlap;
      if (start < 0) start = 0;
      if (end == cleaned.length) break;
    }
    return chunks.where((c) => c.isNotEmpty).toList();
  }

  /// Computes cosine similarity between two embedding vectors.
  double cosineSimilarity(List<double> v1, List<double> v2) {
    if (v1.isEmpty || v2.isEmpty || v1.length != v2.length) return 0.0;
    double dotProduct = 0.0;
    double normA = 0.0;
    double normB = 0.0;
    for (int i = 0; i < v1.length; i++) {
      dotProduct += v1[i] * v2[i];
      normA += v1[i] * v1[i];
      normB += v2[i] * v2[i];
    }
    if (normA == 0.0 || normB == 0.0) return 0.0;
    return dotProduct / (sqrt(normA) * sqrt(normB));
  }

  /// Ranks [chunks] against [queryEmbedding] by cosine similarity, returning up to [topK]
  /// chunks that meet [minSimilarity].
  List<ScoredChunk> rankChunks(
    List<double> queryEmbedding,
    List<DocumentChunk> chunks, {
    int topK = 4,
    double minSimilarity = 0.2,
  }) {
    if (queryEmbedding.isEmpty || chunks.isEmpty || topK <= 0) return const [];

    final List<ScoredChunk> scoredChunks = [];
    for (final chunk in chunks) {
      if (chunk.text.isEmpty || chunk.embedding.isEmpty) continue;
      final similarity = cosineSimilarity(queryEmbedding, chunk.embedding);
      if (similarity >= minSimilarity) {
        scoredChunks.add(ScoredChunk(
          text: chunk.text,
          documentName:
              chunk.documentName.isNotEmpty ? chunk.documentName : 'document.pdf',
          pageNumber: chunk.pageNumber,
          similarity: similarity,
        ));
      }
    }

    scoredChunks.sort((a, b) => b.similarity.compareTo(a.similarity));
    return scoredChunks.take(topK).toList();
  }

  /// Retrieves top relevant chunks with metadata for RAG.
  Future<List<ScoredChunk>> retrieveRelevantChunks(
    String query, {
    int topK = 4,
    double minSimilarity = 0.2,
  }) async {
    final userId = currentUserId;
    if (userId == null) return [];

    try {
      final queryEmbedding = await _generateEmbedding(query);
      if (queryEmbedding.isEmpty) return [];

      final docsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('knowledge_documents')
          .get();

      final List<DocumentChunk> allChunks = [];
      for (final docDoc in docsSnapshot.docs) {
        final chunksSnapshot = await docDoc.reference.collection('chunks').get();
        for (final chunkDoc in chunksSnapshot.docs) {
          allChunks.add(
            DocumentChunk.fromMap(chunkDoc.data(), documentId: chunkDoc.id),
          );
        }
      }

      return rankChunks(
        queryEmbedding,
        allChunks,
        topK: topK,
        minSimilarity: minSimilarity,
      );
    } catch (e) {
      return [];
    }
  }

  /// Returns stored chunk and non-empty vector counts for a persisted document.
  Future<DocumentVectorStats> getDocumentVectorStats(String documentId) async {
    final userId = currentUserId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final chunksSnapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('knowledge_documents')
        .doc(documentId)
        .collection('chunks')
        .get();

    int vectorCount = 0;
    for (final chunkDoc in chunksSnapshot.docs) {
      final chunk = DocumentChunk.fromMap(chunkDoc.data(), documentId: chunkDoc.id);
      if (chunk.embedding.isNotEmpty) {
        vectorCount++;
      }
    }

    return DocumentVectorStats(
      chunkCount: chunksSnapshot.docs.length,
      vectorCount: vectorCount,
    );
  }

  /// Retrieves top relevant text chunks for a user query using client-side vector embedding similarity search.
  Future<List<String>> retrieveRelevantContext(
    String query, {
    int topK = 4,
    double minSimilarity = 0.2,
  }) async {
    final chunks = await retrieveRelevantChunks(query, topK: topK, minSimilarity: minSimilarity);
    return chunks.map((c) => c.text).toList();
  }

  /// Fetches all knowledge documents for the current user.
  Future<List<KnowledgeDocument>> getKnowledgeDocuments() async {
    final userId = currentUserId;
    if (userId == null) return [];

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('knowledge_documents')
          .orderBy('uploadedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => KnowledgeDocument.fromMap(doc.data(), documentId: doc.id))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Deletes a knowledge document, its chunks subcollection, and its Firebase Storage file.
  Future<void> deleteKnowledgeDocument(String documentId, String fileUrl) async {
    final userId = currentUserId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    try {
      final docRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('knowledge_documents')
          .doc(documentId);

      final chunksSnapshot = await docRef.collection('chunks').get();
      WriteBatch batch = _firestore.batch();
      int opCount = 0;

      for (final chunkDoc in chunksSnapshot.docs) {
        batch.delete(chunkDoc.reference);
        opCount++;
        if (opCount >= 400) {
          await batch.commit();
          batch = _firestore.batch();
          opCount = 0;
        }
      }

      batch.delete(docRef);
      opCount++;

      if (opCount > 0) {
        await batch.commit();
      }

      if (fileUrl.isNotEmpty) {
        try {
          final ref = _storage.refFromURL(fileUrl);
          await ref.delete();
        } catch (e) {
          // Ignore storage delete errors if file already deleted
        }
      }
    } catch (e) {
      throw Exception('Failed to delete knowledge document: $e');
    }
  }
}
