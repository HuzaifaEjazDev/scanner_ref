import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf_combiner/pdf_combiner.dart';
import 'package:pdf_splitern/pdf_splitern.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

class PdfToolsService {
  // Basic PDF operations - Coming soon
  static Future<File?> createBasicPdf() async {
    debugPrint('Create basic PDF - Coming soon');
    return null;
  }

  static Future<File?> protectPdf(
      File pdfFile, String userPassword, String ownerPassword) async {
    try {
      debugPrint('Starting PDF protection for: ${pdfFile.path}');

      // Load the existing PDF document
      final PdfDocument document =
          PdfDocument(inputBytes: await pdfFile.readAsBytes());

      // Add security to the document
      final PdfSecurity security = document.security;

      // Set passwords
      security.userPassword = userPassword;
      security.ownerPassword = ownerPassword;

      // Set the encryption algorithm to 256-bit AES
      security.algorithm = PdfEncryptionAlgorithm.aesx256Bit;

      // Get output directory
      final Directory appDocDir = await getApplicationDocumentsDirectory();
      final String outputPath =
          '${appDocDir.path}/protected_${DateTime.now().millisecondsSinceEpoch}.pdf';

      // Save the document
      final File protectedFile = File(outputPath);
      await protectedFile.writeAsBytes(await document.save());

      // Dispose the document
      document.dispose();

      debugPrint('PDF protected successfully: $outputPath');
      return protectedFile;
    } catch (e) {
      debugPrint('Error protecting PDF: $e');
      return null;
    }
  }

  static Future<File?> decryptPdf(File pdfFile, String password) async {
    try {
      debugPrint('Starting PDF decryption for: ${pdfFile.path}');

      // Load the encrypted PDF document with password
      final PdfDocument document = PdfDocument(
          inputBytes: await pdfFile.readAsBytes(), password: password);

      // Create a new document without protection
      final PdfDocument unprotectedDocument = PdfDocument();

      // Copy all pages from the original document to the new document
      for (int i = 0; i < document.pages.count; i++) {
        // Get the source page
        PdfPage sourcePage = document.pages[i];

        // Create a template from the source page
        PdfTemplate template = sourcePage.createTemplate();

        // Add a new page to the destination document
        PdfPage destPage = unprotectedDocument.pages.add();

        // Draw the template on the new page
        destPage.graphics
            .drawPdfTemplate(template, const Offset(0, 0), destPage.size);
      }

      // Get output directory
      final Directory appDocDir = await getApplicationDocumentsDirectory();
      final String outputPath =
          '${appDocDir.path}/decrypted_${DateTime.now().millisecondsSinceEpoch}.pdf';

      // Save the unprotected document
      final File decryptedFile = File(outputPath);
      await decryptedFile.writeAsBytes(await unprotectedDocument.save());

      // Dispose documents
      document.dispose();
      unprotectedDocument.dispose();

      debugPrint('PDF decrypted successfully: $outputPath');
      return decryptedFile;
    } catch (e) {
      debugPrint('Error decrypting PDF: $e');
      return null;
    }
  }

  static Future<bool> isPasswordProtected(File pdfFile) async {
    try {
      debugPrint('Checking if PDF is password protected: ${pdfFile.path}');

      // Try to load the document without password - if it fails, it's likely protected
      try {
        final PdfDocument document =
            PdfDocument(inputBytes: await pdfFile.readAsBytes());

        // If we can load without password and without exception, check if security has passwords
        final bool isProtected = document.security.userPassword.isNotEmpty ||
            document.security.ownerPassword.isNotEmpty;

        // Dispose the document
        document.dispose();

        debugPrint('PDF protection status: $isProtected');
        return isProtected;
      } catch (e) {
        // If we can't load the document without password, it's likely protected
        debugPrint('PDF requires password to open, assuming protected: $e');
        return true;
      }
    } catch (e) {
      debugPrint('Error checking PDF protection: $e');
      // If we can't determine, assume it's protected for safety
      return true;
    }
  }

  static Future<File?> createPdfFromImages(List<File> imageFiles) async {
    debugPrint('Create PDF from images - Coming soon');
    return null;
  }

  // Complex PDF operations
  static Future<File?> mergePdfs(List<File> pdfFiles) async {
    try {
      if (pdfFiles.isEmpty) return null;

      // Convert File objects to paths
      final List<String> inputPaths =
          pdfFiles.map((file) => file.path).toList();

      // Get output directory
      final Directory appDocDir = await getApplicationDocumentsDirectory();
      final String outputPath =
          '${appDocDir.path}/merged_${DateTime.now().millisecondsSinceEpoch}.pdf';

      debugPrint('Merging ${pdfFiles.length} PDF files...');

      // Merge PDFs using pdf_combiner
      await PdfCombiner.mergeMultiplePDFs(
        inputPaths: inputPaths,
        outputPath: outputPath,
      );

      // Check if merge was successful by checking if output file exists
      final mergedFile = File(outputPath);
      if (await mergedFile.exists()) {
        debugPrint('PDFs merged successfully: $outputPath');
        return mergedFile;
      } else {
        debugPrint('Failed to merge PDFs - output file not found');
        return null;
      }
    } catch (e) {
      debugPrint('Error merging PDFs: $e');
      return null;
    }
  }

