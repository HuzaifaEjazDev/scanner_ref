import 'dart:io';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:sign_docs/constants/constants.dart';

class RevenueCatService {
  static final RevenueCatService _instance = RevenueCatService._internal();
  factory RevenueCatService() => _instance;
  RevenueCatService._internal();

  static const String proEntitlementId = 'pro';

  bool _isConfigured = false;

  /// Initialize RevenueCat
  Future<void> initialize() async {
    if (_isConfigured) return;

    try {
      late PurchasesConfiguration configuration;

      if (Platform.isIOS) {
        configuration = PurchasesConfiguration(appleRevenuecatKey);
      } else if (Platform.isAndroid) {
        configuration = PurchasesConfiguration(googleRevenuecatKey);
      } else {
        throw UnsupportedError('Platform not supported');
      }

      await Purchases.configure(configuration);
      await Purchases.enableAdServicesAttributionTokenCollection();

      _isConfigured = true;

      // Enable debug logs in debug mode
      if (!const bool.fromEnvironment('dart.vm.product')) {
        await Purchases.setLogLevel(LogLevel.debug);
      }
    } catch (e) {
      throw Exception('Failed to initialize RevenueCat: $e');
    }
  }

  /// Get available offerings
  Future<Offerings?> getOfferings() async {
    try {
      final offerings = await Purchases.getOfferings();
      return offerings;
    } catch (e) {
      print('Error getting offerings: $e');
      return null;
    }
  }

  /// Purchase a package
  Future<CustomerInfo?> purchasePackage(Package package) async {
    try {
      final purchaserInfo = await Purchases.purchasePackage(package);
      return purchaserInfo;
    } catch (e) {
      if (e is PlatformException) {
        final errorCode = PurchasesErrorHelper.getErrorCode(e);
        if (errorCode == PurchasesErrorCode.purchaseCancelledError) {
          print('Purchase was cancelled');
        } else if (errorCode == PurchasesErrorCode.purchaseNotAllowedError) {
          print('Purchase not allowed');
        } else {
          print('Purchase error: $e');
        }
      }
      rethrow;
    }
  }

  /// Restore purchases
  Future<CustomerInfo> restorePurchases() async {
    try {
      final customerInfo = await Purchases.restorePurchases();
      return customerInfo;
    } catch (e) {
      throw Exception('Failed to restore purchases: $e');
    }
  }

  /// Get customer info
  Future<CustomerInfo> getCustomerInfo() async {
    try {
      final customerInfo = await Purchases.getCustomerInfo();
      return customerInfo;
    } catch (e) {
      throw Exception('Failed to get customer info: $e');
    }
  }

  /// Check if user has pro entitlement
  Future<bool> hasProEntitlement() async {
    try {
      final customerInfo = await getCustomerInfo();
      return customerInfo.entitlements.active.isNotEmpty;
    } catch (e) {
      print('Error checking pro entitlement: $e');
      return false;
    }
  }

  /// Check if user has any active entitlement
  Future<bool> hasActiveEntitlement() async {
    try {
      final customerInfo = await getCustomerInfo();
      return customerInfo.entitlements.active.isNotEmpty;
    } catch (e) {
      print('Error checking active entitlements: $e');
      return false;
    }
  }

  /// Set user ID for RevenueCat
  Future<void> setUserId(String userId) async {
    try {
      await Purchases.logIn(userId);
    } catch (e) {
      print('Error setting user ID: $e');
    }
  }

  /// Log out user
  Future<void> logOut() async {
    try {
      await Purchases.logOut();
    } catch (e) {
      print('Error logging out: $e');
    }
  }
}
