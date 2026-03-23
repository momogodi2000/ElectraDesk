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
  String get appFullName => 'Gestion Boutique Électronique';

  @override
  String get login => 'Connexion';

  @override
  String get logout => 'Déconnexion';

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
  String get warehouses => 'Entrepôts';

  @override
  String get expenses => 'Dépenses';

  @override
  String get cash => 'Caisse';

  @override
  String get accounting => 'Comptabilité';

  @override
  String get backup => 'Sauvegarde';

  @override
  String get settings => 'Paramètres';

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
  String get monthExpenses => 'Dépenses du mois';

  @override
  String get closed => 'Fermée';

  @override
  String get noClient => 'Aucun client';

  @override
  String get noSale => 'Aucune vente sur la période';

  @override
  String salesCount(int count) {
    return 'Ventes ($count)';
  }

  @override
  String get revenue => 'Chiffre d\'affaires (période)';

  @override
  String get exportExcel => 'Exporter en Excel';

  @override
  String get printReport => 'Imprimer le rapport';

  @override
  String get theme => 'Thème de l\'application';

  @override
  String get language => 'Langue';

  @override
  String get keyboard => 'Clavier';

  @override
  String get appVirtualKeyboard => 'Clavier virtuel';

  @override
  String get deviceKeyboard => 'Clavier du périphérique';

  @override
  String get light => 'Clair';

  @override
  String get dark => 'Sombre';

  @override
  String get system => 'Système';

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
  String get phone => 'Téléphone';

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
  String get loyaltyHistory => 'Fidélité / Historique';

  @override
  String get deleteClient => 'Supprimer le client';

  @override
  String deleteClientConfirm(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get loyalty => 'Fidélité';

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
  String get initialSetup => 'Configuration initiale';

  @override
  String get setupDescription =>
      'Configurez votre boutique et créez le compte administrateur';

  @override
  String get shopName => 'Nom de la boutique *';

  @override
  String get shopAddress => 'Adresse de la boutique';

  @override
  String get shopPhone => 'Téléphone de la boutique';

  @override
  String get advancedOptions => 'Options avancées';

  @override
  String get shopEmail => 'Email de la boutique';

  @override
  String get niuNif => 'NIU / NIF (numéro fiscal)';

  @override
  String get logoReceipt => 'Logo (facturation)';

  @override
  String get logoSelected => 'Logo sélectionné';

  @override
  String get adminName => 'Nom de l\'administrateur';

  @override
  String get loginId => 'Identifiant de connexion';

  @override
  String get minChars => 'Minimum 6 caractères';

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
  String get stockEntry => 'Entrée stock';

  @override
  String get inventory => 'Inventaire';

  @override
  String get movements => 'Mouvements';

  @override
  String get stockEntryTitle => 'Entrée de stock';

  @override
  String get quantity => 'Quantité *';

  @override
  String get reason => 'Raison (ex: Réception fournisseur)';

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
  String get noExpense => 'Aucune dépense';

  @override
  String get newExpense => 'Nouvelle dépense';

  @override
  String get editExpense => 'Modifier';

  @override
  String get deleteExpense => 'Supprimer la dépense';

  @override
  String get category => 'Catégorie *';

  @override
  String get amountFcfa => 'Montant (FCFA) *';

  @override
  String get details => 'Motif / Détails';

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
}
