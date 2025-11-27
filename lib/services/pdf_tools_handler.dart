import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sign_docs/view_models/document_list_view_model.dart';
import 'package:sign_docs/views/document_view_page.dart';
import 'package:sign_docs/models/document.dart';
import 'package:sign_docs/services/pdf_tools_service.dart';
import 'package:sign_docs/services/scanner_service.dart';
import 'package:intl/intl.dart';
import 'package:nextgen_pdf_editor/nextgen_pdf_editor.dart';

class PdfToolsHandler {
  static void handleToolAction(BuildContext context, String toolName) {
    print('Tool selected: $toolName');
    switch (toolName) {
      case 'Merge':
        _showMergeDialog(context);
        break;
      case 'Split':
        _selectAndSplitPdf(context);
        break;
      case 'Edit':
        print('Edit case triggered');
        _selectAndEditPdf(context);
        break;
      case 'Images to PDF':
        _showImagesToPdfDialog(context);
        break;
      case 'Protect':
        _showPdfProtectionDialog(context).then((action) {
          if (action != null) {
            if (action == 'encrypt') {
              _selectAndProtectPdf(context);
            } else if (action == 'decrypt') {
              _selectAndDecryptPdf(context);
            }
          }
        });
        break;
    }
  }

  static void _showMergeDialog(BuildContext context) {
    _selectAndMergePdfs(context);
  }

  static void _showImagesToPdfDialog(BuildContext context) {
    _selectImagesAndCreatePdf(context);
  }

