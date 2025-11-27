import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sign_docs/view_models/subscription_view_model.dart';
import 'package:sign_docs/views/paywall_screen.dart';

class PremiumFeaturesGuard {
  // List of features that require premium subscription
  static const List<String> _premiumFeatures = [
    'Share',
    'Save to Device',
    'Print',
  ];

  /// Check if a feature requires premium
  static bool isPremiumFeature(String? featureName) {
    if (featureName == null) return false;
    return _premiumFeatures.contains(featureName);
  }

  /// Check if user has premium access and show paywall if not
  static Future<bool> checkPremiumAccess(BuildContext context) async {
    final subscriptionModel = context.read<SubscriptionViewModel>();

    // Initialize subscription model if not already done
    if (!subscriptionModel.isInitialized) {
      await subscriptionModel.initialize();
    }

    // Check if user has premium access
    if (subscriptionModel.canAccessPremiumFeatures()) {
      return true;
    }

    // Show paywall if user doesn't have premium access
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => const PaywallScreen(),
      ),
    );

    return result ?? false;
  }

  /// Execute an action, checking for premium access only if it's a premium feature
  static Future<void> executePremiumAction(
    BuildContext context,
    VoidCallback action, {
    String? featureName,
  }) async {
    // If it's not a premium feature, execute it directly without checking
    if (!isPremiumFeature(featureName)) {
      action();
      return;
    }

    // For premium features, check access
    final hasAccess = await checkPremiumAccess(context);

    if (hasAccess) {
      action();
    }
  }

  /// Show a premium feature indicator
  static Widget buildPremiumBadge({
    Color? color,
    double? size,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: size != null ? size * 0.4 : 6,
        vertical: size != null ? size * 0.2 : 2,
      ),
      decoration: BoxDecoration(
        color: color ?? const Color(0xFFF24020),
        borderRadius: BorderRadius.circular(size != null ? size * 0.3 : 8),
      ),
      child: Text(
        'PRO',
        style: TextStyle(
          color: Colors.white,
          fontSize: size != null ? size * 0.5 : 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  /// Wrap a widget with premium access check
  static Widget buildPremiumFeature({
    required BuildContext context,
    required Widget child,
    required VoidCallback onTap,
    String? featureName,
    bool showBadge = true,
  }) {
    return Stack(
      children: [
        GestureDetector(
          onTap: () => executePremiumAction(
            context,
            onTap,
            featureName: featureName,
          ),
          child: child,
        ),
        // Only show PRO badge for premium features
        if (showBadge && isPremiumFeature(featureName))
          Positioned(
            top: 4,
            right: 4,
            child: buildPremiumBadge(size: 12),
          ),
      ],
    );
  }
}
