import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:automate/features/knowledge_base/models/knowledge_document_model.dart';
import 'package:automate/core/constants/upload_config.dart';

class KnowledgeBaseRepository {
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final FirebaseAuth _auth;

  KnowledgeBaseRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance,
        _auth = auth ?? FirebaseAuth.instance;

  static const String collectionName = 'knowledge_documents';

  /// Fetches all knowledge base documents, seeding 5 demo documents if collection is empty (US-M4-05).
  Future<List<KnowledgeDocumentModel>> getDocuments() async {
    final snapshot = await _firestore.collection(collectionName).get();
    
    if (snapshot.docs.isEmpty) {
      await _seedDemoDocuments();
      final freshSnapshot = await _firestore.collection(collectionName).get();
      return freshSnapshot.docs
          .map((doc) => KnowledgeDocumentModel.fromMap(doc.data(), documentId: doc.id))
          .toList();
    }

    return snapshot.docs
        .map((doc) => KnowledgeDocumentModel.fromMap(doc.data(), documentId: doc.id))
        .toList();
  }

  /// Seeds at least 5 automotive reference documents grouped by Manual, Service Guide, and FAQ.
  Future<void> _seedDemoDocuments() async {
    final demoDocs = [
      KnowledgeDocumentModel(
        id: 'demo_doc_01',
        title: 'Toyota Corolla 2022 Owner\'s Manual',
        category: 'Manual',
        source: 'Toyota Motor Corporation',
        uploadDate: DateTime.now().subtract(const Duration(days: 10)),
        status: 'Ready',
        originalFilename: 'toyota_corolla_2022_manual.pdf',
        fileType: 'pdf',
        fileSize: 4500000,
        fileUrl: 'https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf',
        isDemo: true,
      ),
      KnowledgeDocumentModel(
        id: 'demo_doc_02',
        title: 'Hyundai Creta Maintenance & Service Guide',
        category: 'Service Guide',
        source: 'Hyundai Service Directorate',
        uploadDate: DateTime.now().subtract(const Duration(days: 8)),
        status: 'Ready',
        originalFilename: 'hyundai_creta_service_guide.pdf',
        fileType: 'pdf',
        fileSize: 3200000,
        fileUrl: 'https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf',
        isDemo: true,
      ),
      KnowledgeDocumentModel(
        id: 'demo_doc_03',
        title: 'Brake System Inspection & Replacement Guide',
        category: 'Service Guide',
        source: 'Automotive Safety Foundation',
        uploadDate: DateTime.now().subtract(const Duration(days: 6)),
        status: 'Ready',
        originalFilename: 'brake_inspection_guide.pdf',
        fileType: 'pdf',
        fileSize: 1800000,
        fileUrl: 'https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf',
        isDemo: true,
      ),
      KnowledgeDocumentModel(
        id: 'demo_doc_04',
        title: 'Electric Vehicle (EV) Charging & Battery Care FAQ',
        category: 'FAQ',
        source: 'EV Association of Nepal',
        uploadDate: DateTime.now().subtract(const Duration(days: 4)),
        status: 'Ready',
        originalFilename: 'ev_battery_faq.txt',
        fileType: 'txt',
        fileSize: 150000,
        fileUrl: 'https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf',
        isDemo: true,
      ),
      KnowledgeDocumentModel(
        id: 'demo_doc_05',
        title: 'General Vehicle Diagnostics & Error Codes FAQ',
        category: 'FAQ',
        source: 'AutoMate Engineering Team',
        uploadDate: DateTime.now().subtract(const Duration(days: 2)),
        status: 'Ready',
        originalFilename: 'diagnostics_faq.pdf',
        fileType: 'pdf',
        fileSize: 2100000,
        fileUrl: 'https://www.w3.org/WAI/ER/tests/xhtml/testfiles/resources/pdf/dummy.pdf',
        isDemo: true,
      ),
    ];

    final batch = _firestore.batch();
    for (final doc in demoDocs) {
      final ref = _firestore.collection(collectionName).doc(doc.id);
      batch.set(ref, doc.toMap());
    }
    await batch.commit();
  }

  /// Uploads user vehicle manual or service document up to 10 MB (US-M4-06)
  Future<KnowledgeDocumentModel> uploadDocument({
    required File file,
    required String title,
    required String category,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Please sign in to upload documents.');
    }

    final fileSize = await file.length();
    const maxBytes = 10 * 1024 * 1024; // 10 MB limit
    if (fileSize > maxBytes) {
      throw Exception('File size exceeds the 10 MB limit (${UploadConfig.formatBytes(fileSize)}).');
    }

    final filename = file.path.split('/').last.split('\\').last;
    final extension = UploadConfig.getExtension(filename);
    if (!['pdf', 'txt'].contains(extension)) {
      throw Exception('Only PDF and TXT files are accepted.');
    }

    final docId = _firestore.collection(collectionName).doc().id;
    final storagePath = 'knowledge_base/${user.uid}/$docId/$filename';

    // 1. Save initial record with status 'Uploaded'
    final docRef = _firestore.collection(collectionName).doc(docId);
    var docModel = KnowledgeDocumentModel(
      id: docId,
      title: title,
      category: category,
      source: 'User Upload (${user.email ?? user.uid})',
      uploadDate: DateTime.now(),
      status: 'Uploaded',
      uploaderId: user.uid,
      originalFilename: filename,
      fileType: extension,
      fileSize: fileSize,
      storageRef: storagePath,
      isDemo: false,
    );

    await docRef.set(docModel.toMap());

    try {
      // 2. Upload file to Firebase Storage
      final ref = _storage.ref().child(storagePath);
      final uploadTask = await ref.putFile(file);
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      // 3. Update status to 'Processing'
      await docRef.update({'status': 'Processing', 'fileUrl': downloadUrl});

      // Simulate RAG pipeline indexing / text extraction delay
      await Future.delayed(const Duration(seconds: 2));

      // 4. Update status to 'Ready'
      await docRef.update({'status': 'Ready'});

      final updatedSnap = await docRef.get();
      return KnowledgeDocumentModel.fromMap(updatedSnap.data()!, documentId: docRef.id);
    } catch (e) {
      await docRef.update({'status': 'Failed'});
      throw Exception('Failed to upload and process document: $e');
    }
  }
}
