import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/features/pos/data/pos_service.dart';

void main() {
  group('PosCartItem', () {
    test('total computes unitPrice * qty', () {
      final item = PosCartItem(
        productId: 1,
        ref: 'REF001',
        designation: 'Test Product',
        unitPrice: 1000,
        qty: 3,
      );
      expect(item.total, 3000);
    });

    test('total updates when qty changes', () {
      final item = PosCartItem(
        productId: 1,
        ref: 'REF001',
        designation: 'Test',
        unitPrice: 500,
        qty: 2,
      );
      expect(item.total, 1000);
      item.qty = 5;
      expect(item.total, 2500);
    });
  });
}
