import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';

void main() {
  group('CurrencyFormatter', () {
    test('formatXaf formats positive amounts', () {
      expect(CurrencyFormatter.formatXaf(0), contains('0'));
      expect(CurrencyFormatter.formatXaf(1000), contains('1'));
      expect(CurrencyFormatter.formatXaf(50000), contains('50'));
      expect(CurrencyFormatter.formatXaf(1000000), contains('1'));
    });

    test('formatXaf uses FCFA symbol', () {
      expect(CurrencyFormatter.formatXaf(100), contains('FCFA'));
    });

    test('format with custom symbol', () {
      final result = CurrencyFormatter.format(100, symbol: 'XAF');
      expect(result, contains('XAF'));
    });
  });
}
