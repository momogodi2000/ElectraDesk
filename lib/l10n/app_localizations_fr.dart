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
}
