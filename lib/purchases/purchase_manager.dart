import 'dart:io';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// Central purchase coordinator for Flutter + RevenueCat.
/// Manages offerings, purchases, and restores across iOS, Android, and web.
class PurchaseManager {
  static final PurchaseManager _instance = PurchaseManager._internal();
  factory PurchaseManager() => _instance;
  PurchaseManager._internal();

  // Entitlement ID — must match exactly what's in your RC dashboard
  static const String _entitlementId = 'pro';

  // ─── Configuration ───────────────────────────────────────────────────────

  /// Call this in main() before runApp().
  static Future<void> configure() async {
    await Purchases.setLogLevel(LogLevel.debug); // remove in production

    final PurchasesConfiguration config;

    if (Platform.isIOS || Platform.isMacOS) {
      config = PurchasesConfiguration('appl_YOUR_IOS_API_KEY');
    } else if (Platform.isAndroid) {
      config = PurchasesConfiguration('goog_YOUR_ANDROID_API_KEY');
    } else {
      // Flutter web — requires Web Billing setup in RC dashboard
      config = PurchasesConfiguration('rcb_YOUR_WEB_API_KEY');
    }

    await Purchases.configure(config);

    // Listen for subscription changes pushed from the server
    Purchases.addCustomerInfoUpdateListener(_onCustomerInfoUpdated);
  }

  static void _onCustomerInfoUpdated(CustomerInfo info) {
    // Broadcast to your state management layer
    // e.g. notifyListeners(), emit to stream, update Provider
    final isActive = info.entitlements.active.containsKey(_entitlementId);
    print('[PurchaseManager] Subscription update: isPro=$isActive');
  }

  // ─── Offerings ───────────────────────────────────────────────────────────

  /// Load available packages. RevenueCat returns the experiment variant
  /// for this user automatically — no extra code needed.
  Future<List<Package>> getPackages() async {
    try {
      final offerings = await Purchases.getOfferings();
      final packages = offerings.current?.availablePackages ?? [];

      // Sort: annual first
      packages.sort((a, b) {
        const order = [PackageType.annual, PackageType.monthly, PackageType.weekly];
        return order.indexOf(a.packageType).compareTo(order.indexOf(b.packageType));
      });

      return packages;
    } on PlatformException catch (e) {
      print('[PurchaseManager] Failed to load offerings: ${e.message}');
      return [];
    }
  }

  // ─── Purchase ────────────────────────────────────────────────────────────

  /// Returns true if the user now has an active entitlement.
  Future<PurchaseResult> purchase(Package package) async {
    try {
      final customerInfo = await Purchases.purchasePackage(package);
      final isActive = customerInfo.entitlements.active.containsKey(_entitlementId);
      return PurchaseResult(success: isActive, customerInfo: customerInfo);
    } on PlatformException catch (e) {
      final errorCode = PurchasesErrorHelper.getErrorCode(e);

      if (errorCode == PurchasesErrorCode.purchaseCancelledError) {
        return PurchaseResult(cancelled: true);
      }

      return PurchaseResult(
        success: false,
        error: _friendlyError(errorCode),
      );
    }
  }

  // ─── Restore ─────────────────────────────────────────────────────────────

  Future<PurchaseResult> restore() async {
    try {
      final customerInfo = await Purchases.restorePurchases();
      final isActive = customerInfo.entitlements.active.containsKey(_entitlementId);
      return PurchaseResult(success: isActive, customerInfo: customerInfo);
    } on PlatformException catch (e) {
      return PurchaseResult(
        success: false,
        error: 'Restore failed: ${e.message}',
      );
    }
  }

  // ─── Entitlement Check ───────────────────────────────────────────────────

  /// Network-verified entitlement check.
  /// Use before granting access to gated content.
  Future<bool> isEntitled() async {
    try {
      final customerInfo = await Purchases.getCustomerInfo();
      return customerInfo.entitlements.active.containsKey(_entitlementId);
    } on PlatformException catch (e) {
      print('[PurchaseManager] Entitlement check failed, using cache: $e');
      return false;
    }
  }

  // ─── Error Strings ───────────────────────────────────────────────────────

  String _friendlyError(PurchasesErrorCode code) {
    switch (code) {
      case PurchasesErrorCode.networkError:
        return 'No connection. Check your network and try again.';
      case PurchasesErrorCode.notAllowedError:
        return 'Purchases are not allowed on this device.';
      case PurchasesErrorCode.paymentPendingError:
        return 'Your payment is pending. Check your payment method.';
      case PurchasesErrorCode.productAlreadyPurchasedError:
        return 'Already purchased. Try restoring your purchases.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}

// ─── Result Type ─────────────────────────────────────────────────────────────

class PurchaseResult {
  final bool success;
  final bool cancelled;
  final String? error;
  final CustomerInfo? customerInfo;

  const PurchaseResult({
    this.success = false,
    this.cancelled = false,
    this.error,
    this.customerInfo,
  });

  bool get hasError => error != null;
}
