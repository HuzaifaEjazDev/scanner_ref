import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sign_docs/view_models/theme_view_model.dart';
import 'package:sign_docs/view_models/subscription_view_model.dart';
import 'package:sign_docs/views/paywall_screen.dart';
import 'package:sign_docs/services/url_services.dart';
import 'package:sign_docs/services/app_urls.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final subscriptionProvider = Provider.of<SubscriptionViewModel>(context);

    return Scaffold(
      backgroundColor:
          isDarkMode ? const Color(0xFF121212) : const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        backgroundColor: const Color(0xFFF24020),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Premium Status Card
            _buildPremiumStatusCard(context, subscriptionProvider),
            const SizedBox(height: 24),

            // Premium Settings
            _buildSettingsSectionTitle(
                context, 'Premium', Icons.workspace_premium),
            const SizedBox(height: 12),
            _buildPremiumSettings(context, subscriptionProvider),

            const SizedBox(height: 24),

            // Theme Settings
            _buildSettingsSectionTitle(context, 'Appearance', Icons.palette),
            const SizedBox(height: 12),
            _buildThemeSettings(context),

            const SizedBox(height: 24),

            // Additional Settings
            _buildSettingsSectionTitle(context, 'App Settings', Icons.settings),
            const SizedBox(height: 12),
            _buildAppSettings(context),

            const SizedBox(height: 24),

            // About App Section
            _buildSettingsSectionTitle(context, 'About', Icons.info_outline),
            const SizedBox(height: 12),
            _buildAboutSettings(context),

            const SizedBox(height: 40),

            // Version info
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isDarkMode ? Colors.grey[800] : Colors.grey[100],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Version: 1.0.0',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsSectionTitle(BuildContext context, String title,
      [IconData? icon]) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        if (icon != null) ...[
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF24020).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 20,
              color: const Color(0xFFF24020),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: isDarkMode ? Colors.white : const Color(0xFF2D3748),
              ),
        ),
      ],
    );
  }

  Widget _buildPremiumStatusCard(
      BuildContext context, SubscriptionViewModel subscriptionProvider) {
    final isPremium = subscriptionProvider.canAccessPremiumFeatures();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: isPremium
            ? const LinearGradient(
                colors: [Color(0xFF4CAF50), Color(0xFF45A049)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [Color(0xFFF24020), Color(0xFFE53E3E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: (isPremium ? Colors.green : const Color(0xFFF24020))
                .withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isPremium ? Icons.check_circle : Icons.workspace_premium,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPremium ? 'Premium Active' : 'Free Plan',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isPremium
                      ? 'Enjoy unlimited access to all features'
                      : 'Upgrade to unlock all premium features',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeSettings(BuildContext context) {
    final themeProvider = Provider.of<ThemeViewModel>(context);
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildModernSettingsItem(
            context,
            Icons.light_mode,
            'Light Theme',
            'Use light appearance',
            () => themeProvider.setThemeMode(ThemeMode.light),
            isSelected: themeProvider.themeMode == ThemeMode.light,
          ),
          _buildDivider(context),
          _buildModernSettingsItem(
            context,
            Icons.dark_mode,
            'Dark Theme',
            'Use dark appearance',
            () => themeProvider.setThemeMode(ThemeMode.dark),
            isSelected: themeProvider.themeMode == ThemeMode.dark,
          ),
          _buildDivider(context),
          _buildModernSettingsItem(
            context,
            Icons.settings_suggest,
            'System Default',
            'Follow system appearance',
            () => themeProvider.setThemeMode(ThemeMode.system),
            isSelected: themeProvider.themeMode == ThemeMode.system,
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumSettings(
      BuildContext context, SubscriptionViewModel subscriptionProvider) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final isPremium = subscriptionProvider.canAccessPremiumFeatures();

    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          if (isPremium) ...[
            _buildModernSettingsItem(
              context,
              Icons.manage_accounts,
              'Manage Subscription',
              'View and manage your premium subscription',
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PaywallScreen(),
                  ),
                );
              },
            ),
          ] else ...[
            _buildModernSettingsItem(
              context,
              Icons.workspace_premium,
              'Upgrade to Pro',
              'Unlock unlimited scans and premium features',
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PaywallScreen(),
                  ),
                );
              },
              hasProBadge: true,
            ),
          ],
          _buildDivider(context),
          _buildModernSettingsItem(
            context,
            Icons.restore,
            'Restore Purchases',
            'Restore your previous premium purchases',
            () async {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Checking for previous purchases...'),
                  backgroundColor: const Color(0xFFF24020),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );

              // Actually restore purchases
              final success = await subscriptionProvider.restorePurchases();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success
                        ? 'Purchases restored successfully!'
                        : 'No purchases found to restore'),
                    backgroundColor:
                        success ? const Color(0xFF4CAF50) : Colors.orange,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAppSettings(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildModernSettingsItem(
            context,
            Icons.star_outline,
            'Rate App',
            'Help others discover our app',
            () async {
              final urlService = UrlLauncherService();
              final success = await urlService.openAppStore();
              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Unable to open app store'),
                    backgroundColor: Colors.red,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              }
            },
          ),
          _buildDivider(context),
          _buildModernSettingsItem(
            context,
            Icons.share_outlined,
            'Share App',
            'Share with friends and family',
            () async {
              final urlService = UrlLauncherService();
              await urlService.shareApp();
            },
          ),
          _buildDivider(context),
          _buildModernSettingsItem(
            context,
            Icons.feedback_outlined,
            'Send Feedback',
            'Help us improve the app',
            () async {
              final urlService = UrlLauncherService();
              await urlService.launchMailto();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAboutSettings(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildModernSettingsItem(
            context,
            Icons.privacy_tip_outlined,
            'Privacy Policy',
            'How we protect your privacy',
            () async {
              final urlService = UrlLauncherService();
              final success = await urlService.launchURL(AppUrls.privacyPolicy);
              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Unable to open privacy policy'),
                    backgroundColor: Colors.red,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              }
            },
          ),
          _buildDivider(context),
          _buildModernSettingsItem(
            context,
            Icons.description_outlined,
            'Terms of Service',
            'Our terms and conditions',
            () async {
              final urlService = UrlLauncherService();
              final success = await urlService.launchURL(AppUrls.termsOfUse);
              if (!success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Unable to open terms of service'),
                    backgroundColor: Colors.red,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildModernSettingsItem(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap, {
    bool isSelected = false,
    bool hasProBadge = false,
  }) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFFF24020).withOpacity(0.1)
                      : (isDarkMode ? Colors.grey[800] : Colors.grey[100]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 24,
                  color: isSelected
                      ? const Color(0xFFF24020)
                      : (isDarkMode ? Colors.grey[400] : Colors.grey[600]),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: isDarkMode
                                ? Colors.white
                                : const Color(0xFF2D3748),
                          ),
                        ),
                        if (hasProBadge) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF24020),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'PRO',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF24020),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.check,
                    color: Colors.white,
                    size: 16,
                  ),
                )
              else
                Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: isDarkMode ? Colors.grey[600] : Colors.grey[400],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Divider(
      height: 1,
      thickness: 1,
      color: isDarkMode ? Colors.grey[800] : Colors.grey[200],
      indent: 16,
      endIndent: 16,
    );
  }
}
