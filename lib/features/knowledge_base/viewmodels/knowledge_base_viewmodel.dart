import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:automate/features/knowledge_base/models/knowledge_document_model.dart';
import 'package:automate/features/knowledge_base/repositories/knowledge_base_repository.dart';

class KnowledgeBaseViewModel extends ChangeNotifier {
  final KnowledgeBaseRepository _repository;

  List<KnowledgeDocumentModel> _documents = [];
  bool _isLoading = false;
  bool _isUploading = false;
  String? _errorMessage;
  String? _successMessage;
  String _selectedCategoryFilter = 'All';

  KnowledgeBaseViewModel({KnowledgeBaseRepository? repository})
      : _repository = repository ?? KnowledgeBaseRepository() {
    loadDocuments();
  }

  List<KnowledgeDocumentModel> get documents {
    if (_selectedCategoryFilter == 'All') return _documents;
    return _documents.where((d) => d.category == _selectedCategoryFilter).toList();
  }

  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  String get selectedCategoryFilter => _selectedCategoryFilter;

  void setCategoryFilter(String category) {
    _selectedCategoryFilter = category;
    notifyListeners();
  }

  Future<void> loadDocuments() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _documents = await _repository.getDocuments();
    } catch (e) {
      _errorMessage = 'Failed to load knowledge base: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> uploadManualOrServiceDocument({
    required String title,
    required String category,
  }) async {
    _isUploading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      // Pick file using file_picker (PDF or TXT)
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'txt'],
      );

      if (result == null || result.files.single.path == null) {
        _isUploading = false;
        notifyListeners();
        return false;
      }

      final file = File(result.files.single.path!);
      final newDoc = await _repository.uploadDocument(
        file: file,
        title: title,
        category: category,
      );

      _documents.insert(0, newDoc);
      _successMessage = 'Document uploaded and indexed successfully into RAG pipeline!';
      _isUploading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isUploading = false;
      notifyListeners();
      return false;
    }
  }
}
