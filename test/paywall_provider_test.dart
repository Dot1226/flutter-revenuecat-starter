import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_revenuecat_starter/paywall/paywall_provider.dart';

/// Tests for PaywallProvider state logic that doesn't require
/// a live RevenueCat connection. Purchase/restore flows require
/// integration testing against sandbox environments.
void main() {
  group('PaywallProvider initial state', () {
    test('starts in non-loading, non-purchasing state', () {
      final provider = PaywallProvider();
      expect(provider.isLoading, isFalse);
      expect(provider.isPurchasing, isFalse);
      expect(provider.packages, isEmpty);
      expect(provider.selectedPackage, isNull);
      expect(provider.error, isNull);
      expect(provider.purchased, isFalse);
    });

    test('ctaLabel returns "Select a Plan" when no package selected', () {
      final provider = PaywallProvider();
      expect(provider.ctaLabel, equals('Select a Plan'));
    });

    test('trialDescription is null when no package selected', () {
      final provider = PaywallProvider();
      expect(provider.trialDescription, isNull);
    });
  });

  group('PaywallProvider error state', () {
    test('error is null by default', () {
      final provider = PaywallProvider();
      expect(provider.error, isNull);
    });
  });
}
