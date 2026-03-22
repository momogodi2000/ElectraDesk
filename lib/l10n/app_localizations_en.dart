// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'ElectraDesk';

  @override
  String get appFullName => 'Retail Store Management';

  @override
  String get login => 'Login';

  @override
  String get logout => 'Logout';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get pos => 'Point of Sale';

  @override
  String get stock => 'Stock';

  @override
  String get products => 'Products';

  @override
  String get clients => 'Clients';

  @override
  String get suppliers => 'Suppliers';

  @override
  String get purchaseOrders => 'Purchase Orders';

  @override
  String get promotions => 'Promotions';

  @override
  String get warehouses => 'Warehouses';

  @override
  String get expenses => 'Expenses';

  @override
  String get cash => 'Cash';

  @override
  String get accounting => 'Accounting';

  @override
  String get backup => 'Backup';

  @override
  String get settings => 'Settings';

  @override
  String get welcome => 'Welcome to ElectraDesk';

  @override
  String lowStockWarning(int count) {
    return '$count product(s) low on stock';
  }

  @override
  String get viewStock => 'View stock';

  @override
  String get salesToday => 'Today\'s revenue';

  @override
  String get salesCountToday => 'Today\'s sales';

  @override
  String get monthExpenses => 'Month expenses';

  @override
  String get closed => 'Closed';

  @override
  String get noClient => 'No client';

  @override
  String get noSale => 'No sales for the period';

  @override
  String salesCount(int count) {
    return 'Sales ($count)';
  }

  @override
  String get revenue => 'Revenue (period)';

  @override
  String get exportExcel => 'Export to Excel';

  @override
  String get printReport => 'Print report';

  @override
  String get theme => 'App theme';

  @override
  String get language => 'Language';

  @override
  String get keyboard => 'Keyboard';

  @override
  String get appVirtualKeyboard => 'App virtual keyboard';

  @override
  String get deviceKeyboard => 'Device keyboard';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get system => 'System';
}
