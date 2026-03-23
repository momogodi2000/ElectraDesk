# ElectraDesk

**Logiciel de Gestion de Boutique Électronique** by MONTHE NETWORK

ElectraDesk est une application de caisse et gestion de stock pour boutiques d'électronique, conçue pour Windows avec Flutter.

## Fonctionnalités principales

- **Point de vente (POS)** : Encaissement, panier, modes de paiement (Espèces, MTN MoMo, Orange Money, virement, crédit)
- **Gestion des produits** : Catalogue, catégories, stock, alertes de seuil
- **Clients** : Fiche client, crédit, points de fidélité
- **Rapports** : Rapport quotidien PDF, envoi par email (SMTP optionnel), sauvegarde Google Drive
- **Caisse** : Ouverture/fermeture de caisse, mouvements
- **Facturation** : Tickets professionnels avec QR code, logo boutique, statut PAYÉ, détail commande
- **Paramètres** : Informations boutique (nom, adresse, téléphone, logo), configuration des rapports

## Prérequis

- Flutter SDK ^3.11.0
- Windows 10/11 (application desktop)

## Installation

1. Cloner le dépôt et entrer dans le dossier
2. Créer un fichier .env à la racine (voir .env.example) - l'envoi d'email est optionnel
3. flutter pub get
4. dart run build_runner build --delete-conflicting-outputs
5. flutter run -d windows

## Build

flutter build windows

## Tests et analyse

flutter test
flutter analyze

## Documentation

| Fichier | Description |
|---------|-------------|
| [docs/DOCUMENTATION.md](docs/DOCUMENTATION.md) | Documentation technique complète |
| [docs/USER_GUIDE.md](docs/USER_GUIDE.md) | Guide utilisateur |
| [docs/OPTIMIZATION_ANALYSIS.md](docs/OPTIMIZATION_ANALYSIS.md) | Analyse des optimisations |
| [docs/BUSINESS_PROMOTION.md](docs/BUSINESS_PROMOTION.md) | Promotion commerciale et marketing |
