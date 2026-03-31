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
  String get reset => 'Reset';

  @override
  String get refresh => 'Refresh';

  @override
  String get success => 'Success';

  @override
  String get forbidden => 'Forbidden';

  @override
  String get manageUsers => 'User management';

  @override
  String get position => 'Position';

  @override
  String get role => 'Role';

  @override
  String get active => 'Active';

  @override
  String get inactive => 'Inactive';

  @override
  String get edit => 'Edit';

  @override
  String deleteUserConfirm(String name) {
    return 'Delete $name?';
  }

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
  String get filter => 'Filter';

  @override
  String get sales => 'Sales';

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
  String accountingExportSuccess(String path) {
    return 'Excel export successful: $path';
  }

  @override
  String get backupExportDialogTitle => 'Export backup';

  @override
  String get backupImportDialogTitle => 'Select restore file';

  @override
  String backupExportSuccess(String path) {
    return 'Backup exported to $path';
  }

  @override
  String get backupExportTitle => 'Export data backup';

  @override
  String get backupExportDescription =>
      'Save a copy of your local database in a .db file.';

  @override
  String get backupExport => 'Export';

  @override
  String get backupRestoreTitle => 'Restore data backup';

  @override
  String get backupRestoreDescription =>
      'Replace current data with a previous backup file.';

  @override
  String get backupRestore => 'Restore';

  @override
  String get backupRestoreWarning =>
      'This operation will replace all current data. Continue?';

  @override
  String get backupRestoreDone =>
      'Restore completed. Please restart the application.';

  @override
  String get cashNoOpenSession => 'No open cash session';

  @override
  String get cashOpenSessionHint =>
      'Open a session to start recording cash operations.';

  @override
  String get cashOpenSession => 'Cash session is open';

  @override
  String get cashOpenedAt => 'Opened at';

  @override
  String get cashOpen => 'Open cash';

  @override
  String get cashClose => 'Close cash';

  @override
  String get cashOpeningBalance => 'Opening balance';

  @override
  String get cashClosingBalance => 'Closing balance';

  @override
  String get cashNoMovement => 'No movement for this session';

  @override
  String get posScanNotFound => 'No product found for this scanned code.';

  @override
  String posScanAdded(String name, String price, int elapsedMs) {
    return '$name added ($price) - ${elapsedMs}ms';
  }

  @override
  String get posScanHint => 'Scan barcode / QR then press Enter';

  @override
  String get posScanModeActive => 'Continuous scanner mode enabled';

  @override
  String get posCameraFallback => 'Camera fallback';

  @override
  String get posScannedCode => 'Scanned code';

  @override
  String posMaxDiscount(String amount) {
    return 'Maximum discount: $amount';
  }

  @override
  String get posPointsToUse => 'Points to use';

  @override
  String posClientPoints(String name, int points) {
    return '$name: $points pts';
  }

  @override
  String posClientOption(String name, String suffix) {
    return '$name$suffix';
  }

  @override
  String posPointsSuffix(int points) {
    return ' ($points pts)';
  }

  @override
  String posDiscountAmount(String amount) {
    return 'Discount: $amount';
  }

  @override
  String posPointsApplied(int points, String amount) {
    return '$points points applied - $amount';
  }

  @override
  String get posPromoInvalid => 'Promo code is invalid or expired';

  @override
  String posPromoApplied(String code) {
    return 'Promo applied: $code';
  }

  @override
  String get posSaleValidated => 'Sale validated';

  @override
  String posInvoiceSummary(String invoiceNumber, String total) {
    return 'Invoice $invoiceNumber\nTotal: $total\n\nPrint ticket?';
  }

  @override
  String get posPrintTicket => 'Print ticket';

  @override
  String get posPrintThermal => 'Thermal print';

  @override
  String get posPrintA4 => 'A4 print';

  @override
  String get posNoDefaultPrinter => 'No default printer configured';

  @override
  String posDefaultPrinter(String name) {
    return 'Default printer: $name';
  }

  @override
  String posSaleDone(String invoiceNumber, String total) {
    return 'Sale confirmed - $invoiceNumber - $total';
  }

  @override
  String posLoyaltyApplied(int points, String amount) {
    return '$points pts - $amount applied';
  }

  @override
  String posLoyaltyUnused(int points) {
    return '$points pts - unused';
  }

  @override
  String get posRemove => 'Remove';

  @override
  String get posUsePoints => 'Use points';

  @override
  String get posApply => 'Apply';

  @override
  String get posPaymentMode => 'Payment mode';

  @override
  String get posSubtotal => 'Subtotal';

  @override
  String get posDiscount => 'Discount';

  @override
  String get posTotal => 'Total';

  @override
  String get posPaymentCash => 'Cash';

  @override
  String get posPaymentMomo => 'MTN Mobile Money';

  @override
  String get posPaymentOrange => 'Orange Money';

  @override
  String get posPaymentTransfer => 'Bank transfer';

  @override
  String get posPaymentCredit => 'Credit';

  @override
  String get reportEmailTitle => 'Email configuration (SMTP)';

  @override
  String get reportEmailSubtitle =>
      'Optional. Enable only if you want reports by email.';

  @override
  String get reportEnableEmail => 'Enable email sending';

  @override
  String get reportSmtpHost => 'SMTP host';

  @override
  String get reportSmtpPort => 'SMTP port';

  @override
  String get reportSmtpUser => 'SMTP username';

  @override
  String get reportTls => 'TLS';

  @override
  String get reportRecipient => 'Recipient email';

  @override
  String get reportDriveTitle => 'Google Drive backup';

  @override
  String get reportDriveSubtitle =>
      'Optional cloud copy of generated daily reports.';

  @override
  String get reportEnableDrive => 'Enable Google Drive backup';

  @override
  String get reportGoogleConnected => 'Connected to Google';

  @override
  String get reportGoogleConnect => 'Connect Google';

  @override
  String get reportGoogleDisconnect => 'Disconnect Google';

  @override
  String get reportScheduleTitle => 'Scheduled report';

  @override
  String get reportScheduleSubtitle =>
      'Generate and deliver report at a fixed time every day.';

  @override
  String get reportScheduleEnable => 'Enable scheduled report';

  @override
  String get reportScheduleTime => 'Time (HH:mm)';

  @override
  String get reportSettingsSaved => 'Settings saved';

  @override
  String get reportRunTest => 'Run test (today report)';

  @override
  String get setupPrintingTitle => 'Printing configuration';

  @override
  String get setupRefreshPrinters => 'Refresh printers';

  @override
  String setupPrinterDetected(int count) {
    return '$count printer(s) detected';
  }

  @override
  String get setupNoPrinterDetected => 'No printer detected on this machine';

  @override
  String get setupDefaultTicketFormat => 'Default ticket format';

  @override
  String get setupThermalPrinter => 'Default thermal printer';

  @override
  String get setupA4Printer => 'Default A4 printer';

  @override
  String get setupNoPrinterSelected => 'No printer selected';

  @override
  String get setupLanDiagnostics => 'Run LAN diagnostics';

  @override
  String get setupLanDiagnosticMasterBypass =>
      'MASTER mode selected: diagnostics not required.';

  @override
  String get setupLanDiagnosticUnreachable =>
      'MASTER unreachable. Check IP/port/network.';

  @override
  String get setupLanDiagnosticTokenInvalid =>
      'MASTER reachable but token/role validation failed.';

  @override
  String get setupLanDiagnosticSuccess =>
      'Connection to MASTER is healthy and authenticated.';

  @override
  String get setupBusinessAdvancedTitle => 'Business advanced settings';

  @override
  String get setupInvoicePrefix => 'Invoice prefix';

  @override
  String get setupInvoiceStartNumber => 'First invoice number';

  @override
  String get setupTaxRate => 'Default tax rate (%)';

  @override
  String get setupBackupSchedule => 'Backup schedule (HH:mm)';

  @override
  String get setupOpeningHour => 'Opening hour (HH:mm)';

  @override
  String get setupClosingHour => 'Closing hour (HH:mm)';

  @override
  String get setupTimezone => 'Store timezone';

  @override
  String get setupRolePolicyTitle => 'Role policy matrix';

  @override
  String get setupRolePolicySubtitle =>
      'Define what each role is allowed to do.';

  @override
  String get setupPolicyManageUsers => 'Manage users';

  @override
  String get setupPolicyManageProducts => 'Manage products';

  @override
  String get setupPolicyManageStock => 'Manage stock';

  @override
  String get setupPolicyManageSales => 'Create and validate sales';

  @override
  String get setupPolicyViewAccounting => 'View accounting';

  @override
  String get setupPolicyManageSettings => 'Manage settings';

  @override
  String get userGuideTitle => 'User Guide';

  @override
  String get userGuideSubtitle =>
      'Detailed help for setup, authentication, POS, LAN mode and backups.';

  @override
  String get guideOverviewTitle => 'Overview';

  @override
  String get guideOverviewBody =>
      'ElectraDesk helps manage products, sales, stock, expenses, customers and reports from one desktop interface.';

  @override
  String get guideSetupTitle => 'Initial setup';

  @override
  String get guideSetupBody =>
      'Complete all setup steps: store info, business options, printing defaults, admin account, security questions and LAN mode.';

  @override
  String get guideAuthTitle => 'Authentication and roles';

  @override
  String get guideAuthBody =>
      'Users sign in with login/password. Admins can recover access through security questions and manage role-based permissions.';

  @override
  String get guidePosTitle => 'POS and printing';

  @override
  String get guidePosBody =>
      'At checkout, choose thermal or A4 ticket, preview before printing and use configured default printers for faster operations.';

  @override
  String get guideLanTitle => 'LAN Master/Client';

  @override
  String get guideLanBody =>
      'MASTER hosts SQLite and local API. CLIENT devices connect via IP/token and use synchronized data over local network.';

  @override
  String get guideBackupTitle => 'Backup and restore';

  @override
  String get guideBackupBody =>
      'Export regular backups, test restore safely, and keep at least one external copy to protect business continuity.';

  @override
  String get guideDownload => 'Download PDF guide';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageFrench => 'French';

  @override
  String reportTestSuccess(bool emailSent, bool driveBackedUp) {
    return 'Report sent (Email: $emailSent, Drive: $driveBackedUp)';
  }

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