  static Future<List<File>?> splitPdf(File pdfFile) async {
    try {
      debugPrint('=== Starting PDF Split ===');
      debugPrint('Input file: ${pdfFile.path}');
      debugPrint('File exists: ${await pdfFile.exists()}');
      debugPrint('File size: ${await pdfFile.length()} bytes');

      // Verify file is a valid PDF
      if (!await pdfFile.exists()) {
        debugPrint('ERROR: File does not exist');
        return null;
      }

      final fileSize = await pdfFile.length();
      if (fileSize == 0) {
        debugPrint('ERROR: File is empty');
        return null;
      }

      // Get output directory
      final Directory appDocDir = await getApplicationDocumentsDirectory();
      final String outputDir =
          '${appDocDir.path}/split_${DateTime.now().millisecondsSinceEpoch}';
      debugPrint('Output directory: $outputDir');

      // Create output directory if it doesn't exist
      final Directory outputDirectory = Directory(outputDir);
      if (!await outputDirectory.exists()) {
        await outputDirectory.create(recursive: true);
        debugPrint('Created output directory');
      }

      debugPrint('Splitting PDF: ${pdfFile.path}');

      // Split PDF into individual pages
      PdfSpliternArgs args = PdfSpliternArgs(pdfFile.path, outputDir);
      debugPrint('Created PdfSpliternArgs');

      debugPrint('Calling PdfSplitern.split()...');
      PdfSpliternResult result = await PdfSplitern.split(args);
      debugPrint('PDF split completed. Result type: ${result.runtimeType}');
      debugPrint('PDF split result toString: $result');

      // Wait a moment for file system to update
      await Future.delayed(const Duration(milliseconds: 500));

      // Check if output directory was created and contains files
      if (await outputDirectory.exists()) {
        debugPrint('Output directory exists after split');

        // Get all split files
        final List<File> splitFiles = [];

        await for (final FileSystemEntity entity in outputDirectory.list()) {
          debugPrint('Found entity: ${entity.path} (${entity.runtimeType})');
          if (entity is File) {
            debugPrint('Entity is file, size: ${await entity.length()} bytes');
            if (entity.path.endsWith('.pdf')) {
              debugPrint('Added PDF file: ${entity.path}');
              splitFiles.add(entity);
            } else {
              debugPrint('Skipping non-PDF file: ${entity.path}');
            }
          }
        }

        debugPrint('Total PDF files found: ${splitFiles.length}');

        // Sort files by name to maintain page order
        splitFiles.sort((a, b) => a.path.compareTo(b.path));

        if (splitFiles.isNotEmpty) {
          debugPrint('PDF split successfully into ${splitFiles.length} files');
          for (int i = 0; i < splitFiles.length; i++) {
            debugPrint(
                'File ${i + 1}: ${splitFiles[i].path}, Size: ${await splitFiles[i].length()} bytes');
          }
          return splitFiles;
        } else {
          debugPrint('Failed to split PDF - no output files found');

          // List all files in directory for debugging
          debugPrint('All files in output directory:');
          if (await outputDirectory.exists()) {
            await for (final FileSystemEntity entity
                in outputDirectory.list()) {
              debugPrint(
                  '  - ${entity.path} (${entity.runtimeType}, size: ${entity is File ? await entity.length() : 'N/A'} bytes)');
            }
          } else {
            debugPrint('  Output directory no longer exists!');
          }

          return null;
        }
      } else {
        debugPrint('Output directory does not exist after split');
        return null;
      }
    } catch (e, stackTrace) {
      debugPrint('Error splitting PDF: $e');
      debugPrint('Stack trace: $stackTrace');
      return null;
    }
  }

  static Future<File?> splitPdfToSpecificPages(
      File pdfFile, List<int> pageNumbers) async {
    try {
      // Get output directory
      final Directory appDocDir = await getApplicationDocumentsDirectory();
      final String outputPath =
          '${appDocDir.path}/split_pages_${DateTime.now().millisecondsSinceEpoch}.pdf';

      debugPrint('Creating PDF with specific pages: $pageNumbers');

      // Create new PDF with specific pages
      String? result = await PdfSplitern.splitToMerge(
        filePath: pdfFile.path,
        outpath: outputPath,
        pageNumbers: pageNumbers,
      );

      if (result != null) {
        debugPrint('PDF created with specific pages: $result');
        final File outputFile = File(outputPath);
        if (await outputFile.exists()) {
          return outputFile;
        }
      }

      debugPrint('Failed to create PDF with specific pages');
      return null;
    } catch (e) {
      debugPrint('Error creating PDF with specific pages: $e');
      return null;
    }
  }

  static Future<File?> compressPdf(File pdfFile) async {
    debugPrint('Compress PDF - Coming soon');
    return null;
  }

}
