import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @appName.
  ///
  /// In fr, this message translates to:
  /// **'ElectraDesk'**
  String get appName;

  /// No description provided for @appFullName.
  ///
  /// In fr, this message translates to:
  /// **'Gestion Boutique Ã‰lectronique'**
  String get appFullName;

  /// No description provided for @loginTagline.
  ///
  /// In fr, this message translates to:
  /// **'GÃ©rez votre entreprise avec Ã©lÃ©gance'**
  String get loginTagline;

  /// No description provided for @login.
  ///
  /// In fr, this message translates to:
  /// **'Connexion'**
  String get login;

  /// No description provided for @logout.
  ///
  /// In fr, this message translates to:
  /// **'DÃ©connexion'**
  String get logout;

  /// No description provided for @dashboard.
  ///
  /// In fr, this message translates to:
  /// **'Tableau de bord'**
  String get dashboard;

  /// No description provided for @pos.
  ///
  /// In fr, this message translates to:
  /// **'Point de vente'**
  String get pos;

  /// No description provided for @stock.
  ///
  /// In fr, this message translates to:
  /// **'Stock'**
  String get stock;

  /// No description provided for @products.
  ///
  /// In fr, this message translates to:
  /// **'Produits'**
  String get products;

  /// No description provided for @clients.
  ///
  /// In fr, this message translates to:
  /// **'Clients'**
  String get clients;

  /// No description provided for @suppliers.
  ///
  /// In fr, this message translates to:
  /// **'Fournisseurs'**
  String get suppliers;

  /// No description provided for @purchaseOrders.
  ///
  /// In fr, this message translates to:
  /// **'Commandes fournisseurs'**
  String get purchaseOrders;

  /// No description provided for @promotions.
  ///
  /// In fr, this message translates to:
  /// **'Promotions'**
  String get promotions;

  /// No description provided for @warehouses.
  ///
  /// In fr, this message translates to:
  /// **'EntrepÃ´ts'**
  String get warehouses;

  /// No description provided for @expenses.
  ///
  /// In fr, this message translates to:
  /// **'DÃ©penses'**
  String get expenses;

  /// No description provided for @cash.
  ///
  /// In fr, this message translates to:
  /// **'Caisse'**
  String get cash;

  /// No description provided for @accounting.
  ///
  /// In fr, this message translates to:
  /// **'ComptabilitÃ©'**
  String get accounting;

  /// No description provided for @backup.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde'**
  String get backup;

  /// No description provided for @settings.
  ///
  /// In fr, this message translates to:
  /// **'ParamÃ¨tres'**
  String get settings;

  /// No description provided for @welcome.
  ///
  /// In fr, this message translates to:
  /// **'Bienvenue sur ElectraDesk'**
  String get welcome;

  /// No description provided for @lowStockWarning.
  ///
  /// In fr, this message translates to:
  /// **'{count} produit(s) en stock faible'**
  String lowStockWarning(int count);

  /// No description provided for @viewStock.
  ///
  /// In fr, this message translates to:
  /// **'Voir le stock'**
  String get viewStock;

  /// No description provided for @salesToday.
  ///
  /// In fr, this message translates to:
  /// **'CA du jour'**
  String get salesToday;

  /// No description provided for @salesCountToday.
  ///
  /// In fr, this message translates to:
  /// **'Ventes du jour'**
  String get salesCountToday;

  /// No description provided for @monthExpenses.
  ///
  /// In fr, this message translates to:
  /// **'DÃ©penses du mois'**
  String get monthExpenses;

  /// No description provided for @closed.
  ///
  /// In fr, this message translates to:
  /// **'FermÃ©e'**
  String get closed;

  /// No description provided for @noClient.
  ///
  /// In fr, this message translates to:
  /// **'Aucun client'**
  String get noClient;

  /// No description provided for @noSale.
  ///
  /// In fr, this message translates to:
  /// **'Aucune vente sur la pÃ©riode'**
  String get noSale;

  /// No description provided for @salesCount.
  ///
  /// In fr, this message translates to:
  /// **'Ventes ({count})'**
  String salesCount(int count);

  /// No description provided for @revenue.
  ///
  /// In fr, this message translates to:
  /// **'Chiffre d\'affaires (pÃ©riode)'**
  String get revenue;

  /// No description provided for @exportExcel.
  ///
  /// In fr, this message translates to:
  /// **'Exporter en Excel'**
  String get exportExcel;

  /// No description provided for @printReport.
  ///
  /// In fr, this message translates to:
  /// **'Imprimer le rapport'**
  String get printReport;

  /// No description provided for @theme.
  ///
  /// In fr, this message translates to:
  /// **'ThÃ¨me de l\'application'**
  String get theme;

  /// No description provided for @language.
  ///
  /// In fr, this message translates to:
  /// **'Langue'**
  String get language;

  /// No description provided for @keyboard.
  ///
  /// In fr, this message translates to:
  /// **'Clavier'**
  String get keyboard;

  /// No description provided for @appVirtualKeyboard.
  ///
  /// In fr, this message translates to:
  /// **'Clavier virtuel'**
  String get appVirtualKeyboard;

  /// No description provided for @deviceKeyboard.
  ///
  /// In fr, this message translates to:
  /// **'Clavier du pÃ©riphÃ©rique'**
  String get deviceKeyboard;

  /// No description provided for @light.
  ///
  /// In fr, this message translates to:
  /// **'Clair'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In fr, this message translates to:
  /// **'Sombre'**
  String get dark;

  /// No description provided for @system.
  ///
  /// In fr, this message translates to:
  /// **'SystÃ¨me'**
  String get system;

  /// No description provided for @lowStock.
  ///
  /// In fr, this message translates to:
  /// **'Stock faible'**
  String get lowStock;

  /// No description provided for @cashBalance.
  ///
  /// In fr, this message translates to:
  /// **'Solde caisse'**
  String get cashBalance;

  /// No description provided for @newClient.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau client'**
  String get newClient;

  /// No description provided for @editClient.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le client'**
  String get editClient;

  /// No description provided for @nameRequired.
  ///
  /// In fr, this message translates to:
  /// **'Nom *'**
  String get nameRequired;

  /// No description provided for @required.
  ///
  /// In fr, this message translates to:
  /// **'Requis'**
  String get required;

  /// No description provided for @requiredField.
  ///
  /// In fr, this message translates to:
  /// **'Obligatoire'**
  String get requiredField;

  /// No description provided for @phone.
  ///
  /// In fr, this message translates to:
  /// **'TÃ©lÃ©phone'**
  String get phone;

  /// No description provided for @email.
  ///
  /// In fr, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @address.
  ///
  /// In fr, this message translates to:
  /// **'Adresse'**
  String get address;

  /// No description provided for @cancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get save;

  /// No description provided for @search.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher...'**
  String get search;

  /// No description provided for @modify.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get modify;

  /// No description provided for @delete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get delete;

  /// No description provided for @loyaltyHistory.
  ///
  /// In fr, this message translates to:
  /// **'FidÃ©litÃ© / Historique'**
  String get loyaltyHistory;

  /// No description provided for @deleteClient.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le client'**
  String get deleteClient;

  /// No description provided for @deleteClientConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer {name} ?'**
  String deleteClientConfirm(String name);

  /// No description provided for @loyalty.
  ///
  /// In fr, this message translates to:
  /// **'FidÃ©litÃ©'**
  String get loyalty;

  /// No description provided for @transactionHistory.
  ///
  /// In fr, this message translates to:
  /// **'Historique des transactions'**
  String get transactionHistory;

  /// No description provided for @noTransaction.
  ///
  /// In fr, this message translates to:
  /// **'Aucune transaction'**
  String get noTransaction;

  /// No description provided for @close.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get close;

  /// No description provided for @wrongCredentials.
  ///
  /// In fr, this message translates to:
  /// **'Identifiants incorrects'**
  String get wrongCredentials;

  /// No description provided for @identifier.
  ///
  /// In fr, this message translates to:
  /// **'Identifiant'**
  String get identifier;

  /// No description provided for @password.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe'**
  String get password;

  /// No description provided for @signIn.
  ///
  /// In fr, this message translates to:
  /// **'Se connecter'**
  String get signIn;

  /// No description provided for @forgotPassword.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe oubliÃ© ?'**
  String get forgotPassword;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In fr, this message translates to:
  /// **'RÃ©initialiser le mot de passe'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordDescription.
  ///
  /// In fr, this message translates to:
  /// **'Entrez votre identifiant et le code de rÃ©initialisation configurÃ© lors de l\'installation.'**
  String get forgotPasswordDescription;

  /// No description provided for @resetCode.
  ///
  /// In fr, this message translates to:
  /// **'Code de rÃ©initialisation'**
  String get resetCode;

  /// No description provided for @resetCodeHint.
  ///
  /// In fr, this message translates to:
  /// **'Code dÃ©fini lors de la configuration'**
  String get resetCodeHint;

  /// No description provided for @newPassword.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau mot de passe'**
  String get newPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer le mot de passe'**
  String get confirmPassword;

  /// No description provided for @resetPassword.
  ///
  /// In fr, this message translates to:
  /// **'RÃ©initialiser'**
  String get resetPassword;

  /// No description provided for @resetCodeSetup.
  ///
  /// In fr, this message translates to:
  /// **'Code rÃ©initialisation mot de passe'**
  String get resetCodeSetup;

  /// No description provided for @resetCodeSetupHint.
  ///
  /// In fr, this message translates to:
  /// **'Conservez ce code pour rÃ©cupÃ©rer l\'accÃ¨s si oubli'**
  String get resetCodeSetupHint;

  /// No description provided for @passwordResetSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Mot de passe rÃ©initialisÃ© avec succÃ¨s'**
  String get passwordResetSuccess;

  /// No description provided for @invalidResetCode.
  ///
  /// In fr, this message translates to:
  /// **'Code de rÃ©initialisation incorrect'**
  String get invalidResetCode;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In fr, this message translates to:
  /// **'Les mots de passe ne correspondent pas'**
  String get passwordsDoNotMatch;

  /// No description provided for @securityQuestionsNotConfigured.
  ///
  /// In fr, this message translates to:
  /// **'Utilisateur introuvable ou questions de sÃ©curitÃ© non configurÃ©es.'**
  String get securityQuestionsNotConfigured;

  /// No description provided for @securityVerificationFailed.
  ///
  /// In fr, this message translates to:
  /// **'VÃ©rification Ã©chouÃ©e. RÃ©pondez correctement Ã  au moins 2 questions.'**
  String get securityVerificationFailed;

  /// No description provided for @answerTwoOfThreeQuestions.
  ///
  /// In fr, this message translates to:
  /// **'RÃ©pondez correctement Ã  au moins 2 questions sur 3.'**
  String get answerTwoOfThreeQuestions;

  /// No description provided for @securityQuestionsDistinctRequired.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez 3 questions de sÃ©curitÃ© diffÃ©rentes.'**
  String get securityQuestionsDistinctRequired;

  /// No description provided for @securityAnswersRequired.
  ///
  /// In fr, this message translates to:
  /// **'Veuillez renseigner les 3 rÃ©ponses de sÃ©curitÃ©.'**
  String get securityAnswersRequired;

  /// No description provided for @chooseSecurityQuestion.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une question'**
  String get chooseSecurityQuestion;

  /// No description provided for @yourAnswer.
  ///
  /// In fr, this message translates to:
  /// **'Votre rÃ©ponse'**
  String get yourAnswer;

  /// No description provided for @securityQuestionsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Questions de sÃ©curitÃ©'**
  String get securityQuestionsTitle;

  /// No description provided for @securityQuestionsDescription.
  ///
  /// In fr, this message translates to:
  /// **'Ces questions vous permettront de rÃ©cupÃ©rer votre mot de passe en cas d\'oubli.'**
  String get securityQuestionsDescription;

  /// No description provided for @networkConfiguration.
  ///
  /// In fr, this message translates to:
  /// **'Configuration rÃ©seau'**
  String get networkConfiguration;

  /// No description provided for @machineMode.
  ///
  /// In fr, this message translates to:
  /// **'Mode de fonctionnement de la machine :'**
  String get machineMode;

  /// No description provided for @masterModeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mode MASTER (Principal)'**
  String get masterModeTitle;

  /// No description provided for @masterModeSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'HÃ©berge la base de donnÃ©es locale'**
  String get masterModeSubtitle;

  /// No description provided for @clientModeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mode CLIENT (Secondaire)'**
  String get clientModeTitle;

  /// No description provided for @clientModeSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Se connecte Ã  une machine MASTER'**
  String get clientModeSubtitle;

  /// No description provided for @masterIpAddress.
  ///
  /// In fr, this message translates to:
  /// **'Adresse IP du MASTER'**
  String get masterIpAddress;

  /// No description provided for @masterIpRequired.
  ///
  /// In fr, this message translates to:
  /// **'L\'adresse IP du MASTER est requise en mode client.'**
  String get masterIpRequired;

  /// No description provided for @masterPort.
  ///
  /// In fr, this message translates to:
  /// **'Port MASTER'**
  String get masterPort;

  /// No description provided for @invalidPort.
  ///
  /// In fr, this message translates to:
  /// **'Port invalide'**
  String get invalidPort;

  /// No description provided for @sharedToken.
  ///
  /// In fr, this message translates to:
  /// **'Token partagÃ©'**
  String get sharedToken;

  /// No description provided for @sharedTokenHint.
  ///
  /// In fr, this message translates to:
  /// **'Token de sÃ©curitÃ© LAN (min. 8 caractÃ¨res)'**
  String get sharedTokenHint;

  /// No description provided for @sharedTokenMinLength.
  ///
  /// In fr, this message translates to:
  /// **'Le token partagÃ© doit contenir au moins 8 caractÃ¨res.'**
  String get sharedTokenMinLength;

  /// No description provided for @deviceName.
  ///
  /// In fr, this message translates to:
  /// **'Nom de la machine'**
  String get deviceName;

  /// No description provided for @backToLogin.
  ///
  /// In fr, this message translates to:
  /// **'Retour Ã  la connexion'**
  String get backToLogin;

  /// No description provided for @initialSetup.
  ///
  /// In fr, this message translates to:
  /// **'Configuration initiale'**
  String get initialSetup;

  /// No description provided for @setupDescription.
  ///
  /// In fr, this message translates to:
  /// **'Configurez votre boutique en quelques Ã©tapes'**
  String get setupDescription;

  /// No description provided for @setupStep1.
  ///
  /// In fr, this message translates to:
  /// **'Boutique'**
  String get setupStep1;

  /// No description provided for @setupStep2.
  ///
  /// In fr, this message translates to:
  /// **'Entreprise'**
  String get setupStep2;

  /// No description provided for @setupStep3.
  ///
  /// In fr, this message translates to:
  /// **'Administrateur'**
  String get setupStep3;

  /// No description provided for @previous.
  ///
  /// In fr, this message translates to:
  /// **'PrÃ©cÃ©dent'**
  String get previous;

  /// No description provided for @next.
  ///
  /// In fr, this message translates to:
  /// **'Suivant'**
  String get next;

  /// No description provided for @country.
  ///
  /// In fr, this message translates to:
  /// **'Pays'**
  String get country;

  /// No description provided for @rccm.
  ///
  /// In fr, this message translates to:
  /// **'RCCM (enregistrement)'**
  String get rccm;

  /// No description provided for @vat.
  ///
  /// In fr, this message translates to:
  /// **'TVA (optionnel)'**
  String get vat;

  /// No description provided for @chooseLogo.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un logo'**
  String get chooseLogo;

  /// No description provided for @shopName.
  ///
  /// In fr, this message translates to:
  /// **'Nom de la boutique *'**
  String get shopName;

  /// No description provided for @shopAddress.
  ///
  /// In fr, this message translates to:
  /// **'Adresse de la boutique'**
  String get shopAddress;

  /// No description provided for @shopPhone.
  ///
  /// In fr, this message translates to:
  /// **'TÃ©lÃ©phone de la boutique'**
  String get shopPhone;

  /// No description provided for @advancedOptions.
  ///
  /// In fr, this message translates to:
  /// **'Options avancÃ©es'**
  String get advancedOptions;

  /// No description provided for @shopEmail.
  ///
  /// In fr, this message translates to:
  /// **'Email de la boutique'**
  String get shopEmail;

  /// No description provided for @niuNif.
  ///
  /// In fr, this message translates to:
  /// **'NIU / NIF (numÃ©ro fiscal)'**
  String get niuNif;

  /// No description provided for @logoReceipt.
  ///
  /// In fr, this message translates to:
  /// **'Logo (facturation)'**
  String get logoReceipt;

  /// No description provided for @logoSelected.
  ///
  /// In fr, this message translates to:
  /// **'Logo sÃ©lectionnÃ©'**
  String get logoSelected;

  /// No description provided for @adminName.
  ///
  /// In fr, this message translates to:
  /// **'Nom de l\'administrateur'**
  String get adminName;

  /// No description provided for @loginId.
  ///
  /// In fr, this message translates to:
  /// **'Identifiant de connexion'**
  String get loginId;

  /// No description provided for @minChars.
  ///
  /// In fr, this message translates to:
  /// **'Minimum 6 caractÃ¨res'**
  String get minChars;

  /// No description provided for @configure.
  ///
  /// In fr, this message translates to:
  /// **'Configurer'**
  String get configure;

  /// No description provided for @shopInfo.
  ///
  /// In fr, this message translates to:
  /// **'Informations boutique'**
  String get shopInfo;

  /// No description provided for @dailyReport.
  ///
  /// In fr, this message translates to:
  /// **'Rapport quotidien'**
  String get dailyReport;

  /// No description provided for @dailyReportSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Email (optionnel), Google Drive'**
  String get dailyReportSubtitle;

  /// No description provided for @choose.
  ///
  /// In fr, this message translates to:
  /// **'Choisir'**
  String get choose;

  /// No description provided for @newLogo.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau logo'**
  String get newLogo;

  /// No description provided for @currentLogo.
  ///
  /// In fr, this message translates to:
  /// **'Logo actuel'**
  String get currentLogo;

  /// No description provided for @pointOfSale.
  ///
  /// In fr, this message translates to:
  /// **'Point de vente'**
  String get pointOfSale;

  /// No description provided for @error.
  ///
  /// In fr, this message translates to:
  /// **'Erreur'**
  String get error;

  /// No description provided for @logoReceiptShort.
  ///
  /// In fr, this message translates to:
  /// **'Logo (ticket de caisse)'**
  String get logoReceiptShort;

  /// No description provided for @noProductStock.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit en stock'**
  String get noProductStock;

  /// No description provided for @noMovement.
  ///
  /// In fr, this message translates to:
  /// **'Aucun mouvement'**
  String get noMovement;

  /// No description provided for @loadMore.
  ///
  /// In fr, this message translates to:
  /// **'Charger plus'**
  String get loadMore;

  /// No description provided for @searchProduct.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un produit...'**
  String get searchProduct;

  /// No description provided for @cart.
  ///
  /// In fr, this message translates to:
  /// **'Panier'**
  String get cart;

  /// No description provided for @emptyCart.
  ///
  /// In fr, this message translates to:
  /// **'Panier vide'**
  String get emptyCart;

  /// No description provided for @optionalClient.
  ///
  /// In fr, this message translates to:
  /// **'Client (optionnel)'**
  String get optionalClient;

  /// No description provided for @noClientOption.
  ///
  /// In fr, this message translates to:
  /// **'-- Aucun --'**
  String get noClientOption;

  /// No description provided for @promoCode.
  ///
  /// In fr, this message translates to:
  /// **'Code promo'**
  String get promoCode;

  /// No description provided for @validateSale.
  ///
  /// In fr, this message translates to:
  /// **'Valider la vente'**
  String get validateSale;

  /// No description provided for @noProduct.
  ///
  /// In fr, this message translates to:
  /// **'Aucun produit'**
  String get noProduct;

  /// No description provided for @addProduct.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un produit'**
  String get addProduct;

  /// No description provided for @stockManagement.
  ///
  /// In fr, this message translates to:
  /// **'Gestion du Stock'**
  String get stockManagement;

  /// No description provided for @stockEntry.
  ///
  /// In fr, this message translates to:
  /// **'EntrÃ©e stock'**
  String get stockEntry;

  /// No description provided for @inventory.
  ///
  /// In fr, this message translates to:
  /// **'Inventaire'**
  String get inventory;

  /// No description provided for @movements.
  ///
  /// In fr, this message translates to:
  /// **'Mouvements'**
  String get movements;

  /// No description provided for @stockEntryTitle.
  ///
  /// In fr, this message translates to:
  /// **'EntrÃ©e de stock'**
  String get stockEntryTitle;

  /// No description provided for @quantity.
  ///
  /// In fr, this message translates to:
  /// **'QuantitÃ© *'**
  String get quantity;

  /// No description provided for @reason.
  ///
  /// In fr, this message translates to:
  /// **'Raison (ex: RÃ©ception fournisseur)'**
  String get reason;

  /// No description provided for @validate.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get validate;

  /// No description provided for @noSupplier.
  ///
  /// In fr, this message translates to:
  /// **'Aucun fournisseur'**
  String get noSupplier;

  /// No description provided for @newSupplier.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau fournisseur'**
  String get newSupplier;

  /// No description provided for @editSupplier.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le fournisseur'**
  String get editSupplier;

  /// No description provided for @deleteSupplier.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le fournisseur'**
  String get deleteSupplier;

  /// No description provided for @deleteSupplierConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer {name} ?'**
  String deleteSupplierConfirm(String name);

  /// No description provided for @paymentTerms.
  ///
  /// In fr, this message translates to:
  /// **'Conditions de paiement'**
  String get paymentTerms;

  /// No description provided for @noExpense.
  ///
  /// In fr, this message translates to:
  /// **'Aucune dÃ©pense'**
  String get noExpense;

  /// No description provided for @newExpense.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle dÃ©pense'**
  String get newExpense;

  /// No description provided for @editExpense.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get editExpense;

  /// No description provided for @deleteExpense.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la dÃ©pense'**
  String get deleteExpense;

  /// No description provided for @category.
  ///
  /// In fr, this message translates to:
  /// **'CatÃ©gorie *'**
  String get category;

  /// No description provided for @amountFcfa.
  ///
  /// In fr, this message translates to:
  /// **'Montant (FCFA) *'**
  String get amountFcfa;

  /// No description provided for @details.
  ///
  /// In fr, this message translates to:
  /// **'Motif / DÃ©tails'**
  String get details;

  /// No description provided for @optional.
  ///
  /// In fr, this message translates to:
  /// **'Optionnel'**
  String get optional;

  /// No description provided for @date.
  ///
  /// In fr, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @invalidNumber.
  ///
  /// In fr, this message translates to:
  /// **'Nombre invalide'**
  String get invalidNumber;

  /// No description provided for @noPromotion.
  ///
  /// In fr, this message translates to:
  /// **'Aucune promotion'**
  String get noPromotion;

  /// No description provided for @newPromotion.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle promotion'**
  String get newPromotion;

  /// No description provided for @editPromotion.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get editPromotion;

  /// No description provided for @deletePromotion.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la promotion'**
  String get deletePromotion;

  /// No description provided for @deletePromotionConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le code \"{code}\" ?'**
  String deletePromotionConfirm(String code);

  /// No description provided for @code.
  ///
  /// In fr, this message translates to:
  /// **'Code *'**
  String get code;

  /// No description provided for @type.
  ///
  /// In fr, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @percentage.
  ///
  /// In fr, this message translates to:
  /// **'Pourcentage'**
  String get percentage;

  /// No description provided for @fixedAmount.
  ///
  /// In fr, this message translates to:
  /// **'Montant fixe'**
  String get fixedAmount;

  /// No description provided for @percentageLabel.
  ///
  /// In fr, this message translates to:
  /// **'Pourcentage (%)'**
  String get percentageLabel;

  /// No description provided for @start.
  ///
  /// In fr, this message translates to:
  /// **'Début'**
  String get start;

  /// No description provided for @end.
  ///
  /// In fr, this message translates to:
  /// **'Fin'**
  String get end;

  /// No description provided for @notConnected.
  ///
  /// In fr, this message translates to:
  /// **'Non connecté'**
  String get notConnected;

  /// No description provided for @offlineLocalOnly.
  ///
  /// In fr, this message translates to:
  /// **'Mode hors ligne - Données locales uniquement'**
  String get offlineLocalOnly;

  /// No description provided for @mainSection.
  ///
  /// In fr, this message translates to:
  /// **'PRINCIPAL'**
  String get mainSection;

  /// No description provided for @lanClientOffline.
  ///
  /// In fr, this message translates to:
  /// **'CLIENT HORS LIGNE'**
  String get lanClientOffline;

  /// No description provided for @lanMasterChip.
  ///
  /// In fr, this message translates to:
  /// **'MASTER:{port}'**
  String lanMasterChip(int port);

  /// No description provided for @lanClientChip.
  ///
  /// In fr, this message translates to:
  /// **'CLIENT:{ip}:{port}'**
  String lanClientChip(String ip, int port);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
