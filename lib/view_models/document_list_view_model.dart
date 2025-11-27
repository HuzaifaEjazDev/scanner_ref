import 'package:flutter/material.dart';
import '../models/document.dart';
import '../services/scanner_service.dart';
import '../services/sqflite_services/database_service.dart';

class DocumentListViewModel extends ChangeNotifier {
  final ScannerService _scannerService = ScannerService();
  final DatabaseService _databaseService = DatabaseService.instance;
  List<Document> _documents = [];
  bool _isLoading = false;
  String _searchQuery = '';

  List<Document> get documents => _documents;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;

  Future<void> loadDocuments() async {
    try {
      _isLoading = true;
      _searchQuery = '';
      notifyListeners();

      final allDocuments = await _scannerService.getLocalDocuments();
      // Filter out documents where the PDF file doesn't exist
      _documents = allDocuments.where((doc) => doc.exists).toList();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint('Error loading documents: $e');
    }
  }

  Future<void> searchDocuments(String query) async {
    try {
      _isLoading = true;
      _searchQuery = query;
      notifyListeners();

      final allDocuments = await _scannerService.getLocalDocuments();
      _documents = allDocuments
          .where((doc) =>
              doc.exists &&
              doc.title.toLowerCase().contains(query.toLowerCase()))
          .toList();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      debugPrint('Error searching documents: $e');
    }
  }

  Future<void> addDocument(Document document) async {
    try {
      // Document is already saved to local storage by scanner service
      await loadDocuments();
    } catch (e) {
      debugPrint('Error adding document: $e');
    }
  }

  Future<void> updateDocument(Document document) async {
    try {
      // 1. Update in database
      await _databaseService.updateDocument(document);

      // 2. Update in local state
      final index = _documents.indexWhere((d) => d.id == document.id);
      if (index != -1) {
        _documents[index] = document;
        notifyListeners(); // This triggers UI update
      }

      // 3. Refresh from database to ensure consistency
      await loadDocuments();
    } catch (e) {
      debugPrint('Error updating document: $e');
      rethrow;
    }
  }

  Future<void> deleteDocument(Document document) async {
    try {
      final success = await _scannerService.deleteDocument(document);
      if (success) {
        await loadDocuments();
      }
    } catch (e) {
      debugPrint('Error deleting document: $e');
    }
  }

  Future<void> shareDocument(Document document) async {
    try {
      await _scannerService.shareDocument(document);
    } catch (e) {
      debugPrint('Error sharing document: $e');
    }
  }

  Future<void> renameDocument(Document document, String newTitle) async {
    try {
      // Create updated document with new title
      final updatedDocument = Document(
        id: document.id,
        title: newTitle,
        path: document.path,
        thumbnailPath: document.thumbnailPath,
        createdAt: document.createdAt,
        // updatedAt: DateTime.now(),
      );

      // Update the document
      await updateDocument(updatedDocument);
    } catch (e) {
      debugPrint('Error renaming document: $e');
      rethrow;
    }
  }
}
