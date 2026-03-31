import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:printing/printing.dart';

import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/config/app_data_path_service.dart';
import 'package:electradesk/core/geo/african_countries.dart';
import 'package:electradesk/core/geo/country.dart';
import 'package:electradesk/core/geo/phone_validation.dart';
import 'package:electradesk/core/theme/accent_color_provider.dart';
import 'package:electradesk/core/network/lan_client_service.dart';
import 'package:electradesk/features/auth/data/services/security_service.dart';
import 'package:electradesk/features/pos/data/pos_service.dart';
import 'package:electradesk/features/pos/services/invoice_ticket_service.dart';
import 'package:electradesk/features/setup/services/user_guide_service.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/core/security/password_policy.dart';
import 'package:electradesk/shared/widgets/app_text_field.dart';
import 'package:electradesk/shared/widgets/country_phone_field.dart';
import 'package:electradesk/shared/widgets/country_picker_dialog.dart';

/// Initial setup page - creates first admin user when no users exist.
class SetupPage extends ConsumerStatefulWidget {
  const SetupPage({super.key});

  @override
  ConsumerState<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends ConsumerState<SetupPage> {
  final _step1FormKey = GlobalKey<FormState>();
  final _step3FormKey = GlobalKey<FormState>();

  final _shopNameController = TextEditingController();
  final _shopAddressController = TextEditingController();
  final _shopPhoneController = TextEditingController();
  final _shopEmailController = TextEditingController();
  final _shopNiuController = TextEditingController();
  final _shopRccmController = TextEditingController();
  final _shopVatController = TextEditingController();
  Country _country = AfricanCountries.byCode('CM') ??
      const Country(
        name: 'Cameroun',
        nameEn: 'Cameroon',
        code: 'CM',
        dialCode: '+237',
        flag: '🇨🇲',
        phoneRegex: r'^\d{9}$',
        phoneLength: 9,
      );
  bool _shopPhoneValid = false;

  final _adminNameController = TextEditingController();
  final _loginController = TextEditingController();
  final _passwordController = TextEditingController();
  final _resetCodeController = TextEditingController();
  
  final _securityQuestion1Controller = TextEditingController();
  final _securityAnswer1Controller = TextEditingController();
  final _securityQuestion2Controller = TextEditingController();
  final _securityAnswer2Controller = TextEditingController();
  final _securityQuestion3Controller = TextEditingController();
  final _securityAnswer3Controller = TextEditingController();
  
  int _currentStep = 0;
  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _logoPath;
  String _networkMode = 'MASTER'; // 'MASTER' or 'CLIENT'
  final _masterIpController = TextEditingController();
  final _masterPortController = TextEditingController(text: '8787');
  final _sharedTokenController = TextEditingController();
  final _deviceNameController = TextEditingController();
  final _securityService = const SecurityService();
  final _userGuideService = const UserGuideService();
  final _invoiceTicketService = InvoiceTicketService();

  List<Printer> _detectedPrinters = [];
  bool _loadingPrinters = false;
  String _defaultTicketFormat = 'thermal';
  String? _thermalPrinterName;
  String? _a4PrinterName;
  String? _lanDiagnosticMessage;
  bool _diagnosingLan = false;

  final _invoicePrefixController = TextEditingController(text: 'FAC');
  final _invoiceStartNumberController = TextEditingController(text: '1');
  final _taxRateController = TextEditingController(text: '19.25');
  final _backupScheduleController = TextEditingController(text: '02:00');
  final _openingHourController = TextEditingController(text: '08:00');
  final _closingHourController = TextEditingController(text: '20:00');
  String _timezone = 'Africa/Lagos';

  final Map<String, Map<String, bool>> _rolePolicies = {
    'ADMIN': {
      'manageUsers': true,
      'manageProducts': true,
      'manageStock': true,
      'manageSales': true,
      'viewAccounting': true,
      'manageSettings': true,
    },
    'CAISSIER': {
      'manageUsers': false,
      'manageProducts': false,
      'manageStock': false,
      'manageSales': true,
      'viewAccounting': false,
      'manageSettings': false,
    },
    'USER': {
      'manageUsers': false,
      'manageProducts': false,
      'manageStock': false,
      'manageSales': false,
      'viewAccounting': false,
      'manageSettings': false,
    },
  };

  static const _totalSteps = 3;

  @override
  void initState() {
    super.initState();
    _loadPrinters();
    _loadExistingSetupConfig();
  }

  @override
  void dispose() {
    _shopNameController.dispose();
    _shopAddressController.dispose();
    _shopPhoneController.dispose();
    _shopEmailController.dispose();
    _shopNiuController.dispose();
    _shopRccmController.dispose();
    _shopVatController.dispose();
    _adminNameController.dispose();
    _loginController.dispose();
    _passwordController.dispose();
    _resetCodeController.dispose();
    _securityQuestion1Controller.dispose();
    _securityAnswer1Controller.dispose();
    _securityQuestion2Controller.dispose();
    _securityAnswer2Controller.dispose();
    _securityQuestion3Controller.dispose();
    _securityAnswer3Controller.dispose();
    _masterIpController.dispose();
    _masterPortController.dispose();
    _sharedTokenController.dispose();
    _deviceNameController.dispose();
    _invoicePrefixController.dispose();
    _invoiceStartNumberController.dispose();
    _taxRateController.dispose();
    _backupScheduleController.dispose();
    _openingHourController.dispose();
    _closingHourController.dispose();
    super.dispose();
  }

  bool _validateStep1() => _step1FormKey.currentState?.validate() ?? false;
  bool _validateStep3() => _step3FormKey.currentState?.validate() ?? false;

  void _goNext() {
    if (_currentStep == 0 && !_validateStep1()) return;
    if (_currentStep == 2) {
      _handleSetup();
      return;
    }
    setState(() => _currentStep++);
  }

  void _goPrevious() {
    if (_currentStep == 0) return;
    setState(() => _currentStep--);
  }

  Future<void> _loadPrinters() async {
    setState(() => _loadingPrinters = true);
    try {
      final printers = await Printing.listPrinters();
      if (!mounted) return;
      setState(() {
        _detectedPrinters = printers;
        if (printers.isNotEmpty) {
          _thermalPrinterName ??= printers.first.name;
          _a4PrinterName ??= printers.first.name;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _detectedPrinters = []);
    } finally {
      if (mounted) setState(() => _loadingPrinters = false);
    }
  }

  Future<void> _loadExistingSetupConfig() async {
    final db = getIt<AppDatabase>();
    final settings = await db.select(db.settings).get();
    final profile = await (db.select(db.businessProfiles)..where((p) => p.id.equals(1)))
        .getSingleOrNull();

    final map = <String, String>{for (final s in settings) s.key: s.value};

    if (profile != null) {
      _shopNameController.text = profile.shopName;
      _shopAddressController.text = profile.address;
      final parsed = PhoneValidation.tryParseE164(profile.phone);
      if (parsed.country != null) {
        _country = parsed.country!;
        _shopPhoneController.text = parsed.national;
      } else {
        _shopPhoneController.text = parsed.national;
      }
      _shopEmailController.text = profile.email ?? '';
      _shopNiuController.text = profile.taxNumber ?? '';
      _shopRccmController.text = profile.businessRegistrationNumber ?? '';
      _shopVatController.text = profile.vatNumber ?? '';
      final byCode = AfricanCountries.byCode(profile.country);
      if (byCode != null) _country = byCode;
    }

    _networkMode = map['network_mode']?.isNotEmpty == true ? map['network_mode']! : _networkMode;
    _masterIpController.text = map['master_ip'] ?? '';
    _masterPortController.text = map['master_port']?.isNotEmpty == true ? map['master_port']! : '8787';
    _sharedTokenController.text = map['shared_token'] ?? '';
    _deviceNameController.text = map['device_name'] ?? '';

    _defaultTicketFormat = map['default_ticket_format']?.isNotEmpty == true
        ? map['default_ticket_format']!
        : _defaultTicketFormat;
    _thermalPrinterName = map['thermal_printer_name']?.isEmpty == true
        ? null
        : map['thermal_printer_name'];
    _a4PrinterName = map['a4_printer_name']?.isEmpty == true
        ? null
        : map['a4_printer_name'];

    _invoicePrefixController.text =
        map['invoice_prefix']?.isNotEmpty == true ? map['invoice_prefix']! : 'FAC';
    _invoiceStartNumberController.text = map['invoice_start_number']?.isNotEmpty == true
        ? map['invoice_start_number']!
        : '1';
    _taxRateController.text = map['tax_rate_pct']?.isNotEmpty == true
        ? map['tax_rate_pct']!
        : '19.25';
    _backupScheduleController.text = map['backup_schedule_time']?.isNotEmpty == true
        ? map['backup_schedule_time']!
        : '02:00';
    _openingHourController.text =
        map['opening_hour']?.isNotEmpty == true ? map['opening_hour']! : '08:00';
    _closingHourController.text =
        map['closing_hour']?.isNotEmpty == true ? map['closing_hour']! : '20:00';
    _timezone = map['store_timezone']?.isNotEmpty == true ? map['store_timezone']! : 'Africa/Lagos';

    _decodeRolePolicy('ADMIN', map['role_policy_admin']);
    _decodeRolePolicy('CAISSIER', map['role_policy_caissier']);
    _decodeRolePolicy('USER', map['role_policy_user']);

    if (mounted) setState(() {});
  }

  void _decodeRolePolicy(String role, String? raw) {
    if (raw == null || raw.trim().isEmpty) return;
    final target = _rolePolicies[role];
    if (target == null) return;
    for (final part in raw.split(';')) {
      if (!part.contains(':')) continue;
      final pieces = part.split(':');
      if (pieces.length != 2) continue;
      final key = pieces[0];
      final value = pieces[1] == '1';
      if (target.containsKey(key)) {
        target[key] = value;
      }
    }
  }

  String _encodeRolePolicy(String role) {
    final policy = _rolePolicies[role];
    if (policy == null) return '';
    final entries = <String>[];
    policy.forEach((k, v) {
      entries.add('$k:${v ? 1 : 0}');
    });
    return entries.join(';');
  }

  Future<void> _runLanDiagnostics() async {
    final l10n = AppLocalizations.of(context)!;
    if (_networkMode != 'CLIENT') {
      setState(() => _lanDiagnosticMessage = l10n.setupLanDiagnosticMasterBypass);
      return;
    }
    final ip = _masterIpController.text.trim();
    final token = _sharedTokenController.text.trim();
    final port = int.tryParse(_masterPortController.text.trim()) ?? 8787;
    if (ip.isEmpty || token.isEmpty) {
      setState(() => _lanDiagnosticMessage = l10n.masterIpRequired);
      return;
    }

    setState(() {
      _diagnosingLan = true;
      _lanDiagnosticMessage = null;
    });
    try {
      final client = LanClientService(
        masterIp: ip,
        masterPort: port,
        sharedToken: token,
        role: 'ADMIN',
      );
      final reachable = await client.ping();
      final validToken = reachable ? await client.validateToken() : false;
      client.dispose();
      if (!mounted) return;
      if (!reachable) {
        setState(() => _lanDiagnosticMessage = l10n.setupLanDiagnosticUnreachable);
      } else if (!validToken) {
        setState(() => _lanDiagnosticMessage = l10n.setupLanDiagnosticTokenInvalid);
      } else {
        setState(() => _lanDiagnosticMessage = l10n.setupLanDiagnosticSuccess);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _lanDiagnosticMessage = '${l10n.error}: $e');
      }
    } finally {
      if (mounted) setState(() => _diagnosingLan = false);
    }
  }

  Future<void> _downloadGuidePdf() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final bytes = await _userGuideService.buildUserGuidePdf(l10n);
      final path = await FilePicker.platform.saveFile(
        dialogTitle: l10n.guideDownload,
        fileName: 'electradesk_user_guide.pdf',
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (path == null || path.isEmpty) return;
      await File(path).writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.backupExportSuccess(path))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.error}: $e')),
      );
    }
  }

  Future<void> _testPrint(TicketPrintFormat format) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final sampleItems = [
        PosCartItem(
          productId: 0,
          ref: 'TEST-001',
          designation: 'ElectraDesk Test Item',
          unitPrice: 1500,
          qty: 2,
        ),
      ];
      await _invoiceTicketService.printInvoice(
        invoiceNumber: 'TEST-${DateTime.now().millisecondsSinceEpoch}',
        totalTtc: 3000,
        totalHt: 2515.72,
        tvaAmount: 484.28,
        paymentMode: 'especes',
        userName: 'Setup',
        items: sampleItems,
        createdAt: DateTime.now(),
        format: format,
        preferredPrinterName: format == TicketPrintFormat.thermal
            ? _thermalPrinterName
            : _a4PrinterName,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.error}: $e')),
      );
    }
  }

  Future<void> _openGuideDialog() async {
    final l10n = AppLocalizations.of(context)!;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.userGuideTitle),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.userGuideSubtitle,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                _guideSection(l10n.guideOverviewTitle, l10n.guideOverviewBody),
                _guideSection(l10n.guideSetupTitle, l10n.guideSetupBody),
                _guideSection(l10n.guideAuthTitle, l10n.guideAuthBody),
                _guideSection(l10n.guidePosTitle, l10n.guidePosBody),
                _guideSection(l10n.guideLanTitle, l10n.guideLanBody),
                _guideSection(l10n.guideBackupTitle, l10n.guideBackupBody),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.close),
          ),
          FilledButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              await _downloadGuidePdf();
            },
            icon: const Icon(Icons.download_rounded),
            label: Text(l10n.guideDownload),
          ),
        ],
      ),
    );
  }

  Widget _guideSection(String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(body),
        ],
      ),
    );
  }

  Future<void> _handleSetup() async {
    if (_currentStep != 2 || !_validateStep3()) return;
    final l10n = AppLocalizations.of(context)!;

    final questions = [
      _securityQuestion1Controller.text.trim(),
      _securityQuestion2Controller.text.trim(),
      _securityQuestion3Controller.text.trim(),
    ];
    final answers = [
      _securityAnswer1Controller.text.trim(),
      _securityAnswer2Controller.text.trim(),
      _securityAnswer3Controller.text.trim(),
    ];

    if (!_securityService.hasThreeDistinctQuestions(questions)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.securityQuestionsDistinctRequired),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }
    if (!_securityService.hasThreeNonEmptyAnswers(answers)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.securityAnswersRequired),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }
    if (_sharedTokenController.text.trim().length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.sharedTokenMinLength),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final db = getIt<AppDatabase>();
      final now = DateTime.now();

      final employeeId = await db
          .into(db.employees)
          .insert(
            EmployeesCompanion.insert(
              name: _adminNameController.text.trim(),
              position: 'Administrateur',
              hireDate: now,
              createdAt: now,
              updatedAt: now,
            ),
          );

      await db
          .into(db.users)
          .insert(
            UsersCompanion.insert(
              employeeId: employeeId,
              login: _loginController.text.trim(),
              passwordHash: _securityService.hashPassword(_passwordController.text),
              role: 'MASTER',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final userId = (await db.select(db.users).get()).last.id;

      await _securityService.saveAdminSecurityQuestions(
        db: db,
        userId: userId,
        questions: questions,
        answers: answers,
      );

      // Save networking settings
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'network_mode',
          value: _networkMode,
        ),
      );
      if (_networkMode == 'CLIENT') {
        await db.into(db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: 'master_ip',
            value: _masterIpController.text.trim(),
          ),
        );
      } else {
        await db.into(db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: 'master_ip',
            value: '',
          ),
        );
      }
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'master_port',
          value: _masterPortController.text.trim(),
        ),
      );
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'shared_token',
          value: _sharedTokenController.text.trim(),
        ),
      );
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'device_name',
          value: _deviceNameController.text.trim().isEmpty
              ? Platform.localHostname
              : _deviceNameController.text.trim(),
        ),
      );
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'default_ticket_format',
          value: _defaultTicketFormat,
        ),
      );
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'thermal_printer_name',
          value: _thermalPrinterName ?? '',
        ),
      );
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'a4_printer_name',
          value: _a4PrinterName ?? '',
        ),
      );
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'invoice_prefix',
          value: _invoicePrefixController.text.trim(),
        ),
      );
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'invoice_start_number',
          value: _invoiceStartNumberController.text.trim(),
        ),
      );
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'tax_rate_pct',
          value: _taxRateController.text.trim(),
        ),
      );
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'backup_schedule_time',
          value: _backupScheduleController.text.trim(),
        ),
      );
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'opening_hour',
          value: _openingHourController.text.trim(),
        ),
      );
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'closing_hour',
          value: _closingHourController.text.trim(),
        ),
      );
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'store_timezone',
          value: _timezone,
        ),
      );
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'role_policy_admin',
          value: _encodeRolePolicy('ADMIN'),
        ),
      );
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'role_policy_caissier',
          value: _encodeRolePolicy('CAISSIER'),
        ),
      );
      await db.into(db.settings).insertOnConflictUpdate(
        SettingsCompanion.insert(
          key: 'role_policy_user',
          value: _encodeRolePolicy('USER'),
        ),
      );

      // Save networking setting
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(
              key: 'enable_networking',
              value: (_networkMode == 'CLIENT' || _networkMode == 'MASTER').toString(),
            ),
          );

      await db
          .into(db.settings)
          .insert(
            SettingsCompanion.insert(
              key: 'shop_name',
              value: _shopNameController.text.trim(),
            ),
          );
      final resetCode = _resetCodeController.text.trim();
      if (resetCode.isNotEmpty) {
        await db
            .into(db.settings)
            .insertOnConflictUpdate(
              SettingsCompanion.insert(
                key: 'password_reset_code',
                value: resetCode,
              ),
            );
      }
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(
              key: 'shop_address',
              value: _shopAddressController.text.trim(),
            ),
          );
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(
              key: 'shop_phone',
              value: _shopPhoneController.text.trim(),
            ),
          );
      if (_shopEmailController.text.trim().isNotEmpty) {
        await db
            .into(db.settings)
            .insertOnConflictUpdate(
              SettingsCompanion.insert(
                key: 'shop_email',
                value: _shopEmailController.text.trim(),
              ),
            );
      }
      if (_shopNiuController.text.trim().isNotEmpty) {
        await db
            .into(db.settings)
            .insertOnConflictUpdate(
              SettingsCompanion.insert(
                key: 'shop_niu',
                value: _shopNiuController.text.trim(),
              ),
            );
      }

      await db
          .into(db.businessProfiles)
          .insert(
            BusinessProfilesCompanion(
              id: const Value(1),
              shopName: Value(_shopNameController.text.trim()),
              ownerName: Value(_adminNameController.text.trim()),
              phone: Value(
                PhoneValidation.toE164(
                  country: _country,
                  nationalNumberRaw: _shopPhoneController.text,
                ),
              ),
              email: _shopEmailController.text.trim().isEmpty
                  ? const Value.absent()
                  : Value(_shopEmailController.text.trim()),
              address: Value(_shopAddressController.text.trim()),
              country: Value(_country.code),
              taxNumber: _shopNiuController.text.trim().isEmpty
                  ? const Value.absent()
                  : Value(_shopNiuController.text.trim()),
              businessRegistrationNumber:
                  _shopRccmController.text.trim().isEmpty
                  ? const Value.absent()
                  : Value(_shopRccmController.text.trim()),
              vatNumber: _shopVatController.text.trim().isEmpty
                  ? const Value.absent()
                  : Value(_shopVatController.text.trim()),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
      if (_logoPath != null && _logoPath!.isNotEmpty) {
        final logoDirPath = await AppDataPathService.getLogoDirectoryPath();
        final ext = p.extension(_logoPath!) == ''
            ? '.png'
            : p.extension(_logoPath!);
        final destPath = '$logoDirPath/logo$ext';
        await File(_logoPath!).copy(destPath);
        await db
            .into(db.settings)
            .insertOnConflictUpdate(
              SettingsCompanion.insert(key: 'shop_logo_path', value: destPath),
            );
      }

      if (mounted) context.go('/login');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${AppLocalizations.of(context)!.error}: $e'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [
                    colorScheme.primary.withValues(alpha: 0.12),
                    colorScheme.surface,
                    colorScheme.primary.withValues(alpha: 0.06),
                  ]
                : [
                    colorScheme.primary.withValues(alpha: 0.05),
                    colorScheme.surface,
                    colorScheme.primary.withValues(alpha: 0.03),
                  ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(theme, l10n, colorScheme),
              _buildStepper(l10n, colorScheme),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0.02, 0),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: _buildStepContent(l10n, theme, colorScheme),
                      ),
                    ),
                  ),
                ),
              ),
              _buildNavigationButtons(l10n, colorScheme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    ThemeData theme,
    AppLocalizations l10n,
    ColorScheme colorScheme,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: Column(
        children: [
          Row(
            children: [
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colorScheme.primary,
                      colorScheme.primary.withValues(alpha: 0.85),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.primary.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.rocket_launch_rounded,
                  size: 32,
                  color: colorScheme.onPrimary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.initialSetup,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      l10n.setupDescription,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              IconButton.filledTonal(
                onPressed: _openGuideDialog,
                tooltip: l10n.userGuideTitle,
                icon: const Icon(Icons.help_outline_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepper(AppLocalizations l10n, ColorScheme colorScheme) {
    final steps = [
      (l10n.setupStep1, Icons.store_rounded),
      (l10n.setupStep2, Icons.business_rounded),
      (l10n.setupStep3, Icons.admin_panel_settings_rounded),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
      child: Row(
        children: List.generate(_totalSteps * 2 - 1, (index) {
          if (index.isOdd) {
            final stepIndex = index ~/ 2;
            final isCompleted = stepIndex < _currentStep;
            return Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? colorScheme.primary
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            );
          }
          final stepIndex = index ~/ 2;
          final isActive = stepIndex == _currentStep;
          final isCompleted = stepIndex < _currentStep;
          final (label, icon) = steps[stepIndex];
          return Tooltip(
            message: label,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isCompleted
                    ? colorScheme.primary
                    : isActive
                    ? colorScheme.primaryContainer
                    : colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.6,
                      ),
                borderRadius: BorderRadius.circular(12),
                border: isActive
                    ? Border.all(color: colorScheme.primary, width: 2)
                    : null,
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: colorScheme.primary.withValues(alpha: 0.25),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isCompleted ? Icons.check_rounded : icon,
                    size: 18,
                    color: isCompleted
                        ? colorScheme.onPrimary
                        : isActive
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                      color: isCompleted
                          ? colorScheme.onPrimary
                          : isActive
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStepContent(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    switch (_currentStep) {
      case 0:
        return _buildStep1(l10n, theme, colorScheme);
      case 1:
        return _buildStep2(l10n, theme, colorScheme);
      case 2:
        return _buildStep3(l10n, theme, colorScheme);
      default:
        return const SizedBox.shrink();
    }
  }

  InputDecoration _inputDecoration(
    ColorScheme colorScheme, {
    required IconData icon,
  }) {
    return InputDecoration(
      prefixIcon: Icon(icon, size: 20, color: colorScheme.primary),
      filled: true,
      fillColor: colorScheme.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: colorScheme.outline.withValues(alpha: 0.3),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colorScheme.primary, width: 2),
      ),
    );
  }

  Widget _buildStep1(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Form(
      key: _step1FormKey,
      child: Column(
        key: const ValueKey<int>(0),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSectionCard(
            colorScheme,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.storefront_rounded, color: colorScheme.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.shopInfo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                AppTextField(
                  controller: _shopNameController,
                  decoration: _inputDecoration(
                    colorScheme,
                    icon: Icons.store_rounded,
                  ).copyWith(labelText: l10n.shopName),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? l10n.requiredField : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _shopAddressController,
                  decoration: _inputDecoration(
                    colorScheme,
                    icon: Icons.location_on_rounded,
                  ).copyWith(labelText: l10n.shopAddress),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                CountryPhoneField(
                  country: _country,
                  onPickCountry: () async {
                    final useEnglish =
                        Localizations.localeOf(context).languageCode == 'en';
                    final picked = await showAfricanCountryPickerDialog(
                      context: context,
                      selected: _country,
                      useEnglishLabels: useEnglish,
                    );
                    if (picked == null) return;
                    if (!mounted) return;
                    setState(() => _country = picked);
                  },
                  controller: _shopPhoneController,
                  enabled: true,
                  requiredField: l10n.requiredField,
                  onValidityChanged: (ok) => setState(() => _shopPhoneValid = ok),
                  decoration: _inputDecoration(
                    colorScheme,
                    icon: Icons.phone_rounded,
                  ).copyWith(
                    labelText: l10n.shopPhone,
                    helperText: '${_country.flag} ${_country.dialCode}',
                    suffixIcon: _shopPhoneController.text.trim().isEmpty
                        ? null
                        : Icon(
                            _shopPhoneValid
                                ? Icons.check_circle_rounded
                                : Icons.error_rounded,
                            color: _shopPhoneValid
                                ? Colors.green.shade700
                                : Colors.red.shade700,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final accent = ref.watch(accentColorProvider);
    return Form(
      child: Column(
        key: const ValueKey<int>(1),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSectionCard(
            colorScheme,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.business_center_rounded,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.advancedOptions,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                FormField<String>(
                  validator: (_) =>
                      _country.code.trim().isEmpty ? l10n.requiredField : null,
                  builder: (state) {
                    final useEnglish =
                        Localizations.localeOf(context).languageCode == 'en';
                    final label = useEnglish ? _country.nameEn : _country.name;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InputDecorator(
                          decoration: _inputDecoration(
                            colorScheme,
                            icon: Icons.language_rounded,
                          ).copyWith(
                            labelText: l10n.country,
                            errorText: state.errorText,
                          ),
                          child: Row(
                            children: [
                              Tooltip(
                                message: label,
                                child: Text(
                                  _country.flag,
                                  style: const TextStyle(fontSize: 18),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '$label (${_country.code})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _country.dialCode,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.arrow_drop_down_rounded,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () async {
                              final picked = await showAfricanCountryPickerDialog(
                                context: context,
                                selected: _country,
                                useEnglishLabels: useEnglish,
                              );
                              if (picked == null) return;
                              if (!mounted) return;
                              setState(() => _country = picked);
                              state.didChange(picked.code);
                            },
                            icon: const Icon(Icons.search_rounded),
                            label: Text(l10n.choose),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _shopEmailController,
                  decoration: _inputDecoration(
                    colorScheme,
                    icon: Icons.email_rounded,
                  ).copyWith(labelText: l10n.shopEmail),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _shopNiuController,
                  decoration: _inputDecoration(
                    colorScheme,
                    icon: Icons.badge_rounded,
                  ).copyWith(labelText: l10n.niuNif),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _shopRccmController,
                  decoration: _inputDecoration(
                    colorScheme,
                    icon: Icons.description_rounded,
                  ).copyWith(labelText: l10n.rccm),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _shopVatController,
                  decoration: _inputDecoration(
                    colorScheme,
                    icon: Icons.receipt_long_rounded,
                  ).copyWith(labelText: l10n.vat),
                ),
                const SizedBox(height: 20),
                _buildAccentPicker(l10n, theme, colorScheme, accent),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildPrintingSection(l10n, theme, colorScheme),
          const SizedBox(height: 20),
          _buildAdvancedBusinessSection(l10n, theme, colorScheme),
          const SizedBox(height: 20),
          _buildLogoPicker(l10n, colorScheme),
        ],
      ),
    );
  }

  Widget _buildSecurityQuestionsSection(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return _buildSectionCard(
      colorScheme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.security_rounded, color: colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.securityQuestionsTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.securityQuestionsDescription,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          _buildSecurityQuestionField(
            l10n,
            colorScheme,
            'Question 1',
            _securityQuestion1Controller,
            _securityAnswer1Controller,
          ),
          const SizedBox(height: 16),
          _buildSecurityQuestionField(
            l10n,
            colorScheme,
            'Question 2',
            _securityQuestion2Controller,
            _securityAnswer2Controller,
          ),
          const SizedBox(height: 16),
          _buildSecurityQuestionField(
            l10n,
            colorScheme,
            'Question 3',
            _securityQuestion3Controller,
            _securityAnswer3Controller,
          ),
        ],
      ),
    );
  }

  Widget _buildPrintingSection(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final printerNames = _detectedPrinters.map((p) => p.name).toList();
    final hasPrinters = printerNames.isNotEmpty;

    return _buildSectionCard(
      colorScheme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.print_rounded, color: colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.setupPrintingTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: _loadingPrinters ? null : _loadPrinters,
                tooltip: l10n.setupRefreshPrinters,
                icon: _loadingPrinters
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hasPrinters
                ? l10n.setupPrinterDetected(printerNames.length)
                : l10n.setupNoPrinterDetected,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _defaultTicketFormat,
            isExpanded: true,
            decoration: _inputDecoration(
              colorScheme,
              icon: Icons.receipt_long_rounded,
            ).copyWith(labelText: l10n.setupDefaultTicketFormat),
            items: [
              DropdownMenuItem(
                value: 'thermal',
                child: Text(l10n.posPrintThermal),
              ),
              DropdownMenuItem(
                value: 'a4',
                child: Text(l10n.posPrintA4),
              ),
            ],
            onChanged: (v) => setState(() => _defaultTicketFormat = v ?? 'thermal'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _thermalPrinterName,
            isExpanded: true,
            decoration: _inputDecoration(
              colorScheme,
              icon: Icons.print_outlined,
            ).copyWith(labelText: l10n.setupThermalPrinter),
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: Text(l10n.setupNoPrinterSelected),
              ),
              ...printerNames.map(
                (name) => DropdownMenuItem<String?>(
                  value: name,
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                  ),
                ),
              ),
            ],
            onChanged: (v) => setState(() => _thermalPrinterName = v),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _a4PrinterName,
            isExpanded: true,
            decoration: _inputDecoration(
              colorScheme,
              icon: Icons.picture_as_pdf_rounded,
            ).copyWith(labelText: l10n.setupA4Printer),
            items: [
              DropdownMenuItem<String?>(
                value: null,
                child: Text(l10n.setupNoPrinterSelected),
              ),
              ...printerNames.map(
                (name) => DropdownMenuItem<String?>(
                  value: name,
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                  ),
                ),
              ),
            ],
            onChanged: (v) => setState(() => _a4PrinterName = v),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => _testPrint(TicketPrintFormat.thermal),
                icon: const Icon(Icons.receipt_long_rounded),
                label: Text(l10n.posPrintThermal),
              ),
              FilledButton.tonalIcon(
                onPressed: () => _testPrint(TicketPrintFormat.a4),
                icon: const Icon(Icons.picture_as_pdf_rounded),
                label: Text(l10n.posPrintA4),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAccentPicker(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
    Color current,
  ) {
    final palette = <Color>[
      const Color(0xFF0D6EFD),
      const Color(0xFF6F42C1),
      const Color(0xFF0F766E),
      const Color(0xFF16A34A),
      const Color(0xFFF59E0B),
      const Color(0xFFDC2626),
      const Color(0xFF111827),
      const Color(0xFFDB2777),
      const Color(0xFF0891B2),
      const Color(0xFF7C3AED),
      const Color(0xFF2D6A4F),
      const Color(0xFF6B7280),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.palette_rounded, color: colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.theme,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            TextButton(
              onPressed: () => ref.read(accentColorProvider.notifier).reset(),
              child: Text(l10n.reset),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: palette.map((c) {
            final selected = c.toARGB32() == current.toARGB32();
            return Tooltip(
              message: '#${c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}',
              child: InkWell(
                onTap: () => ref.read(accentColorProvider.notifier).setAccentColor(c),
                borderRadius: BorderRadius.circular(999),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  width: selected ? 36 : 32,
                  height: selected ? 36 : 32,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? colorScheme.onSurface : Colors.transparent,
                      width: selected ? 2 : 0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: selected
                      ? Icon(Icons.check_rounded, color: colorScheme.surface, size: 18)
                      : null,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildAdvancedBusinessSection(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final zones = [
      'Africa/Lagos',
      'Africa/Douala',
      'Europe/Paris',
      'UTC',
    ];

    return _buildSectionCard(
      colorScheme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tune_rounded, color: colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.setupBusinessAdvancedTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: _invoicePrefixController,
            decoration: _inputDecoration(
              colorScheme,
              icon: Icons.confirmation_number_rounded,
            ).copyWith(labelText: l10n.setupInvoicePrefix),
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: _invoiceStartNumberController,
            decoration: _inputDecoration(
              colorScheme,
              icon: Icons.pin_rounded,
            ).copyWith(labelText: l10n.setupInvoiceStartNumber),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: _taxRateController,
            decoration: _inputDecoration(
              colorScheme,
              icon: Icons.percent_rounded,
            ).copyWith(labelText: l10n.setupTaxRate),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          AppTextField(
            controller: _backupScheduleController,
            decoration: _inputDecoration(
              colorScheme,
              icon: Icons.backup_rounded,
            ).copyWith(labelText: l10n.setupBackupSchedule),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  controller: _openingHourController,
                  decoration: _inputDecoration(
                    colorScheme,
                    icon: Icons.schedule_rounded,
                  ).copyWith(labelText: l10n.setupOpeningHour),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppTextField(
                  controller: _closingHourController,
                  decoration: _inputDecoration(
                    colorScheme,
                    icon: Icons.schedule_rounded,
                  ).copyWith(labelText: l10n.setupClosingHour),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _timezone,
            isExpanded: true,
            decoration: _inputDecoration(
              colorScheme,
              icon: Icons.public_rounded,
            ).copyWith(labelText: l10n.setupTimezone),
            items: zones
                .map(
                  (z) => DropdownMenuItem<String>(
                    value: z,
                    child: Text(z),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _timezone = v ?? 'Africa/Lagos'),
          ),
        ],
      ),
    );
  }

  Widget _buildRolePolicySection(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final roles = _rolePolicies.keys.toList();
    return _buildSectionCard(
      colorScheme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.admin_panel_settings_rounded, color: colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.setupRolePolicyTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.setupRolePolicySubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          ...roles.map((role) {
            final policy = _rolePolicies[role]!;
            return ExpansionTile(
              title: Text(role),
              children: policy.keys.map((permissionKey) {
                return SwitchListTile(
                  title: Text(_permissionLabel(permissionKey, l10n)),
                  value: policy[permissionKey] ?? false,
                  onChanged: (v) => setState(() => policy[permissionKey] = v),
                );
              }).toList(),
            );
          }),
        ],
      ),
    );
  }

  String _permissionLabel(String key, AppLocalizations l10n) {
    switch (key) {
      case 'manageUsers':
        return l10n.setupPolicyManageUsers;
      case 'manageProducts':
        return l10n.setupPolicyManageProducts;
      case 'manageStock':
        return l10n.setupPolicyManageStock;
      case 'manageSales':
        return l10n.setupPolicyManageSales;
      case 'viewAccounting':
        return l10n.setupPolicyViewAccounting;
      case 'manageSettings':
        return l10n.setupPolicyManageSettings;
      default:
        return key;
    }
  }

  Widget _buildSecurityQuestionField(
    AppLocalizations l10n,
    ColorScheme colorScheme,
    String label,
    TextEditingController questionController,
    TextEditingController answerController,
  ) {
    const securityQuestions = [
      'Quel est le nom de votre premier animal de compagnie?',
      'Quel est le nom de votre école primaire?',
      'Quel est le nom de jeune fille de votre mère?',
      'Quel est votre film préféré?',
      'Quel est le nom de votre ville natale?',
      'Quel est votre plat préféré?',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          isExpanded: true,
          decoration: _inputDecoration(
            colorScheme,
            icon: Icons.question_mark_rounded,
          ).copyWith(labelText: l10n.chooseSecurityQuestion),
          selectedItemBuilder: (context) => securityQuestions
              .map(
                (q) => Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    q,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                  ),
                ),
              )
              .toList(),
          items: securityQuestions
              .map(
                (q) => DropdownMenuItem(
                  value: q,
                  child: Text(
                    q,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                  ),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) {
              questionController.text = value;
            }
          },
        ),
        const SizedBox(height: 8),
        AppTextField(
          controller: answerController,
          decoration: _inputDecoration(
            colorScheme,
            icon: Icons.edit_rounded,
          ).copyWith(labelText: l10n.yourAnswer),
        ),
      ],
    );
  }

  Widget _buildNetworkingSection(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return _buildSectionCard(
      colorScheme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.wifi_rounded, color: colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.networkConfiguration,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildNetworkModeSelector(colorScheme, theme, l10n),
        ],
      ),
    );
  }

  Widget _buildNetworkModeSelector(
    ColorScheme colorScheme,
    ThemeData theme,
    AppLocalizations l10n,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.machineMode,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        RadioGroup<String>(
          groupValue: _networkMode,
          onChanged: (v) { if (v != null) setState(() => _networkMode = v); },
          child: Column(
            children: [
              RadioListTile<String>(
                title: Text(l10n.masterModeTitle),
                subtitle: Text(l10n.masterModeSubtitle),
                value: 'MASTER',
              ),
              RadioListTile<String>(
                title: Text(l10n.clientModeTitle),
                subtitle: Text(l10n.clientModeSubtitle),
                value: 'CLIENT',
              ),
            ],
          ),
        ),
        if (_networkMode == 'CLIENT') ...[
          const SizedBox(height: 16),
          AppTextField(
            controller: _masterIpController,
            decoration: _inputDecoration(
              colorScheme,
              icon: Icons.lan_rounded,
            ).copyWith(
              labelText: l10n.masterIpAddress,
              hintText: 'ex: 192.168.1.50',
            ),
            validator: (v) =>
                (v == null || v.isEmpty) ? l10n.masterIpRequired : null,
          ),
        ],
        const SizedBox(height: 16),
        AppTextField(
          controller: _masterPortController,
          decoration: _inputDecoration(
            colorScheme,
            icon: Icons.settings_ethernet_rounded,
          ).copyWith(
            labelText: l10n.masterPort,
            hintText: '8787',
          ),
          keyboardType: TextInputType.number,
          validator: (v) {
            final port = int.tryParse(v ?? '');
            if (port == null || port < 1 || port > 65535) {
              return l10n.invalidPort;
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _sharedTokenController,
          decoration: _inputDecoration(
            colorScheme,
            icon: Icons.vpn_key_rounded,
          ).copyWith(
            labelText: l10n.sharedToken,
            hintText: l10n.sharedTokenHint,
          ),
          validator: (v) {
            if (v == null || v.trim().length < 8) {
              return l10n.sharedTokenMinLength;
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _deviceNameController,
          decoration: _inputDecoration(
            colorScheme,
            icon: Icons.computer_rounded,
          ).copyWith(
            labelText: l10n.deviceName,
            hintText: Platform.localHostname,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            FilledButton.tonalIcon(
              onPressed: _diagnosingLan ? null : _runLanDiagnostics,
              icon: _diagnosingLan
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.network_check_rounded),
              label: Text(l10n.setupLanDiagnostics),
            ),
            const SizedBox(width: 12),
            if (_lanDiagnosticMessage != null)
              Expanded(
                child: Text(
                  _lanDiagnosticMessage!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildLogoPicker(AppLocalizations l10n, ColorScheme colorScheme) {
    return _buildSectionCard(
      colorScheme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.image_rounded, color: colorScheme.primary),
              const SizedBox(width: 12),
              Text(
                l10n.logoReceiptShort,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_logoPath != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(_logoPath!),
                height: 100,
                width: 100,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final r = await FilePicker.platform.pickFiles(
                      type: FileType.image,
                      allowMultiple: false,
                    );
                    if (r != null && r.files.single.path != null) {
                      setState(() => _logoPath = r.files.single.path);
                    }
                  },
                  icon: const Icon(Icons.add_photo_alternate_rounded),
                  label: Text(
                    _logoPath != null ? l10n.logoSelected : l10n.chooseLogo,
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              if (_logoPath != null) ...[
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => setState(() => _logoPath = null),
                  tooltip: l10n.delete,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep3(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Form(
      key: _step3FormKey,
      child: Column(
        key: const ValueKey<int>(2),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSectionCard(
            colorScheme,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.person_pin_rounded, color: colorScheme.primary),
                    const SizedBox(width: 12),
                    Text(
                      l10n.setupStep3,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                AppTextField(
                  controller: _adminNameController,
                  decoration: _inputDecoration(
                    colorScheme,
                    icon: Icons.person_rounded,
                  ).copyWith(labelText: l10n.adminName),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? l10n.requiredField : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _loginController,
                  decoration: _inputDecoration(
                    colorScheme,
                    icon: Icons.badge_rounded,
                  ).copyWith(labelText: l10n.loginId),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? l10n.requiredField : null,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _passwordController,
                  decoration:
                      _inputDecoration(
                        colorScheme,
                        icon: Icons.lock_rounded,
                      ).copyWith(
                        labelText: l10n.password,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_rounded
                                : Icons.visibility_off_rounded,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                      ),
                  obscureText: _obscurePassword,
                  validator: (v) {
                    if (v == null || v.isEmpty) return l10n.requiredField;
                    if (!PasswordPolicy.validate(v).ok) return l10n.minChars;
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _resetCodeController,
                  decoration:
                      _inputDecoration(
                        colorScheme,
                        icon: Icons.vpn_key_rounded,
                      ).copyWith(
                        labelText: l10n.resetCodeSetup,
                        hintText: l10n.resetCodeSetupHint,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildSecurityQuestionsSection(l10n, theme, colorScheme),
          const SizedBox(height: 20),
          _buildNetworkingSection(l10n, theme, colorScheme),
          const SizedBox(height: 20),
          _buildRolePolicySection(l10n, theme, colorScheme),
        ],
      ),
    );
  }

  Widget _buildSectionCard(ColorScheme colorScheme, {required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.outline.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildNavigationButtons(
    AppLocalizations l10n,
    ColorScheme colorScheme,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      decoration: BoxDecoration(
        color: colorScheme.surface.withValues(alpha: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (_currentStep > 0)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isLoading ? null : _goPrevious,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: Text(l10n.previous),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            if (_currentStep > 0) const SizedBox(width: 16),
            Expanded(
              flex: _currentStep > 0 ? 1 : 2,
              child: FilledButton.icon(
                onPressed: _isLoading ? null : _goNext,
                icon: _isLoading
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.onPrimary,
                        ),
                      )
                    : Icon(
                        _currentStep == 2
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                        size: 18,
                      ),
                label: Text(_currentStep == 2 ? l10n.configure : l10n.next),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

