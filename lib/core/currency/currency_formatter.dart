import 'package:intl/intl.dart';

/// Formats currency for Cameroun (XAF/FCFA)
/// Separator for thousands = space
class CurrencyFormatter {
  CurrencyFormatter._();

  static final _xafFormat = NumberFormat.currency(
    locale: 'fr_CM',
    symbol: 'FCFA',
    decimalDigits: 0,
  );

  static String formatXaf(double amount) {
    return _xafFormat.format(amount);
  }

  static String format(double amount, {String symbol = 'FCFA'}) {
    return NumberFormat.currency(
      locale: 'fr_CM',
      symbol: symbol,
      decimalDigits: 0,
    ).format(amount);
  }
}