  static Future<void> _selectAndMergePdfs(BuildContext context) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: true,
      );

      if (!context.mounted) return;

      if (result != null && result.files.isNotEmpty) {
        List<File> pdfFiles =
            result.files.map((file) => File(file.path!)).toList();

        _showLoadingDialog(context, 'Merging PDFs...');

        final mergedFile = await PdfToolsService.mergePdfs(pdfFiles);

        if (context.mounted) {
          Navigator.pop(context); // Close loading dialog

          if (mergedFile != null) {
            // Automatically save the merged PDF to the app
            final scannerService = ScannerService();
            final timestamp = DateTime.now().millisecondsSinceEpoch;
            final title = 'Merged Document $timestamp';

            // Create thumbnail (optional, can be null for PDFs)
            final thumbnailPath =
                await scannerService.createThumbnail(mergedFile);

            // Save to database
            final savedDocument = await scannerService.createDocument(
              title: title,
              pdfPath: mergedFile.path,
              thumbnailPath: thumbnailPath,
            );

            // Show success message

            // Open the merged PDF
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DocumentViewPage(document: savedDocument),
              ),
            );

            // Refresh document list
            final viewModel =
                Provider.of<DocumentListViewModel>(context, listen: false);
            await viewModel.loadDocuments();
          } else {
            _showErrorDialog(
                context, 'Failed to merge PDFs. Please try again.');
          }
        }
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog if open
        _showErrorDialog(context, 'Error: ${e.toString()}');
      }
    }
  }

  static Future<void> _selectImagesAndCreatePdf(BuildContext context) async {
    try {
      final ImagePicker picker = ImagePicker();
      final List<XFile> pickedFiles = await picker.pickMultiImage(
        maxWidth: 2000,
        maxHeight: 2000,
        imageQuality: 90,
      );

      if (!context.mounted) return;

      if (pickedFiles.isNotEmpty) {
        List<File> imageFiles =
            pickedFiles.map((file) => File(file.path)).toList();

        _showLoadingDialog(context, 'Creating PDF from images...');

        final scannerService = ScannerService();
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final title =
            'Images to PDF ${DateFormat('yyyy-MM-dd').format(DateTime.now())}';

        // Create PDF from images
        final pdfFile = await scannerService.createPDF(imageFiles, title);

        if (context.mounted) {
          Navigator.pop(context); // Close loading dialog

          if (pdfFile.isNotEmpty) {
            // Create thumbnail (optional, can be null for PDFs)
            final thumbnailPath =
                await scannerService.createThumbnail(File(pdfFile));

            // Save to database
            final savedDocument = await scannerService.createDocument(
              title: title,
              pdfPath: pdfFile,
              thumbnailPath: thumbnailPath,
            );

            // Show success message
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('PDF created successfully from images!'),
                behavior: SnackBarBehavior.floating,
                backgroundColor: Colors.green,
              ),
            );

            // Open the created PDF
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DocumentViewPage(document: savedDocument),
              ),
            );

            // Refresh document list
            final viewModel =
                Provider.of<DocumentListViewModel>(context, listen: false);
            await viewModel.loadDocuments();
          } else {
            _showErrorDialog(
                context, 'Failed to create PDF from images. Please try again.');
          }
        }
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog if open
        _showErrorDialog(context, 'Error: ${e.toString()}');
      }
    }
  }

  static Future<void> _selectAndSplitPdf(BuildContext context) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: false,
      );

      if (!context.mounted) return;

      if (result != null && result.files.isNotEmpty) {
        File pdfFile = File(result.files.first.path!);
        debugPrint('Selected PDF file: ${pdfFile.path}');

        _showPageSelectionDialog(context, pdfFile);
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog if open
        _showErrorDialog(context, 'Error: ${e.toString()}');
      }
    }
  }

  static void _showPageSelectionDialog(BuildContext context, File pdfFile) {
    final TextEditingController controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Pages'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
                'Enter page numbers separated by commas (e.g., 0,3,5-7):'),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: '0,3,5-7',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _splitPdfWithPages(context, pdfFile, controller.text);
            },
            child: const Text('Split'),
          ),
        ],
      ),
    );
  }

  static Future<void> _splitPdfWithPages(
      BuildContext context, File pdfFile, String pageInput) async {
    try {
      // Parse page input (simple implementation for comma-separated numbers)
      final List<int> pageNumbers = [];
      final parts = pageInput.split(',');

      for (final part in parts) {
        final trimmed = part.trim();
        if (trimmed.contains('-')) {
          // Handle range like "5-7"
          final rangeParts = trimmed.split('-');
          if (rangeParts.length == 2) {
            final start = int.tryParse(rangeParts[0].trim());
            final end = int.tryParse(rangeParts[1].trim());
            if (start != null && end != null) {
              for (int i = start; i <= end; i++) {
                pageNumbers.add(i);
              }
            }
          }
        } else {
          // Handle single page number
          final page = int.tryParse(trimmed);
          if (page != null) {
            pageNumbers.add(page);
          }
        }
      }

      if (pageNumbers.isEmpty) {
        _showErrorDialog(context, 'Invalid page numbers. Please try again.');
        return;
      }

      _showLoadingDialog(context, 'Creating PDF with selected pages...');
      final splitFile =
          await PdfToolsService.splitPdfToSpecificPages(pdfFile, pageNumbers);

      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog

        if (splitFile != null) {
          // Save the split file to the app
          final scannerService = ScannerService();
          final timestamp = DateTime.now().millisecondsSinceEpoch;
          final title = 'Split Pages ${pageInput} $timestamp';
          final thumbnailPath = await scannerService.createThumbnail(splitFile);

          final savedDocument = await scannerService.createDocument(
            title: title,
            pdfPath: splitFile.path,
            thumbnailPath: thumbnailPath,
          );

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Successfully created PDF with pages: $pageInput'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Colors.green,
            ),
          );

          // Open the created PDF
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DocumentViewPage(document: savedDocument),
            ),
          );

          // Refresh document list
          final viewModel =
              Provider.of<DocumentListViewModel>(context, listen: false);
          await viewModel.loadDocuments();
        } else {
          _showErrorDialog(context,
              'Failed to create PDF with selected pages. Please try again.');
        }
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog if open
        _showErrorDialog(context, 'Error: ${e.toString()}');
      }
    }
  }

  static Future<String?> _showPdfProtectionDialog(BuildContext context) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'PDF Protection',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose an action:',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context, 'encrypt'),
                    icon: const Icon(Icons.lock),
                    label: const Text('Encrypt PDF'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context, 'decrypt'),
                    icon: const Icon(Icons.lock_open),
                    label: const Text('Decrypt PDF'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return result;
  }

  static Future<void> _selectAndEditPdf(BuildContext context) async {
    try {
      print('Edit PDF function called');
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: false,
      );

      if (!context.mounted) return;

      if (result != null && result.files.isNotEmpty) {
        File pdfFile = File(result.files.first.path!);
        print('Selected PDF file: ${pdfFile.path}');

        await _editPdfFile(context, pdfFile);
      } else {
        print('No file selected');
      }
    } catch (e) {
      print('Error in file selection: $e');
      if (context.mounted) {
        _showErrorSnackBar(context, 'Error: ${e.toString()}');
      }
    }
  }

  static Future<void> _selectAndProtectPdf(BuildContext context) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: false,
      );

      if (!context.mounted) return;

      if (result != null && result.files.isNotEmpty) {
        File pdfFile = File(result.files.first.path!);

        // Show password input bottom sheet and get passwords
        final passwords =
            await _showPasswordInputDialog(context, pdfFile, isEncrypt: true);

        if (passwords != null && context.mounted) {
          await _protectPdfWithPasswords(
              context, pdfFile, passwords['user']!, passwords['owner']!);
        }
      }
    } catch (e) {
      if (context.mounted) {
        _showErrorSnackBar(context, 'Error: ${e.toString()}');
      }
    }
  }

  static Future<void> _selectAndDecryptPdf(BuildContext context) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: false,
      );

      if (!context.mounted) return;

      if (result != null && result.files.isNotEmpty) {
        File pdfFile = File(result.files.first.path!);

        // Show password input bottom sheet and get password
        final password =
            await _showPasswordInputDialog(context, pdfFile, isEncrypt: false);

        if (password != null && context.mounted) {
          await _decryptPdfWithPassword(
              context, pdfFile, password['password']!);
        }
      }
    } catch (e) {
      if (context.mounted) {
        _showErrorSnackBar(context, 'Error: ${e.toString()}');
      }
    }
  }

  static Future<void> _editPdfFile(BuildContext context, File pdfFile) async {
    try {
      print('Opening PDF editor for file: ${pdfFile.path}');

      // Test if the package is accessible
      print('Testing NGPdf class accessibility...');

      // _showLoadingSnackBar(context, 'Opening PDF editor...');

      // Use the nextgen_pdf_editor to open the PDF editor
      print('Calling NGPdf.openEditor...');
      final editedFile = await NGPdf.openEditor(context, pdfFile);
      print('Editor returned: ${editedFile?.path ?? 'null'}');

      if (context.mounted) {
        // Hide loading snackbar
        ScaffoldMessenger.of(context).hideCurrentSnackBar();

        if (editedFile != null) {
          print('Saving edited file...');
          // Save the edited file to the app
          final scannerService = ScannerService();
          final timestamp = DateTime.now().millisecondsSinceEpoch;
          final title = 'Edited Document $timestamp';
          final thumbnailPath =
              await scannerService.createThumbnail(editedFile);

          final savedDocument = await scannerService.createDocument(
            title: title,
            pdfPath: editedFile.path,
            thumbnailPath: thumbnailPath,
          );

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('PDF edited successfully!'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );

          // Open the edited PDF
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DocumentViewPage(document: savedDocument),
            ),
          );

          // Refresh document list
          final viewModel =
              Provider.of<DocumentListViewModel>(context, listen: false);
          await viewModel.loadDocuments();
        } else {
          print('Editor was cancelled or returned null');
          // _showErrorSnackBar(context, 'PDF editing was cancelled or failed.');
        }
      }
    } catch (e, stackTrace) {
      print('Error in PDF editor: $e');
      print('Stack trace: $stackTrace');
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        _showErrorSnackBar(context, 'Error: ${e.toString()}');
      }
    }
  }

  static Future<Map<String, String>?> _showPasswordInputDialog(
      BuildContext context, File pdfFile,
      {required bool isEncrypt}) async {
    final TextEditingController userPasswordController =
        TextEditingController();
    final TextEditingController ownerPasswordController =
        TextEditingController();

    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Title
            Row(
              children: [
                Icon(
                  isEncrypt ? Icons.lock : Icons.lock_open,
                  size: 24,
                  color: isEncrypt ? Colors.red : Colors.green,
                ),
                const SizedBox(width: 12),
                Text(
                  isEncrypt ? 'Encrypt PDF' : 'Decrypt PDF',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Description
            Text(
              isEncrypt
                  ? 'Set passwords to protect the PDF document'
                  : 'Enter the password to decrypt the PDF document',
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 24),

            // Password fields
            if (isEncrypt) ...[
              TextField(
                controller: userPasswordController,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'User Password',
                  hintText: 'For opening the document',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                obscureText: true,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: ownerPasswordController,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Owner Password',
                  hintText: 'For editing permissions',
                  prefixIcon: Icon(Icons.admin_panel_settings_outlined),
                ),
                obscureText: true,
              ),
            ] else ...[
              TextField(
                controller: userPasswordController,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Password',
                  hintText: 'Enter document password',
                  prefixIcon: Icon(Icons.password),
                ),
                obscureText: true,
              ),
            ],
            const SizedBox(height: 24),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      if (isEncrypt) {
                        if (userPasswordController.text.isNotEmpty &&
                            ownerPasswordController.text.isNotEmpty) {
                          Navigator.pop(context, {
                            'user': userPasswordController.text,
                            'owner': ownerPasswordController.text,
                          });
                        }
                      } else {
                        if (userPasswordController.text.isNotEmpty) {
                          Navigator.pop(context, {
                            'password': userPasswordController.text,
                          });
                        }
                      }
                    },
                    icon: Icon(isEncrypt ? Icons.lock : Icons.lock_open),
                    label: Text(isEncrypt ? 'Encrypt' : 'Decrypt'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: isEncrypt ? Colors.red : Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return result;
  }

  static Future<void> _protectPdfWithPasswords(BuildContext context,
      File pdfFile, String userPassword, String ownerPassword) async {
    try {
      if (userPassword.isEmpty || ownerPassword.isEmpty) {
        _showErrorSnackBar(
            context, 'Please enter both user and owner passwords.');
        return;
      }

      _showLoadingSnackBar(context, 'Encrypting PDF...');

      final protectedFile = await PdfToolsService.protectPdf(
          pdfFile, userPassword, ownerPassword);

      if (context.mounted) {
        // Hide loading snackbar
        ScaffoldMessenger.of(context).hideCurrentSnackBar();

        if (protectedFile != null) {
          // Save the protected file to the app
          final scannerService = ScannerService();
          final timestamp = DateTime.now().millisecondsSinceEpoch;
          final title = 'Protected Document $timestamp';
          final thumbnailPath =
              await scannerService.createThumbnail(protectedFile);

          final savedDocument = await scannerService.createDocument(
            title: title,
            pdfPath: protectedFile.path,
            thumbnailPath: thumbnailPath,
          );

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('PDF encrypted successfully!'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Colors.green,
            ),
          );

          // Open the protected PDF
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DocumentViewPage(document: savedDocument),
            ),
          );

          // Refresh document list
          final viewModel =
              Provider.of<DocumentListViewModel>(context, listen: false);
          await viewModel.loadDocuments();
        } else {
          _showErrorSnackBar(
              context, 'Failed to encrypt PDF. Please try again.');
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        _showErrorSnackBar(context, 'Error: ${e.toString()}');
      }
    }
  }

  static Future<void> _decryptPdfWithPassword(
      BuildContext context, File pdfFile, String password) async {
    try {
      if (password.isEmpty) {
        _showErrorSnackBar(context, 'Please enter the password.');
        return;
      }

      _showLoadingSnackBar(context, 'Decrypting PDF...');

      final decryptedFile = await PdfToolsService.decryptPdf(pdfFile, password);

      if (context.mounted) {
        // Hide loading snackbar
        ScaffoldMessenger.of(context).hideCurrentSnackBar();

        if (decryptedFile != null) {
          // Save the decrypted file to the app
          final scannerService = ScannerService();
          final timestamp = DateTime.now().millisecondsSinceEpoch;
          final title = 'Decrypted Document $timestamp';
          final thumbnailPath =
              await scannerService.createThumbnail(decryptedFile);

          final savedDocument = await scannerService.createDocument(
            title: title,
            pdfPath: decryptedFile.path,
            thumbnailPath: thumbnailPath,
          );

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('PDF decrypted successfully!'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: Colors.green,
            ),
          );

          // Open the decrypted PDF
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DocumentViewPage(document: savedDocument),
            ),
          );

          // Refresh document list
          final viewModel =
              Provider.of<DocumentListViewModel>(context, listen: false);
          await viewModel.loadDocuments();
        } else {
          _showErrorSnackBar(context,
              'Failed to decrypt PDF. Please check the password and try again.');
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        _showErrorSnackBar(context, 'Error: ${e.toString()}');
      }
    }
  }

  static void _showLoadingSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            const SizedBox(width: 16),
            Text(message),
          ],
        ),
        duration: const Duration(
            minutes: 5), // Long duration, will be hidden manually
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  static void _showComingSoonDialog(BuildContext context, String feature) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(feature),
        content: const Text('This feature is coming soon!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  static void _showLoadingDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 16),
            Text(message),
          ],
        ),
      ),
    );
  }

  static void _showErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
