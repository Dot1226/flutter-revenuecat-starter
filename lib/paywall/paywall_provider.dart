import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import '../purchases/purchase_manager.dart';

/// State management for the paywall screen.
/// Use with Provider, Riverpod, or any ChangeNotifier-compatible solution.
class PaywallProvider extends ChangeNotifier {
  final PurchaseManager _manager = PurchaseManager();

  List<Package> _packages = [];
  Package? _selectedPackage;
  bool _isLoading = false;
  bool _isPurchasing = false;
  String? _error;
  bool _purchased = false;

  List<Package> get packages => _packages;
  Package? get selectedPackage => _selectedPackage;
  bool get isLoading => _isLoading;
  bool get isPurchasing => _isPurchasing;
  String? get error => _error;
  bool get purchased => _purchased;

  String get ctaLabel {
    if (_selectedPackage == null) return 'Select a Plan';
    final intro = _selectedPackage!.storeProduct.introductoryPrice;
    if (intro != null && intro.price == 0) {
      return 'Start Free Trial';
    }
    return 'Subscribe';
  }

  String? get trialDescription {
    final intro = _selectedPackage?.storeProduct.introductoryPrice;
    if (intro == null || intro.price != 0) return null;
    return '${intro.periodNumberOfUnits} ${_periodLabel(intro.periodUnit)} free, then '
        '${_selectedPackage!.localizedPriceString}. Cancel anytime.';
  }

  // ─── Load ─────────────────────────────────────────────────────────────

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    _packages = await _manager.getPackages();

    // Pre-select annual if available
    _selectedPackage = _packages.firstWhere(
      (p) => p.packageType == PackageType.annual,
      orElse: () => _packages.isNotEmpty ? _packages.first : throw StateError('No packages'),
    );

    _isLoading = false;
    notifyListeners();
  }

  void selectPackage(Package package) {
    _selectedPackage = package;
    notifyListeners();
  }

  // ─── Purchase ─────────────────────────────────────────────────────────

  Future<void> purchase() async {
    if (_selectedPackage == null || _isPurchasing) return;

    _isPurchasing = true;
    _error = null;
    notifyListeners();

    final result = await _manager.purchase(_selectedPackage!);

    _isPurchasing = false;

    if (result.cancelled) {
      notifyListeners();
      return;
    }

    if (result.success) {
      _purchased = true;
    } else {
      _error = result.error ?? 'Purchase failed. Please try again.';
    }

    notifyListeners();
  }

  // ─── Restore ──────────────────────────────────────────────────────────

  Future<void> restore() async {
    _isPurchasing = true;
    _error = null;
    notifyListeners();

    final result = await _manager.restore();

    _isPurchasing = false;

    if (result.success) {
      _purchased = true;
    } else {
      _error = result.error ?? 'No active subscription found for this account.';
    }

    notifyListeners();
  }

  // ─── Helpers ──────────────────────────────────────────────────────────

  String _periodLabel(PeriodUnit unit) {
    switch (unit) {
      case PeriodUnit.day: return 'day';
      case PeriodUnit.week: return 'week';
      case PeriodUnit.month: return 'month';
      case PeriodUnit.year: return 'year';
      default: return 'period';
    }
  }
}
