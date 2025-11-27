import 'package:flutter/material.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:provider/provider.dart';
import 'package:iconsax/iconsax.dart';

import 'package:sign_docs/view_models/document_list_view_model.dart';
import 'package:sign_docs/view_models/subscription_view_model.dart';
import 'package:sign_docs/views/scan_page.dart';
import 'package:sign_docs/views/settings_page.dart';
import 'package:sign_docs/widgets/document_list_widget.dart';
import 'package:sign_docs/widgets/pdf_tools_widget.dart';
import 'package:sign_docs/widgets/search_bar_widget.dart';
import 'package:sign_docs/services/pdf_tools_handler.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    Future.microtask(() {
      Provider.of<DocumentListViewModel>(context, listen: false)
          .loadDocuments();
      // Initialize subscription model
      Provider.of<SubscriptionViewModel>(context, listen: false).initialize();
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _requestAppReview();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    // Refresh premium status when app comes to foreground
    if (state == AppLifecycleState.resumed) {
      Future.microtask(() {
        Provider.of<SubscriptionViewModel>(context, listen: false)
            .refreshSubscriptionStatus();
      });
    }
  }

  Future<void> _requestAppReview() async {
    try {
      final InAppReview inAppReview = InAppReview.instance;
      if (await inAppReview.isAvailable()) {
        inAppReview.requestReview();
      }
    } catch (e) {
      debugPrint('Error requesting app review: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDarkMode ? const Color(0xFF0A0A0A) : const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'PDF Converter',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.settings,
              color: Colors.white,
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SettingsPage()),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Search Bar
            Consumer<DocumentListViewModel>(
              builder: (context, viewModel, child) {
                return SearchBarWidget(
                  searchQuery: viewModel.searchQuery,
                  onSearchChanged: (query) {
                    if (query.isNotEmpty) {
                      viewModel.searchDocuments(query);
                    } else {
                      viewModel.loadDocuments();
                    }
                  },
                  onClearSearch: () => viewModel.loadDocuments(),
                );
              },
            ),

            // PDF Tools Section
            Consumer<SubscriptionViewModel>(
              builder: (context, subscriptionViewModel, child) {
                return PdfToolsWidget(
                  onToolSelected: (toolName) {
                    // Direct access to PDF tools without premium check
                    PdfToolsHandler.handleToolAction(context, toolName);
                  },
                );
              },
            ),

            // Documents List
            Consumer<DocumentListViewModel>(
              builder: (context, viewModel, child) {
                if (viewModel.isLoading) {
                  return const SizedBox(
                    height: 400,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Colors.blue,
                      ),
                    ),
                  );
                }

                return DocumentListWidget(
                  documents: viewModel.documents,
                  searchQuery: viewModel.searchQuery,
                  onRefresh: () => viewModel.loadDocuments(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToScan(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ScanPage()),
    );
  }
}
