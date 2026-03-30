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
  String get loginTagline => 'Manage your business with confidence';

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

  @override
  String get lowStock => 'Low stock';

  @override
  String get cashBalance => 'Cash balance';

  @override
  String get newClient => 'New client';

  @override
  String get editClient => 'Edit client';

  @override
  String get nameRequired => 'Name *';

  @override
  String get required => 'Required';

  @override
  String get requiredField => 'Required';

  @override
  String get phone => 'Phone';

  @override
  String get email => 'Email';

  @override
  String get address => 'Address';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get search => 'Search...';

  @override
  String get modify => 'Modify';

  @override
  String get delete => 'Delete';

  @override
  String get loyaltyHistory => 'Loyalty / History';

  @override
  String get deleteClient => 'Delete client';

  @override
  String deleteClientConfirm(String name) {
    return 'Delete $name?';
  }

  @override
  String get loyalty => 'Loyalty';

  @override
  String get transactionHistory => 'Transaction history';

  @override
  String get noTransaction => 'No transaction';

  @override
  String get close => 'Close';

  @override
  String get wrongCredentials => 'Invalid credentials';

  @override
  String get identifier => 'Identifier';

  @override
  String get password => 'Password';

  @override
  String get signIn => 'Sign in';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get forgotPasswordTitle => 'Reset password';

  @override
  String get forgotPasswordDescription =>
      'Enter your identifier and the reset code configured during setup.';

  @override
  String get resetCode => 'Reset code';

  @override
  String get resetCodeHint => 'Code set during configuration';

  @override
  String get newPassword => 'New password';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get resetPassword => 'Reset';

  @override
  String get resetCodeSetup => 'Password reset code';

  @override
  String get resetCodeSetupHint =>
      'Keep this code to recover access if forgotten';

  @override
  String get passwordResetSuccess => 'Password reset successfully';

  @override
  String get invalidResetCode => 'Incorrect reset code';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get securityQuestionsNotConfigured =>
      'User not found or security questions are not configured.';

  @override
  String get securityVerificationFailed =>
      'Verification failed. Please answer at least 2 questions correctly.';

  @override
  String get answerTwoOfThreeQuestions =>
      'Answer at least 2 out of 3 questions correctly.';

  @override
  String get securityQuestionsDistinctRequired =>
      'Please choose 3 distinct security questions.';

  @override
  String get securityAnswersRequired =>
      'Please provide all 3 security answers.';

  @override
  String get chooseSecurityQuestion => 'Choose a question';

  @override
  String get yourAnswer => 'Your answer';

  @override
  String get securityQuestionsTitle => 'Security questions';

  @override
  String get securityQuestionsDescription =>
      'These questions allow you to recover your password if you forget it.';

  @override
  String get networkConfiguration => 'Network configuration';

  @override
  String get machineMode => 'Machine operating mode:';

  @override
  String get masterModeTitle => 'MASTER mode (Primary)';

  @override
  String get masterModeSubtitle => 'Hosts the local database';

  @override
  String get clientModeTitle => 'CLIENT mode (Secondary)';

  @override
  String get clientModeSubtitle => 'Connects to a MASTER machine';

  @override
  String get masterIpAddress => 'MASTER IP address';

  @override
  String get masterIpRequired => 'MASTER IP is required in client mode.';

  @override
  String get masterPort => 'MASTER port';

  @override
  String get invalidPort => 'Invalid port';

  @override
  String get sharedToken => 'Shared token';

  @override
  String get sharedTokenHint => 'LAN security token (min. 8 characters)';

  @override
  String get sharedTokenMinLength =>
      'Shared token must contain at least 8 characters.';

  @override
  String get deviceName => 'Device name';

  @override
  String get backToLogin => 'Back to login';

  @override
  String get initialSetup => 'Initial setup';

  @override
  String get setupDescription => 'Configure your store in a few steps';

  @override
  String get setupStep1 => 'Store';

  @override
  String get setupStep2 => 'Business';

  @override
  String get setupStep3 => 'Administrator';

  @override
  String get previous => 'Previous';

  @override
  String get next => 'Next';

  @override
  String get country => 'Country';

  @override
  String get rccm => 'RCCM (registration)';

  @override
  String get vat => 'VAT (optional)';

  @override
  String get chooseLogo => 'Choose logo';

  @override
  String get shopName => 'Store name *';

  @override
  String get shopAddress => 'Store address';

  @override
  String get shopPhone => 'Store phone';

  @override
  String get advancedOptions => 'Advanced options';

  @override
  String get shopEmail => 'Store email';

  @override
  String get niuNif => 'Tax ID (NIU/NIF)';

  @override
  String get logoReceipt => 'Logo (receipt)';

  @override
  String get logoSelected => 'Logo selected';

  @override
  String get adminName => 'Administrator name';

  @override
  String get loginId => 'Login ID';

  @override
  String get minChars => 'Minimum 6 characters';

  @override
  String get configure => 'Configure';

  @override
  String get shopInfo => 'Store information';

  @override
  String get dailyReport => 'Daily report';

  @override
  String get dailyReportSubtitle => 'Email (optional), Google Drive';

  @override
  String get choose => 'Choose';

  @override
  String get newLogo => 'New logo';

  @override
  String get currentLogo => 'Current logo';

  @override
  String get pointOfSale => 'Point of sale';

  @override
  String get error => 'Error';

  @override
  String get logoReceiptShort => 'Logo (receipt)';

  @override
  String get noProductStock => 'No product in stock';

  @override
  String get noMovement => 'No movement';

  @override
  String get loadMore => 'Load more';

  @override
  String get searchProduct => 'Search product...';

  @override
  String get cart => 'Cart';

  @override
  String get emptyCart => 'Empty cart';

  @override
  String get optionalClient => 'Client (optional)';

  @override
  String get noClientOption => '-- None --';

  @override
  String get promoCode => 'Promo code';

  @override
  String get validateSale => 'Validate sale';

  @override
  String get noProduct => 'No product';

  @override
  String get addProduct => 'Add product';

  @override
  String get stockManagement => 'Stock Management';

  @override
  String get stockEntry => 'Stock entry';

  @override
  String get inventory => 'Inventory';

  @override
  String get movements => 'Movements';

  @override
  String get stockEntryTitle => 'Stock entry';

  @override
  String get quantity => 'Quantity *';

  @override
  String get reason => 'Reason (e.g. Supplier receipt)';

  @override
  String get validate => 'Validate';

  @override
  String get noSupplier => 'No supplier';

  @override
  String get newSupplier => 'New supplier';

  @override
  String get editSupplier => 'Edit supplier';

  @override
  String get deleteSupplier => 'Delete supplier';

  @override
  String deleteSupplierConfirm(String name) {
    return 'Delete $name?';
  }

  @override
  String get paymentTerms => 'Payment terms';

  @override
  String get noExpense => 'No expense';

  @override
  String get newExpense => 'New expense';

  @override
  String get editExpense => 'Edit';

  @override
  String get deleteExpense => 'Delete expense';

  @override
  String get category => 'Category *';

  @override
  String get amountFcfa => 'Amount (FCFA) *';

  @override
  String get details => 'Details / Notes';

  @override
  String get optional => 'Optional';

  @override
  String get date => 'Date';

  @override
  String get invalidNumber => 'Invalid number';

  @override
  String get noPromotion => 'No promotion';

  @override
  String get newPromotion => 'New promotion';

  @override
  String get editPromotion => 'Edit';

  @override
  String get deletePromotion => 'Delete promotion';

  @override
  String deletePromotionConfirm(String code) {
    return 'Delete code \"$code\"?';
  }

  @override
  String get code => 'Code *';

  @override
  String get type => 'Type';

  @override
  String get percentage => 'Percentage';

  @override
  String get fixedAmount => 'Fixed amount';

  @override
  String get percentageLabel => 'Percentage (%)';

  @override
  String get start => 'Start';

  @override
  String get end => 'End';

  @override
  String get notConnected => 'Not connected';

  @override
  String get offlineLocalOnly => 'Offline mode - Local data only';

  @override
  String get mainSection => 'MAIN';

  @override
  String get lanClientOffline => 'CLIENT OFFLINE';

  @override
  String lanMasterChip(int port) {
    return 'MASTER:$port';
  }

  @override
  String lanClientChip(String ip, int port) {
    return 'CLIENT:$ip:$port';
  }
}
