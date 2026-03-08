import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_revenuecat_starter/purchases/purchase_manager.dart';

void main() {
  group('PurchaseResult', () {
    test('success result is correctly flagged', () {
      const result = PurchaseResult(success: true);
      expect(result.success, isTrue);
      expect(result.cancelled, isFalse);
      expect(result.hasError, isFalse);
    });

    test('cancelled result is not a success or error', () {
      const result = PurchaseResult(cancelled: true);
      expect(result.success, isFalse);
      expect(result.cancelled, isTrue);
      expect(result.hasError, isFalse);
    });

    test('error result sets hasError and message', () {
      const result = PurchaseResult(
        success: false,
        error: 'No connection. Check your network and try again.',
      );
      expect(result.success, isFalse);
      expect(result.hasError, isTrue);
      expect(result.error, contains('connection'));
    });

    test('default result is not success, not cancelled, no error', () {
      const result = PurchaseResult();
      expect(result.success, isFalse);
      expect(result.cancelled, isFalse);
      expect(result.hasError, isFalse);
    });
  });
}
