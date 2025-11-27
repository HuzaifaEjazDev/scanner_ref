import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_doc_scanner/flutter_doc_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sign_docs/services/sqflite_services/database_service.dart';
import '../models/document.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';

class ScannerService {
  final DatabaseService _databaseService = DatabaseService.instance;
  final ImagePicker _picker = ImagePicker();
  final FlutterDocScanner _docScanner = FlutterDocScanner();

  Future<Document> createDocument({
    required String title,
    required String pdfPath,
    required String? thumbnailPath,
    String? tags,
  }) async {
    final document = Document(
      title: title,
      path: pdfPath,
      thumbnailPath: thumbnailPath,
      createdAt: DateTime.now(),
      tags: tags,
    );

    await _databaseService.insertDocument(document);
    return document;
  }

  Future<List<Document>> getLocalDocuments() async {
    return await _databaseService.getAllDocuments();
  }

  Future<bool> deleteDocument(Document document) async {
    if (document.id == null) return false;

    try {
      // Delete from database
      await _databaseService.deleteDocument(document.id!);

      // Delete physical files
      if (document.exists) {
        await document.file.delete();
      }
      if (document.thumbnailPath != null) {
        final thumbnailFile = File(document.thumbnailPath!);
        if (await thumbnailFile.exists()) {
          await thumbnailFile.delete();
        }
      }
      return true;
    } catch (e) {
      debugPrint('Error deleting document: $e');
      return false;
    }
  }

  // Capture image from camera
  Future<File?> captureImage() async {
    final XFile? photo = await _picker.pickImage(source: ImageSource.camera);
    if (photo != null) {
      return File(photo.path);
    }
    return null;
  }

  // Pick image from gallery
  Future<File?> pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      return File(image.path);
    }
    return null;
  }

  // Scan document using flutter_doc_scanner
  Future<List<String>?> scanDocument() async {
    try {
      // Check camera permission
      final status = await Permission.camera.status;
      if (!status.isGranted) {
        final result = await Permission.camera.request();
        if (!result.isGranted) {
          debugPrint('Camera permission denied');
          return null;
        }
      }

      // Get document using flutter_doc_scanner
      final result = await _docScanner.getScanDocuments(page: 100);

      if (result != null) {
        debugPrint('Scanner result: $result');
        debugPrint('Result type: ${result.runtimeType}');

        // Handle the result which can be a List of image paths
        if (result is List) {
          final paths = result.cast<String>();
          debugPrint('Extracted paths: $paths');
          return paths;
        } else if (result is Map) {
          debugPrint('Result is Map: $result');
          // Extract the pdfUri value if it's a Map
          if (result.containsKey('pdfUri')) {
            String uri = result['pdfUri'].toString();
            debugPrint('PDF URI: $uri');
            // If the uri starts with 'file://', remove that prefix
            if (uri.startsWith('file://')) {
              final path = uri.replaceFirst('file://', '');
              debugPrint('Cleaned path: $path');
              return [path];
            }
            return [uri];
          }
          // Check for image paths in the map
          if (result.containsKey('imagePaths')) {
            final imagePaths = result['imagePaths'] as List;
            debugPrint('Image paths from map: $imagePaths');
            return imagePaths.cast<String>();
          }
        } else if (result is String) {
          debugPrint('Result is String: $result');
          return [result];
        }

        debugPrint('Unexpected result format: $result');
        return null;
      }
    } catch (e) {
      debugPrint('Document scanning error: $e');
    }
    return null;
  }

  // Get document from gallery and scan it
  Future<List<String>?> scanDocumentFromGallery() async {
    try {
      // Check photo library permission
      final status = await Permission.photos.status;
      if (!status.isGranted) {
        final result = await Permission.photos.request();
        if (!result.isGranted) {
          debugPrint('Photo library permission denied');
          return null;
        }
      }

      // Get images from flutter_doc_scanner
      final result = await _docScanner.getScannedDocumentAsImages();

      if (result != null && result is List) {
        return result.cast<String>();
      }
    } catch (e) {
      debugPrint('Gallery document scanning error: $e');
    }
    return null;
  }

  // Create PDF from the processed image
  Future<String> createPDF(List<File> images, String title) async {
    final pdf = pw.Document();

    for (var image in images) {
      final Uint8List imageBytes = await image.readAsBytes();
      pdf.addPage(
        pw.Page(
          build: (pw.Context context) {
            return pw.Center(
              child: pw.Image(
                pw.MemoryImage(imageBytes),
                fit: pw.BoxFit.contain,
              ),
            );
          },
        ),
      );
    }

    final output = await getApplicationDocumentsDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final sanitizedTitle = title.replaceAll(RegExp(r'[^\w\s]+'), '_');
    final file = File('${output.path}/${sanitizedTitle}_$timestamp.pdf');

    await file.writeAsBytes(await pdf.save());
    return file.path;
  }

  // Create thumbnail from the first image
  Future<String?> createThumbnail(File image) async {
    try {
      final output = await getApplicationDocumentsDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final thumbnailPath = '${output.path}/thumbnail_$timestamp.jpg';
      await image.copy(thumbnailPath);
      return thumbnailPath;
    } catch (e) {
      debugPrint('Error creating thumbnail: $e');
      return null;
    }
  }

  // Extract preview image from PDF file
  Future<File?> extractImageFromPdf(String pdfPath) async {
    try {
      // For now, we'll just return null since convertPdf is not available
      // This can be implemented later with a different approach
      debugPrint('PDF preview extraction not implemented yet');
      return null;
    } catch (e) {
      debugPrint('Error extracting image from PDF: $e');
    }
    return null;
  }

  // Share document
  Future<void> shareDocument(Document document) async {
    try {
      if (document.exists) {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile(
                document.path,
              )
            ],
            sharePositionOrigin: Rect.fromLTWH(10, 10, 100, 100),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error sharing document: $e');
    }
  }
}
