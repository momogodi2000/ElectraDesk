/// Application-wide constants for ElectraDesk
class AppConstants {
  AppConstants._();

  static const String appName = 'ElectraDesk';
  static const String appFullName = 'Gestion Boutique Électronique';
  static const String publisher = 'ETS MONTHE NETWORK';

  static const double defaultVatRate = 0.1925; // 19.25% TVA Cameroun
  static const String defaultCurrency = 'XAF';

  static const List<String> productStatuses = [
    'actif',
    'inactif',
    'rupture',
    'commande',
  ];

  static const List<String> paymentModes = [
    'especes',
    'mtn_momo',
    'orange_money',
    'virement',
    'credit',
  ];

  static const List<String> userRoles = [
    'ADMIN',
    'CAISSIER',
    'VENDEUR',
    'COMPTABLE',
  ];
}
