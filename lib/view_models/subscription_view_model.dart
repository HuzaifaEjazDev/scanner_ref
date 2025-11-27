import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:sign_docs/services/revenuecat_service.dart';

class SubscriptionViewModel extends ChangeNotifier {
  final RevenueCatService _revenueCatService = RevenueCatService();

  bool _isProUser = false;
  bool _isLoading = false;
  bool _isInitialized = false;
  Offerings? _offerings;
  String? _errorMessage;
  CustomerInfo? _customerInfo;

  bool get isProUser => _isProUser;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  Offerings? get offerings => _offerings;
  String? get errorMessage => _errorMessage;
  CustomerInfo? get customerInfo => _customerInfo;

  /// Initialize RevenueCat and check subscription status
  Future<void> initialize() async {
    _setLoading(true);

    try {
      await _revenueCatService.initialize();
      await _checkSubscriptionStatus();
      await _loadOfferings();
      _isInitialized = true;
      _clearError();
    } catch (e) {
      _setError('Failed to initialize: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }

  /// Check current subscription status
  Future<void> _checkSubscriptionStatus() async {
    try {
      _customerInfo = await _revenueCatService.getCustomerInfo();
      print(_customerInfo);
      print(_customerInfo!.originalAppUserId);
      _isProUser = await _revenueCatService.hasProEntitlement();

      notifyListeners();
    } catch (e) {
      _setError('Failed to check subscription status: ${e.toString()}');
    }
  }

  /// Load available offerings
  Future<void> _loadOfferings() async {
    try {
      _offerings = await _revenueCatService.getOfferings();
      notifyListeners();
    } catch (e) {
      _setError('Failed to load offerings: ${e.toString()}');
    }
  }

  /// Purchase a package
  Future<bool> purchasePackage(Package package) async {
    _setLoading(true);

    try {
      final customerInfo = await _revenueCatService.purchasePackage(package);
      if (customerInfo != null) {
        _customerInfo = customerInfo;
        // Double-check premium status with RevenueCat after purchase
        await _checkSubscriptionStatus();
        _clearError();
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _setError('Purchase failed: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Restore purchases
  Future<bool> restorePurchases() async {
    _setLoading(true);

    try {
      _customerInfo = await _revenueCatService.restorePurchases();
      // Refresh premium status after restore
      await _checkSubscriptionStatus();
      _clearError();
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to restore purchases: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Refresh subscription status
  Future<void> refreshSubscriptionStatus() async {
    await _checkSubscriptionStatus();
  }

  /// Check if user can access premium features
  bool canAccessPremiumFeatures() {
    return _isProUser;
  }

  /// Get current offering packages
  List<Package> getAvailablePackages() {
    if (_offerings?.current == null) {
      return [];
    }

    final packages = <Package>[];
    final offering = _offerings!.current!;

    // Add packages in order of preference
    if (offering.lifetime != null) {
      packages.add(offering.lifetime!);
    }
    if (offering.annual != null) {
      packages.add(offering.annual!);
    }
    if (offering.monthly != null) {
      packages.add(offering.monthly!);
    }
    if (offering.weekly != null) {
      packages.add(offering.weekly!);
    }

    // Add any other available packages
    for (final package in offering.availablePackages) {
      if (!packages.contains(package)) {
        packages.add(package);
      }
    }

    return packages;
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _clearError();
  }
}
