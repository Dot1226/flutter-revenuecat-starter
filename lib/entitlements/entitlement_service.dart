import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// Lightweight entitlement gate for Flutter.
/// Handles cache vs network, trial detection, and expiration checks.
class EntitlementService {
  static const String _entitlementId = 'pro';

  // ─── Check ────────────────────────────────────────────────────────────

  /// Network-verified check. Use before granting access to content.
  static Future<bool> isActive() async {
    try {
      final info = await Purchases.getCustomerInfo();
      return info.entitlements.active.containsKey(_entitlementId);
    } on PlatformException catch (e) {
      print('[EntitlementService] Check failed: ${e.message}');
      return false;
    }
  }

  /// Returns full entitlement info for period type, expiry, etc.
  static Future<EntitlementInfo?> getEntitlement() async {
    try {
      final info = await Purchases.getCustomerInfo();
      return info.entitlements.all[_entitlementId];
    } on PlatformException {
      return null;
    }
  }

  /// True if user is in a free trial period.
  static Future<bool> isInTrial() async {
    final entitlement = await getEntitlement();
    return entitlement?.periodType == PeriodType.trial;
  }

  /// Expiration date if subscription is set to cancel (not renew).
  static Future<DateTime?> expirationDate() async {
    final entitlement = await getEntitlement();
    if (entitlement == null || entitlement.willRenew) return null;
    return entitlement.expirationDate;
  }
}

// ─── Flutter Widget Gate ──────────────────────────────────────────────────────

/// Wrap any widget with an entitlement gate.
/// Shows a loading state while checking, then content or fallback.
///
/// Usage:
/// EntitlementGate(
///   pro: () => ProFeatureWidget(),
///   fallback: () => PaywallScreen(),
/// )
class EntitlementGate extends StatefulWidget {
  final Widget Function() pro;
  final Widget Function() fallback;
  final Widget? loading;

  const EntitlementGate({
    super.key,
    required this.pro,
    required this.fallback,
    this.loading,
  });

  @override
  State<EntitlementGate> createState() => _EntitlementGateState();
}

class _EntitlementGateState extends State<EntitlementGate> {
  bool? _isActive;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final active = await EntitlementService.isActive();
    if (mounted) setState(() => _isActive = active);
  }

  @override
  Widget build(BuildContext context) {
    if (_isActive == null) {
      return widget.loading ??
          const Center(child: CircularProgressIndicator());
    }
    return _isActive! ? widget.pro() : widget.fallback();
  }
}
