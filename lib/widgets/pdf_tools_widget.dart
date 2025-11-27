import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sign_docs/views/scan_page.dart';
import 'package:sign_docs/view_models/subscription_view_model.dart';
import 'package:sign_docs/utils/premium_features_guard.dart';

class PdfToolsWidget extends StatelessWidget {
  final Function(String) onToolSelected;
  final Function? onScanSelected;

  const PdfToolsWidget({
    Key? key,
    required this.onToolSelected,
    this.onScanSelected,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDarkMode ? const Color(0xFF333333) : Colors.grey[300]!,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.build,
                  color: Colors.blue,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'PDF Tools',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDarkMode ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 1.0,
            children: [
              _buildToolItem(
                context,
                'Scanner',
                Icons.document_scanner,
                Colors.red,
                isDarkMode,
                isNavigation: true,
              ),
              _buildToolItem(
                context,
                'Images to PDF',
                Icons.image,
                Colors.purple,
                isDarkMode,
              ),
              _buildToolItem(
                context,
                'Merge',
                Icons.merge_type,
                Colors.blue,
                isDarkMode,
              ),
              _buildToolItem(
                context,
                'Split',
                Icons.call_split,
                Colors.green,
                isDarkMode,
              ),
              _buildToolItem(
                context,
                'Edit',
                Icons.edit,
                Colors.orange,
                isDarkMode,
              ),
              _buildToolItem(
                context,
                'Protect',
                Icons.lock,
                Colors.red,
                isDarkMode,
              ),
                          ],
          ),
        ],
      ),
    );
  }

  Widget _buildToolItem(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    bool isDarkMode, {
    bool isNavigation = false,
  }) {
    return GestureDetector(
      onTap: () {
        if (isNavigation && title == 'Scanner') {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ScanPage()),
          );
        } else {
          onToolSelected(title);
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: color,
                size: 24,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDarkMode ? Colors.white : Colors.black87,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
