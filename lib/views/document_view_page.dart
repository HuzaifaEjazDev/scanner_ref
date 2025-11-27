import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sign_docs/models/document.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:flutter_file_saver/flutter_file_saver.dart';
import 'package:printing/printing.dart';
import 'package:sign_docs/utils/premium_features_guard.dart';

class DocumentViewPage extends StatefulWidget {
  final Document document;

  const DocumentViewPage({super.key, required this.document});

  @override
  State<DocumentViewPage> createState() => _DocumentViewPageState();
}

class _DocumentViewPageState extends State<DocumentViewPage>
    with SingleTickerProviderStateMixin {
  late File _file;
  bool _fileExists = false;
  bool _isLoading = true;
  bool _pdfLoadFailed = false;
  String? _errorMessage;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _initializeFile();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _initializeFile() async {
    _file = File(widget.document.path);
    final exists = await _file.exists();
    setState(() {
      _fileExists = exists;
      _isLoading = false;
    });
    if (exists) {
      _animationController.forward();
    }
  }

  Future<void> _shareDocument() async {
    try {
      if (_fileExists) {
        await SharePlus.instance.share(
          ShareParams(
            sharePositionOrigin: Rect.fromLTWH(10, 10, 100, 100),
            files: [XFile(widget.document.path)],
          ),
        );
      } else {
        _showSnackBar('File not available for sharing', isError: true);
      }
    } catch (e) {
      _showSnackBar('Error sharing file: ${e.toString()}', isError: true);
    }
  }

  Future<void> _saveToDevice() async {
    try {
      if (!_fileExists) {
        _showSnackBar('File not available for saving', isError: true);
        return;
      }

      final fileBytes = await _file.readAsBytes();
      final fileName = widget.document.title;

      await FlutterFileSaver().writeFileAsBytes(
        fileName: fileName,
        bytes: fileBytes,
      );

      _showSnackBar('File saved to device successfully!');
    } catch (e) {
      _showSnackBar('Error saving file: ${e.toString()}', isError: true);
    }
  }

  Future<void> _printDocument() async {
    try {
      if (!_fileExists) {
        _showSnackBar('File not available for printing', isError: true);
        return;
      }

      final fileBytes = await _file.readAsBytes();

      // If it's a PDF, print directly
      if (widget.document.path.toLowerCase().endsWith('.pdf')) {
        await Printing.layoutPdf(
          onLayout: (format) async => fileBytes,
        );
      } else {
        // For images, we could create a simple PDF or use Printing.layoutPdf with image
        await Printing.layoutPdf(
          onLayout: (format) async {
            // Create a simple PDF with the image
            final pdf = await Printing.convertHtml(
              format: format,
              html: '''
              <html>
                <body style="margin: 0; padding: 20px; text-align: center;">
                  <h2>${widget.document.title}</h2>
                  <img src="data:image/png;base64,${base64Encode(fileBytes)}" style="max-width: 100%; height: auto;" />
                </body>
              </html>
              ''',
            );
            return pdf;
          },
        );
      }

      // _showSnackBar('Print dialog opened successfully!');
    } catch (e) {
      _showSnackBar('Error printing document: ${e.toString()}', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle,
              // color: Colors.white,
            ),
            const SizedBox(width: 8),
            Text(message),
          ],
        ),
        backgroundColor: isError ? Colors.red[600] : Colors.green[600],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  Widget _buildPdfViewer() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SfPdfViewer.file(
          _file,
          canShowScrollHead: true,
          canShowScrollStatus: true,
          pageLayoutMode: PdfPageLayoutMode.continuous,
        ),
      ),
    );
  }

  Widget _buildImageView() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: InteractiveViewer(
            panEnabled: true,
            minScale: 0.5,
            maxScale: 4.0,
            child: Image.file(_file),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorView(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 24),
            Text(
              'Document Error',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              widget.document.path,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.print),
                  label: const Text('Print'),
                  onPressed: () => PremiumFeaturesGuard.executePremiumAction(
                    context,
                    _printDocument,
                    featureName: 'Print',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        Theme.of(context).colorScheme.errorContainer,
                    foregroundColor:
                        Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  icon: const Icon(Icons.download),
                  label: const Text('Save to Device'),
                  onPressed: () => PremiumFeaturesGuard.executePremiumAction(
                    context,
                    _saveToDevice,
                    featureName: 'Save to Device',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        Theme.of(context).colorScheme.errorContainer,
                    foregroundColor:
                        Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  icon: const Icon(Icons.share),
                  label: const Text('Try Sharing'),
                  onPressed: () => PremiumFeaturesGuard.executePremiumAction(
                    context,
                    _shareDocument,
                    featureName: 'Share',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        Theme.of(context).colorScheme.errorContainer,
                    foregroundColor:
                        Theme.of(context).colorScheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            strokeWidth: 2,
          ),
          const SizedBox(height: 16),
          Text(
            'Loading document...',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.document.title),
          backgroundColor: Color(0xFFF24020),
        ),
        body: _buildLoadingView(),
      );
    }

    if (!_fileExists) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.document.title),
          backgroundColor: Color(0xFFF24020),
        ),
        body: _buildErrorView('Document file not found'),
      );
    }

    if (_pdfLoadFailed) {
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.document.title),
          backgroundColor: Color(0xFFF24020),
        ),
        body: _buildErrorView(_errorMessage ?? 'Failed to load document'),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.document.title),
        backgroundColor: Color(0xFFF24020),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: () => PremiumFeaturesGuard.executePremiumAction(
              context,
              _printDocument,
              featureName: 'Print',
            ),
            tooltip: 'Print document',
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () => PremiumFeaturesGuard.executePremiumAction(
              context,
              _saveToDevice,
              featureName: 'Save to Device',
            ),
            tooltip: 'Save to device',
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => PremiumFeaturesGuard.executePremiumAction(
              context,
              _shareDocument,
              featureName: 'Share',
            ),
            tooltip: 'Share document',
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: widget.document.path.toLowerCase().endsWith('.pdf')
            ? _buildPdfViewer()
            : _buildImageView(),
      ),
    );
  }
}
