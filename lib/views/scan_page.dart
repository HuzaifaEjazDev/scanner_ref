import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_file_saver/flutter_file_saver.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart' as pdf;
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sign_docs/services/scanner_service.dart';
import 'package:sign_docs/view_models/document_list_view_model.dart';
import 'package:sign_docs/utils/premium_features_guard.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final ScannerService _scannerService = ScannerService();
  bool _isProcessing = false;
  List<File> _scannedImages = [];
  final TextEditingController _titleController = TextEditingController();
  bool _showSaveButton = false;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _scanDocument() async {
    setState(() {
      _isProcessing = true;
    });

    try {
      final scannedPaths = await _scannerService.scanDocument();
      debugPrint('Scanned document paths: $scannedPaths');

      if (scannedPaths != null && scannedPaths.isNotEmpty) {
        // Convert the scanned image paths to File objects and ensure they're accessible
        final imageFiles = await Future.wait(scannedPaths.map((path) async {
          debugPrint('Processing path: $path');
          final file = File(path);
          debugPrint('File exists: ${file.existsSync()}');
          debugPrint('File path: ${file.path}');

          // On Android, sometimes the file path might not be directly accessible
          // Try to copy it to a more accessible location if needed
          if (file.existsSync()) {
            try {
              // Try to read the file to ensure it's accessible
              await file.readAsBytes();
              return file;
            } catch (e) {
              debugPrint('Error reading file directly: $e');
              // Copy to app documents directory
              final appDir = await getApplicationDocumentsDirectory();
              final timestamp =
                  DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
              final newPath =
                  '${appDir.path}/scanned_${timestamp}_${path.split('/').last}';
              final newFile = await file.copy(newPath);
              debugPrint('Copied file to: ${newFile.path}');
              return newFile;
            }
          }
          return file;
        }));

        print('Image files: $imageFiles');

        setState(() {
          _scannedImages.addAll(imageFiles);
          _showSaveButton = true;
        });

        if (_titleController.text.isEmpty) {
          _titleController.text =
              'Document ${DateFormat('yyyy-MM-dd').format(DateTime.now())}';
        }
      } else {
        // Fallback to regular camera if flutter_doc_scanner fails
        debugPrint(
            'flutter_doc_scanner returned no results, trying regular camera');
        final pickedFile = await ImagePicker().pickImage(
          source: ImageSource.camera,
          maxWidth: 2000,
          maxHeight: 2000,
          imageQuality: 90,
        );

        if (pickedFile != null) {
          final file = File(pickedFile.path);
          debugPrint('Picked file path: ${file.path}');
          debugPrint('Picked file exists: ${file.existsSync()}');

          setState(() {
            _scannedImages.add(file);
            _showSaveButton = true;
          });

          if (_titleController.text.isEmpty) {
            _titleController.text =
                'Document ${DateFormat('yyyy-MM-dd').format(DateTime.now())}';
          }
        }
      }
    } catch (e) {
      debugPrint('Error in _scanDocument: $e');
      // Fallback to regular camera
      try {
        final pickedFile = await ImagePicker().pickImage(
          source: ImageSource.camera,
          maxWidth: 2000,
          maxHeight: 2000,
          imageQuality: 90,
        );

        if (pickedFile != null) {
          final file = File(pickedFile.path);
          debugPrint('Fallback picked file path: ${file.path}');

          setState(() {
            _scannedImages.add(file);
            _showSaveButton = true;
          });

          if (_titleController.text.isEmpty) {
            _titleController.text =
                'Document ${DateFormat('yyyy-MM-dd').format(DateTime.now())}';
          }
        }
      } catch (fallbackError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error scanning document: ${e.toString()}'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Future<void> _pickImage() async {
    setState(() {
      _isProcessing = true;
      _showSaveButton = false;
    });

    try {
      final permissionStatus = await Permission.photos.request();

      if (permissionStatus.isDenied && Platform.isIOS) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Photo library access required'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      if (permissionStatus.isPermanentlyDenied) {
        await openAppSettings();
        return;
      }

      final pickedFiles = await ImagePicker().pickMultiImage(
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 90,
      );

      if (pickedFiles != null && pickedFiles.isNotEmpty) {
        final imageFiles = await Future.wait(pickedFiles.map((f) async {
          debugPrint('Processing picked file path: ${f.path}');
          final file = File(f.path);
          debugPrint('Picked file exists: ${file.existsSync()}');
          debugPrint('Picked file path: ${file.path}');

          // Ensure the file is accessible
          if (file.existsSync()) {
            try {
              // Try to read the file to ensure it's accessible
              await file.readAsBytes();
              return file;
            } catch (e) {
              debugPrint('Error reading picked file directly: $e');
              // Copy to app documents directory
              final appDir = await getApplicationDocumentsDirectory();
              final timestamp =
                  DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
              final newPath =
                  '${appDir.path}/picked_${timestamp}_${f.path.split('/').last}';
              final newFile = await file.copy(newPath);
              debugPrint('Copied picked file to: ${newFile.path}');
              return newFile;
            }
          }
          return file;
        }));

        setState(() {
          _scannedImages = imageFiles;
          _showSaveButton = true;
        });

        if (_titleController.text.isEmpty) {
          _titleController.text =
              'Document ${DateFormat('yyyy-MM-dd').format(DateTime.now())}';
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error picking images: ${e.toString()}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Future<void> _saveDocument() async {
    if (_scannedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No scanned pages found'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a title for the document'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      String pdfPath;

      if (_scannedImages.length == 1 &&
          _scannedImages.first.path.endsWith('.pdf')) {
        pdfPath = _scannedImages.first.path;
      } else {
        pdfPath = await _scannerService.createPDF(
            _scannedImages, _titleController.text);
      }

      final File firstFile = _scannedImages.first;
      String? thumbnailPath;

      if (firstFile.path.endsWith('.pdf')) {
        // For PDF files, we'll skip thumbnail creation for now
        thumbnailPath = null;
      } else {
        thumbnailPath = await _scannerService.createThumbnail(firstFile);
      }

      final document = await _scannerService.createDocument(
        title: _titleController.text,
        pdfPath: pdfPath,
        thumbnailPath: thumbnailPath,
      );

      Provider.of<DocumentListViewModel>(context, listen: false)
          .loadDocuments();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Document saved to app successfully!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving document: ${e.toString()}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Widget _buildPdfPreview(bool isDarkMode) {
    if (_scannedImages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.picture_as_pdf,
              size: 80,
              color: isDarkMode ? Colors.grey[600] : Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No pages scanned yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Scan or pick images to create your document',
              style: TextStyle(
                fontSize: 14,
                color: isDarkMode ? Colors.grey[500] : Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDarkMode ? const Color(0xFF333333) : Colors.grey[300]!,
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: FutureBuilder<String>(
          future: _createTemporaryPdf(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Container(
                color: isDarkMode ? const Color(0xFF1A1A1A) : Colors.white,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          const Color(0xFFF24020),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Generating PDF...',
                        style: TextStyle(
                          fontSize: 16,
                          color:
                              isDarkMode ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (snapshot.hasError || !snapshot.hasData) {
              return Container(
                color: isDarkMode ? const Color(0xFF1A1A1A) : Colors.white,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error,
                        size: 60,
                        color: Colors.red[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Unable to load preview',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.red[400],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return SfPdfViewer.file(
              File(snapshot.data!),
              canShowScrollHead: true,
              canShowScrollStatus: true,
              pageLayoutMode: PdfPageLayoutMode.continuous,
            );
          },
        ),
      ),
    );
  }

  Future<String> _createTemporaryPdf() async {
    try {
      // Check if we already have a PDF file
      if (_scannedImages.length == 1 &&
          _scannedImages.first.path.endsWith('.pdf')) {
        debugPrint('Using existing PDF file: ${_scannedImages.first.path}');
        return _scannedImages.first.path;
      }

      // Otherwise create PDF from images
      return await _scannerService.createPDF(_scannedImages, 'preview');
    } catch (e) {
      debugPrint('Error creating temporary PDF: $e');
      rethrow;
    }
  }

  Future<void> _shareDocument() async {
    if (_scannedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No document to share'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      String pdfPath;

      // Check if we already have a PDF file
      if (_scannedImages.length == 1 &&
          _scannedImages.first.path.endsWith('.pdf')) {
        pdfPath = _scannedImages.first.path;
      } else {
        pdfPath = await _scannerService.createPDF(_scannedImages,
            _titleController.text.isEmpty ? 'Document' : _titleController.text);
      }

      await SharePlus.instance.share(ShareParams(
        sharePositionOrigin: Rect.fromLTWH(10, 10, 100, 100),
        files: [XFile(pdfPath)],
      ));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sharing document: ${e.toString()}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _saveToDevice() async {
    if (_scannedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No document to save'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      String pdfPath;

      // Check if we already have a PDF file
      if (_scannedImages.length == 1 &&
          _scannedImages.first.path.endsWith('.pdf')) {
        pdfPath = _scannedImages.first.path;
      } else {
        pdfPath = await _scannerService.createPDF(_scannedImages,
            _titleController.text.isEmpty ? 'Document' : _titleController.text);
      }

      final pdfFile = File(pdfPath);
      final fileBytes = await pdfFile.readAsBytes();
      final fileName = _titleController.text.isEmpty
          ? 'Document.pdf'
          : '${_titleController.text}.pdf';

      await FlutterFileSaver().writeFileAsBytes(
        fileName: fileName,
        bytes: fileBytes,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Document saved to device successfully!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving document: ${e.toString()}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _printDocument() async {
    if (_scannedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No document to print'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    try {
      String pdfPath;

      // Check if we already have a PDF file
      if (_scannedImages.length == 1 &&
          _scannedImages.first.path.endsWith('.pdf')) {
        pdfPath = _scannedImages.first.path;
      } else {
        pdfPath = await _scannerService.createPDF(_scannedImages,
            _titleController.text.isEmpty ? 'Document' : _titleController.text);
      }

      final pdfFile = File(pdfPath);
      final fileBytes = await pdfFile.readAsBytes();

      await Printing.layoutPdf(
        onLayout: (pdf.PdfPageFormat format) async => fileBytes,
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error printing document: ${e.toString()}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF0A0A0A) : Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'Scan Document',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.white,
            fontSize: 22,
          ),
        ),
        backgroundColor:
            isDarkMode ? const Color(0xFF1A1A1A) : const Color(0xFFF24020),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_showSaveButton)
            Container(
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: isDarkMode
                    ? const Color(0xFF2A2A2A)
                    : Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: const Icon(Icons.print, color: Colors.white, size: 20),
                onPressed: _isProcessing
                    ? null
                    : () => PremiumFeaturesGuard.executePremiumAction(
                          context,
                          _printDocument,
                          featureName: 'Print',
                        ),
                tooltip: 'Print Document',
              ),
            ),
        ],
      ),
      body: _isProcessing
          ? _buildLoadingView(isDarkMode)
          : _scannedImages.isEmpty
              ? _buildInitialView(isDarkMode)
              : _buildDocumentPreview(isDarkMode),
    );
  }

  Widget _buildLoadingView(bool isDarkMode) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: isDarkMode ? const Color(0xFF1A1A1A) : Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: isDarkMode ? const Color(0xFF333333) : Colors.grey[300]!,
                width: 1,
              ),
            ),
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(
                const Color(0xFFF24020),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Processing your document...',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: isDarkMode ? Colors.white : Colors.grey[800],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'This may take a moment',
            style: TextStyle(
              fontSize: 16,
              color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInitialView(bool isDarkMode) {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  color: isDarkMode ? const Color(0xFF1A1A1A) : Colors.white,
                  borderRadius: BorderRadius.circular(70),
                  border: Border.all(
                    color: isDarkMode
                        ? const Color(0xFF333333)
                        : Colors.grey[300]!,
                    width: 1,
                  ),
                ),
                child: Icon(
                  Icons.document_scanner,
                  size: 70,
                  color: const Color(0xFFF24020),
                ),
              ),
              const SizedBox(height: 40),
              Text(
                'Ready to Scan',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                  color: isDarkMode ? Colors.white : Colors.grey[800],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Capture documents using your camera or select from your gallery',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 48),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildScanButton(
                    icon: Icons.camera_alt,
                    label: 'Scan',
                    isDarkMode: isDarkMode,
                    onPressed: _scanDocument,
                  ),
                  const SizedBox(width: 32),
                  _buildScanButton(
                    icon: Icons.photo_library,
                    label: 'Gallery',
                    isDarkMode: isDarkMode,
                    onPressed: _pickImage,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScanButton({
    required IconData icon,
    required String label,
    required bool isDarkMode,
    required VoidCallback onPressed,
  }) {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1A1A1A) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFFF24020),
              width: 2,
            ),
          ),
          child: IconButton(
            icon: Icon(
              icon,
              size: 32,
              color: const Color(0xFFF24020),
            ),
            onPressed: onPressed,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: isDarkMode ? Colors.white : Colors.grey[800],
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentPreview(bool isDarkMode) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: _buildPdfPreview(isDarkMode),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1A1A1A) : Colors.white,
            border: Border(
              top: BorderSide(
                color: isDarkMode ? const Color(0xFF333333) : Colors.grey[300]!,
                width: 1,
              ),
            ),
          ),
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: isDarkMode ? const Color(0xFF2A2A2A) : Colors.grey[50],
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDarkMode
                        ? const Color(0xFF333333)
                        : Colors.grey[300]!,
                    width: 1,
                  ),
                ),
                child: TextField(
                  onTapOutside: (_) {
                    FocusScope.of(context).unfocus();
                  },
                  controller: _titleController,
                  style: TextStyle(
                    color: isDarkMode ? Colors.white : Colors.black,
                    fontSize: 16,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Document Title',
                    labelStyle: TextStyle(
                      color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                      fontSize: 16,
                    ),
                    border: InputBorder.none,
                    prefixIcon: Icon(
                      Icons.title,
                      color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                      size: 22,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: isDarkMode
                                ? const Color(0xFF2A2A2A)
                                : Colors.grey[100],
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFF24020),
                              width: 1,
                            ),
                          ),
                          child: TextButton.icon(
                            icon: Icon(
                              Icons.share,
                              color: const Color(0xFFF24020),
                              size: 20,
                            ),
                            label: Text(
                              'Share',
                              style: TextStyle(
                                color: const Color(0xFFF24020),
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: () =>
                                PremiumFeaturesGuard.executePremiumAction(
                              context,
                              _shareDocument,
                              featureName: 'Share',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: isDarkMode
                                ? const Color(0xFF2A2A2A)
                                : Colors.grey[100],
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFFF24020),
                              width: 1,
                            ),
                          ),
                          child: TextButton.icon(
                            icon: Icon(
                              Icons.download,
                              color: const Color(0xFFF24020),
                              size: 20,
                            ),
                            label: Text(
                              'Save to Device',
                              style: TextStyle(
                                color: const Color(0xFFF24020),
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: () =>
                                PremiumFeaturesGuard.executePremiumAction(
                              context,
                              _saveToDevice,
                              featureName: 'Save to Device',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Color(0xFFDC3545),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ElevatedButton.icon(
                      icon:
                          const Icon(Icons.save, color: Colors.white, size: 22),
                      label: const Text(
                        'Save to App',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () =>
                          PremiumFeaturesGuard.executePremiumAction(
                        context,
                        _saveDocument,
                        featureName: 'Save',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
