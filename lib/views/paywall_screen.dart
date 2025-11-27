import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:sign_docs/view_models/subscription_view_model.dart';
import 'package:url_launcher/url_launcher.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen>
    with TickerProviderStateMixin {
  bool _isYearlySelected = false;
  bool _isWeeklySelected = true;
  bool _freeTrialEnabled = true;
  Package? _selectedPackage;

  // Animation variables
  late AnimationController _animationController;
  late Animation<double> _bellAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    // Initialize bell animation - faster ringing with pauses
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 2000), // Total cycle: 2 seconds
      vsync: this,
    );

    // Bell ringing animation (fast left-right movement for first 800ms, then pause)
    _bellAnimation = TweenSequence<double>([
      // Rapid ringing for 800ms
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 0.2)
            .chain(CurveTween(curve: Curves.elasticOut)),
        weight: 10,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.2, end: -0.2)
            .chain(CurveTween(curve: Curves.elasticInOut)),
        weight: 10,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: -0.2, end: 0.2)
            .chain(CurveTween(curve: Curves.elasticInOut)),
        weight: 10,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.2, end: -0.2)
            .chain(CurveTween(curve: Curves.elasticInOut)),
        weight: 10,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: -0.2, end: 0.0)
            .chain(CurveTween(curve: Curves.elasticOut)),
        weight: 10,
      ),
      // Pause for 1 second (remaining 1200ms)
      TweenSequenceItem(
        tween: ConstantTween<double>(0.0),
        weight: 50,
      ),
    ]).animate(_animationController);

    // Subtle scale animation that matches the bell ringing
    _scaleAnimation = TweenSequence<double>([
      // Scale up slightly during ringing
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.05)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 25,
      ),
      // Scale back to normal
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.05, end: 1.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 25,
      ),
      // Stay at normal scale during pause
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 50,
      ),
    ]).animate(_animationController);

    // Start the animation and repeat
    _animationController.repeat();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SubscriptionViewModel>().initialize().then((_) {
        // Pre-select weekly package after initialization
        _selectWeeklyPackage();
      });
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _selectWeeklyPackage() {
    final subscriptionModel = context.read<SubscriptionViewModel>();
    final packages = subscriptionModel.getAvailablePackages();

    for (final package in packages) {
      if (package.packageType == PackageType.weekly) {
        setState(() {
          _isWeeklySelected = true;
          _isYearlySelected = false;
          _selectedPackage = package;
          _freeTrialEnabled = true;
        });
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode
          ? const Color(0xFF0A0A0A)
          : const Color(0xFFF5F3F0), // Light beige background like MAKETOON
      appBar: AppBar(
        backgroundColor:
            isDarkMode ? const Color(0xFF0A0A0A) : const Color(0xFFF5F3F0),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close,
              color: isDarkMode ? Colors.white : Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Consumer<SubscriptionViewModel>(
        builder: (context, subscriptionModel, child) {
          if (subscriptionModel.isLoading && !subscriptionModel.isInitialized) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    children: [
                      // App Logo and Name
                      _buildHeader(),
                      const SizedBox(height: 20),
                      // Features List
                      _buildFeaturesList(),
                      const SizedBox(height: 20),
                      // Pricing Plans
                      _buildPricingPlans(subscriptionModel),
                      const SizedBox(height: 16),
                      // Free Trial Toggle
                      _buildFreeTrialToggle(),
                      const SizedBox(height: 60),
                    ],
                  ),
                ),
              ),
              // Bottom Purchase Section
              _buildBottomPurchaseSection(subscriptionModel),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: 10),
            // App icon/logo
            AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Transform.rotate(
                    angle: _bellAnimation.value,
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(25),
                        child: Image.asset(
                          'assets/icon/icon.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            // App name
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Img2PDF',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 28,
                        color: isDarkMode ? Colors.white : Colors.black,
                        fontFamily: 'Arial',
                      ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF24020),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Pro',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFeaturesList() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    final features = [
      {'icon': Icons.scanner, 'text': 'Unlimited document scanning'},
      {'icon': Icons.highlight, 'text': 'Annotate, Highlight, More'},
      {'icon': Icons.merge, 'text': 'Merge, Split, Secure PDFs'},
      {'icon': Icons.block, 'text': 'No ads, No paywalls'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: features
          .map((feature) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 5.0),
                child: Row(
                  children: [
                    Icon(
                      feature['icon'] as IconData,
                      color: const Color(0xFFF24020),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        feature['text'] as String,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: isDarkMode ? Colors.white : Colors.black87,
                            ),
                      ),
                    ),
                  ],
                ),
              ))
          .toList(),
    );
  }

  Widget _buildPricingPlans(SubscriptionViewModel subscriptionModel) {
    final packages = subscriptionModel.getAvailablePackages();

    // Find weekly and lifetime packages
    Package? weeklyPackage;
    Package? lifetimePackage;

    for (final package in packages) {
      if (package.packageType == PackageType.weekly) {
        weeklyPackage = package;
      } else if (package.packageType == PackageType.lifetime) {
        lifetimePackage = package;
      } else if (package.packageType == PackageType.annual) {
        // In case it's configured as annual instead of lifetime
        lifetimePackage = package;
      } else {
        // Handle any other package types that might be lifetime
        if (lifetimePackage == null) {
          lifetimePackage = package; // Use it as the second option
        }
      }
    }

    return Column(
      children: [
        // Lifetime Plan
        if (lifetimePackage != null)
          _buildPlanCard(
            title: lifetimePackage.packageType == PackageType.lifetime
                ? 'Lifetime Plan'
                : 'Yearly Plan',
            originalPrice:
                "${lifetimePackage.storeProduct.currencyCode} ${(lifetimePackage.storeProduct.price * 12).round()}",
            currentPrice: lifetimePackage.storeProduct.priceString,
            period: lifetimePackage.packageType == PackageType.lifetime
                ? 'one time'
                : 'per year',
            isSelected: _isYearlySelected,
            badge: 'SAVE 90%',
            onTap: () {
              setState(() {
                _isYearlySelected = true;
                _isWeeklySelected = false;
                _selectedPackage = lifetimePackage;
                _freeTrialEnabled =
                    false; // Disable free trial for yearly/lifetime
              });
            },
          ),

        const SizedBox(height: 12),

        // Weekly Plan
        if (weeklyPackage != null)
          _buildPlanCard(
            title: 'Weekly Plan',
            originalPrice: null,
            currentPrice:
                '3 days FREE, then ${weeklyPackage.storeProduct.priceString}',
            period: '/ week',
            isSelected: _isWeeklySelected && !_isYearlySelected,
            badge: null,
            onTap: () {
              setState(() {
                _isWeeklySelected = true;
                _isYearlySelected = false;
                _selectedPackage = weeklyPackage;
                _freeTrialEnabled = true; // Enable free trial for weekly
              });
            },
          ),
      ],
    );
  }

  Widget _buildPlanCard({
    required String title,
    String? originalPrice,
    required String currentPrice,
    required String period,
    required bool isSelected,
    String? badge,
    required VoidCallback onTap,
  }) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFF24020).withOpacity(0.1)
              : (isDarkMode ? const Color(0xFF1A1A1A) : Colors.white),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFF24020)
                : (isDarkMode ? const Color(0xFF333333) : Colors.grey.shade300),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // Plan details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 19,
                              color: isDarkMode ? Colors.white : Colors.black87,
                            ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF24020),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            badge,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Price section
                  if (originalPrice != null) ...[
                    Row(
                      children: [
                        Text(
                          originalPrice,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    decoration: TextDecoration.lineThrough,
                                    color: isDarkMode
                                        ? Colors.grey.shade400
                                        : Colors.grey.shade500,
                                  ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          currentPrice,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFFF24020),
                                  ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          period,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: isDarkMode
                                        ? Colors.grey.shade400
                                        : Colors.grey.shade600,
                                  ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Text(
                      '$currentPrice $period',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: isDarkMode ? Colors.white : Colors.black87,
                          ),
                    ),
                  ],
                ],
              ),
            ),

            // Radio button
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFFF24020)
                      : Colors.grey.shade400,
                  width: 2,
                ),
                color:
                    isSelected ? const Color(0xFFF24020) : Colors.transparent,
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 16,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFreeTrialToggle() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDarkMode
            ? const Color(0xFF2A2A2A)
            : const Color.fromARGB(255, 225, 225, 225),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Free Trial Enabled',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 19,
                    color: isDarkMode ? Colors.white : Colors.black87,
                  ),
            ),
          ),
          Switch(
            value: _freeTrialEnabled,
            onChanged: null, // Make it read-only (just for display)
            activeColor: const Color(0xFF4CAF50),
            activeTrackColor: const Color(0xFF4CAF50),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPurchaseSection(SubscriptionViewModel subscriptionModel) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Purchase Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed:
                  _selectedPackage != null && !subscriptionModel.isLoading
                      ? () => _handlePurchase(subscriptionModel)
                      : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF24020),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: subscriptionModel.isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _freeTrialEnabled
                              ? 'Start Free Trial'
                              : 'Subscribe Now',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.arrow_forward,
                          size: 20,
                        ),
                      ],
                    ),
            ),
          ),

          // Restore purchases and terms
          TextButton(
            onPressed: subscriptionModel.isLoading
                ? null
                : () async {
                    if (Platform.isAndroid) {
                      if (!await launchUrl(
                        Uri.parse(
                            "https://play.google.com/store/account/subscriptions"),
                        mode: LaunchMode.externalApplication,
                      )) {
                        throw Exception(
                            'Could not launch subscription management page');
                      }
                    } else if (Platform.isIOS) {
                      if (!await launchUrl(
                        Uri.parse(
                            "https://apps.apple.com/account/subscriptions"),
                        mode: LaunchMode.externalApplication,
                      )) {
                        throw Exception(
                            'Could not launch subscription management page');
                      }
                    }
                  },
            child: Text(
              'Manage Subscription',
              style: TextStyle(
                color: isDarkMode ? Colors.grey.shade400 : Colors.grey,
                fontWeight: FontWeight.w500,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handlePurchase(SubscriptionViewModel subscriptionModel) async {
    if (_selectedPackage == null) return;

    final success = await subscriptionModel.purchasePackage(_selectedPackage!);

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Purchase successful! Welcome to Img2PDF Pro!'),
          backgroundColor: Color(0xFFF24020),
        ),
      );
      Navigator.of(context).pop(true);
    } else if (mounted && subscriptionModel.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Something went wrong, please try again later.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _handleRestore(SubscriptionViewModel subscriptionModel) async {
    final success = await subscriptionModel.restorePurchases();

    if (success && mounted) {
      if (subscriptionModel.isProUser) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Purchases restored successfully!'),
            backgroundColor: Color(0xFFF24020),
          ),
        );
        Navigator.of(context).pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No previous purchases found.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } else if (mounted && subscriptionModel.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(subscriptionModel.errorMessage!),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
