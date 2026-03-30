// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'ElectraDesk';

  @override
  String get appFullName => 'Gestion Boutique Ã‰lectronique';

  @override
  String get loginTagline => 'GÃ©rez votre entreprise avec Ã©lÃ©gance';

  @override
  String get login => 'Connexion';

  @override
  String get logout => 'DÃ©connexion';

  @override
  String get dashboard => 'Tableau de bord';

  @override
  String get pos => 'Point de vente';

  @override
  String get stock => 'Stock';

  @override
  String get products => 'Produits';

  @override
  String get clients => 'Clients';

  @override
  String get suppliers => 'Fournisseurs';

  @override
  String get purchaseOrders => 'Commandes fournisseurs';

  @override
  String get promotions => 'Promotions';

  @override
  String get warehouses => 'EntrepÃ´ts';

  @override
  String get expenses => 'DÃ©penses';

  @override
  String get cash => 'Caisse';

  @override
  String get accounting => 'ComptabilitÃ©';

  @override
  String get backup => 'Sauvegarde';

  @override
  String get settings => 'ParamÃ¨tres';

  @override
  String get welcome => 'Bienvenue sur ElectraDesk';

  @override
  String lowStockWarning(int count) {
    return '$count produit(s) en stock faible';
  }

  @override
  String get viewStock => 'Voir le stock';

  @override
  String get salesToday => 'CA du jour';

  @override
  String get salesCountToday => 'Ventes du jour';

  @override
  String get monthExpenses => 'DÃ©penses du mois';

  @override
  String get closed => 'FermÃ©e';

  @override
  String get noClient => 'Aucun client';

  @override
  String get noSale => 'Aucune vente sur la pÃ©riode';

  @override
  String salesCount(int count) {
    return 'Ventes ($count)';
  }

  @override
  String get revenue => 'Chiffre d\'affaires (pÃ©riode)';

  @override
  String get exportExcel => 'Exporter en Excel';

  @override
  String get printReport => 'Imprimer le rapport';

  @override
  String get theme => 'ThÃ¨me de l\'application';

  @override
  String get language => 'Langue';

  @override
  String get keyboard => 'Clavier';

  @override
  String get appVirtualKeyboard => 'Clavier virtuel';

  @override
  String get deviceKeyboard => 'Clavier du pÃ©riphÃ©rique';

  @override
  String get light => 'Clair';

  @override
  String get dark => 'Sombre';

  @override
  String get system => 'SystÃ¨me';

  @override
  String get lowStock => 'Stock faible';

  @override
  String get cashBalance => 'Solde caisse';

  @override
  String get newClient => 'Nouveau client';

  @override
  String get editClient => 'Modifier le client';

  @override
  String get nameRequired => 'Nom *';

  @override
  String get required => 'Requis';

  @override
  String get requiredField => 'Obligatoire';

  @override
  String get phone => 'TÃ©lÃ©phone';

  @override
  String get email => 'Email';

  @override
  String get address => 'Adresse';

  @override
  String get cancel => 'Annuler';

  @override
  String get save => 'Enregistrer';

  @override
  String get search => 'Rechercher...';

  @override
  String get modify => 'Modifier';

  @override
  String get delete => 'Supprimer';

  @override
  String get loyaltyHistory => 'FidÃ©litÃ© / Historique';

  @override
  String get deleteClient => 'Supprimer le client';

  @override
  String deleteClientConfirm(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get loyalty => 'FidÃ©litÃ©';

  @override
  String get transactionHistory => 'Historique des transactions';

  @override
  String get noTransaction => 'Aucune transaction';

  @override
  String get close => 'Fermer';

  @override
  String get wrongCredentials => 'Identifiants incorrects';

  @override
  String get identifier => 'Identifiant';

  @override
  String get password => 'Mot de passe';

  @override
  String get signIn => 'Se connecter';

  @override
  String get forgotPassword => 'Mot de passe oubliÃ© ?';

  @override
  String get forgotPasswordTitle => 'RÃ©initialiser le mot de passe';

  @override
  String get forgotPasswordDescription =>
      'Entrez votre identifiant et le code de rÃ©initialisation configurÃ© lors de l\'installation.';

  @override
  String get resetCode => 'Code de rÃ©initialisation';

  @override
  String get resetCodeHint => 'Code dÃ©fini lors de la configuration';

  @override
  String get newPassword => 'Nouveau mot de passe';

  @override
  String get confirmPassword => 'Confirmer le mot de passe';

  @override
  String get resetPassword => 'RÃ©initialiser';

  @override
  String get resetCodeSetup => 'Code rÃ©initialisation mot de passe';

  @override
  String get resetCodeSetupHint =>
      'Conservez ce code pour rÃ©cupÃ©rer l\'accÃ¨s si oubli';

  @override
  String get passwordResetSuccess => 'Mot de passe rÃ©initialisÃ© avec succÃ¨s';

  @override
  String get invalidResetCode => 'Code de rÃ©initialisation incorrect';

  @override
  String get passwordsDoNotMatch => 'Les mots de passe ne correspondent pas';

  @override
  String get securityQuestionsNotConfigured =>
      'Utilisateur introuvable ou questions de sÃ©curitÃ© non configurÃ©es.';

  @override
  String get securityVerificationFailed =>
      'VÃ©rification Ã©chouÃ©e. RÃ©pondez correctement Ã  au moins 2 questions.';

  @override
  String get answerTwoOfThreeQuestions =>
      'RÃ©pondez correctement Ã  au moins 2 questions sur 3.';

  @override
  String get securityQuestionsDistinctRequired =>
      'Choisissez 3 questions de sÃ©curitÃ© diffÃ©rentes.';

  @override
  String get securityAnswersRequired =>
      'Veuillez renseigner les 3 rÃ©ponses de sÃ©curitÃ©.';

  @override
  String get chooseSecurityQuestion => 'Choisir une question';

  @override
  String get yourAnswer => 'Votre rÃ©ponse';

  @override
  String get securityQuestionsTitle => 'Questions de sÃ©curitÃ©';

  @override
  String get securityQuestionsDescription =>
      'Ces questions vous permettront de rÃ©cupÃ©rer votre mot de passe en cas d\'oubli.';

  @override
  String get networkConfiguration => 'Configuration rÃ©seau';

  @override
  String get machineMode => 'Mode de fonctionnement de la machine :';

  @override
  String get masterModeTitle => 'Mode MASTER (Principal)';

  @override
  String get masterModeSubtitle => 'HÃ©berge la base de donnÃ©es locale';

  @override
  String get clientModeTitle => 'Mode CLIENT (Secondaire)';

  @override
  String get clientModeSubtitle => 'Se connecte Ã  une machine MASTER';

  @override
  String get masterIpAddress => 'Adresse IP du MASTER';

  @override
  String get masterIpRequired =>
      'L\'adresse IP du MASTER est requise en mode client.';

  @override
  String get masterPort => 'Port MASTER';

  @override
  String get invalidPort => 'Port invalide';

  @override
  String get sharedToken => 'Token partagÃ©';

  @override
  String get sharedTokenHint => 'Token de sÃ©curitÃ© LAN (min. 8 caractÃ¨res)';

  @override
  String get sharedTokenMinLength =>
      'Le token partagÃ© doit contenir au moins 8 caractÃ¨res.';

  @override
  String get deviceName => 'Nom de la machine';

  @override
  String get backToLogin => 'Retour Ã  la connexion';

  @override
  String get initialSetup => 'Configuration initiale';

  @override
  String get setupDescription =>
      'Configurez votre boutique en quelques Ã©tapes';

  @override
  String get setupStep1 => 'Boutique';

  @override
  String get setupStep2 => 'Entreprise';

  @override
  String get setupStep3 => 'Administrateur';

  @override
  String get previous => 'PrÃ©cÃ©dent';

  @override
  String get next => 'Suivant';

  @override
  String get country => 'Pays';

  @override
  String get rccm => 'RCCM (enregistrement)';

  @override
  String get vat => 'TVA (optionnel)';

  @override
  String get chooseLogo => 'Choisir un logo';

  @override
  String get shopName => 'Nom de la boutique *';

  @override
  String get shopAddress => 'Adresse de la boutique';

  @override
  String get shopPhone => 'TÃ©lÃ©phone de la boutique';

  @override
  String get advancedOptions => 'Options avancÃ©es';

  @override
  String get shopEmail => 'Email de la boutique';

  @override
  String get niuNif => 'NIU / NIF (numÃ©ro fiscal)';

  @override
  String get logoReceipt => 'Logo (facturation)';

  @override
  String get logoSelected => 'Logo sÃ©lectionnÃ©';

  @override
  String get adminName => 'Nom de l\'administrateur';

  @override
  String get loginId => 'Identifiant de connexion';

  @override
  String get minChars => 'Minimum 6 caractÃ¨res';

  @override
  String get configure => 'Configurer';

  @override
  String get shopInfo => 'Informations boutique';

  @override
  String get dailyReport => 'Rapport quotidien';

  @override
  String get dailyReportSubtitle => 'Email (optionnel), Google Drive';

  @override
  String get choose => 'Choisir';

  @override
  String get newLogo => 'Nouveau logo';

  @override
  String get currentLogo => 'Logo actuel';

  @override
  String get pointOfSale => 'Point de vente';

  @override
  String get error => 'Erreur';

  @override
  String get logoReceiptShort => 'Logo (ticket de caisse)';

  @override
  String get noProductStock => 'Aucun produit en stock';

  @override
  String get noMovement => 'Aucun mouvement';

  @override
  String get loadMore => 'Charger plus';

  @override
  String get searchProduct => 'Rechercher un produit...';

  @override
  String get cart => 'Panier';

  @override
  String get emptyCart => 'Panier vide';

  @override
  String get optionalClient => 'Client (optionnel)';

  @override
  String get noClientOption => '-- Aucun --';

  @override
  String get promoCode => 'Code promo';

  @override
  String get validateSale => 'Valider la vente';

  @override
  String get noProduct => 'Aucun produit';

  @override
  String get addProduct => 'Ajouter un produit';

  @override
  String get stockManagement => 'Gestion du Stock';

  @override
  String get stockEntry => 'EntrÃ©e stock';

  @override
  String get inventory => 'Inventaire';

  @override
  String get movements => 'Mouvements';

  @override
  String get stockEntryTitle => 'EntrÃ©e de stock';

  @override
  String get quantity => 'QuantitÃ© *';

  @override
  String get reason => 'Raison (ex: RÃ©ception fournisseur)';

  @override
  String get validate => 'Valider';

  @override
  String get noSupplier => 'Aucun fournisseur';

  @override
  String get newSupplier => 'Nouveau fournisseur';

  @override
  String get editSupplier => 'Modifier le fournisseur';

  @override
  String get deleteSupplier => 'Supprimer le fournisseur';

  @override
  String deleteSupplierConfirm(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get paymentTerms => 'Conditions de paiement';

  @override
  String get noExpense => 'Aucune dÃ©pense';

  @override
  String get newExpense => 'Nouvelle dÃ©pense';

  @override
  String get editExpense => 'Modifier';

  @override
  String get deleteExpense => 'Supprimer la dÃ©pense';

  @override
  String get category => 'CatÃ©gorie *';

  @override
  String get amountFcfa => 'Montant (FCFA) *';

  @override
  String get details => 'Motif / DÃ©tails';

  @override
  String get optional => 'Optionnel';

  @override
  String get date => 'Date';

  @override
  String get invalidNumber => 'Nombre invalide';

  @override
  String get noPromotion => 'Aucune promotion';

  @override
  String get newPromotion => 'Nouvelle promotion';

  @override
  String get editPromotion => 'Modifier';

  @override
  String get deletePromotion => 'Supprimer la promotion';

  @override
  String deletePromotionConfirm(String code) {
    return 'Supprimer le code \"$code\" ?';
  }

  @override
  String get code => 'Code *';

  @override
  String get type => 'Type';

  @override
  String get percentage => 'Pourcentage';

  @override
  String get fixedAmount => 'Montant fixe';

  @override
  String get percentageLabel => 'Pourcentage (%)';

  @override
  String get start => 'Début';

  @override
  String get end => 'Fin';

  @override
  String get notConnected => 'Non connecté';

  @override
  String get offlineLocalOnly => 'Mode hors ligne - Données locales uniquement';

  @override
  String get mainSection => 'PRINCIPAL';

  @override
  String get lanClientOffline => 'CLIENT HORS LIGNE';

  @override
  String lanMasterChip(int port) {
    return 'MASTER:$port';
  }

  @override
  String lanClientChip(String ip, int port) {
    return 'CLIENT:$ip:$port';
  }
}
