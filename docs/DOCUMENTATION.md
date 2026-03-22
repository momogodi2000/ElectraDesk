# ElectraDesk - Documentation complète

## Vue d'ensemble

ElectraDesk est une application Flutter de gestion de boutique électronique pour Windows. Elle offre un point de vente (POS), une gestion des stocks, des clients, des rapports et une facturation professionnelle.

## Architecture

### Structure des dossiers

```
lib/
├── app/                 # Application, routeur
├── core/                # Constantes, base de données, DI, thème
├── features/            # Modules fonctionnels
│   ├── accounting/      # Comptabilité
│   ├── auth/            # Authentification, splash, login
│   ├── cash/            # Caisse (sessions, mouvements)
│   ├── clients/         # Gestion clients
│   ├── pos/             # Point de vente
│   ├── products/        # Catalogue produits
│   ├── reports/         # Rapports quotidiens, email, Drive
│   ├── setup/           # Configuration initiale
│   ├── settings/        # Paramètres, config rapports
│   ├── stock/           # Mouvements de stock
│   └── suppliers/       # Fournisseurs
└── shared/              # Widgets partagés (scaffold, drawer)
```

### Technologies

- **Flutter** : UI multiplateforme
- **Riverpod** : Gestion d'état
- **GoRouter** : Navigation
- **Drift** : Base SQLite locale
- **GetIt** : Injection de dépendances

## Modules détaillés

### 1. Authentification

- Connexion par login/mot de passe (hash SHA256)
- Rôles : ADMIN, utilisateur
- Redirection vers `/setup` si aucun utilisateur (configuration initiale)

### 2. Configuration initiale (Setup)

Page affichée au premier lancement. Permet de définir :

- Nom de la boutique *
- Adresse de la boutique
- Téléphone
- Logo (image) pour les tickets de facturation
- Nom de l'administrateur *
- Identifiant de connexion *
- Mot de passe * (min. 6 caractères)

### 3. Point de vente (POS)

- Panier avec produits, quantités, prix unitaire
- Modes de paiement : Espèces, MTN MoMo, Orange Money, Virement, Crédit
- Validation de vente avec déduction de stock
- Génération de numéro de facture (FAC-AAAAMMJJ-NNNN)
- Après vente : proposition d'imprimer le ticket

### 4. Ticket de facturation

Généré par `InvoiceTicketService` au format PDF (roll 80mm). Contient :

- Logo de la boutique (si configuré)
- Nom, adresse, téléphone de la boutique
- Numéro de facture
- Date et heure
- Nom de l'utilisateur ayant émis la vente
- Détail de la commande (référence, désignation, qty × prix, total)
- HT, TVA 19.25%, TTC
- Statut PAYÉ
- Mode de paiement
- QR code (données : facture|total|date|shop)
- Message de remerciement

### 5. Paramètres

- **Informations boutique** : nom, adresse, téléphone, logo (modifiable à tout moment)
- **Rapport quotidien** : configuration SMTP (optionnelle), Google Drive

### 6. Rapport quotidien

- Génération d'un PDF quotidien
- **Email (SMTP)** : Optionnel. Si activé, le PDF est envoyé par email. La configuration SMTP (host, port, user, password) est requise uniquement si l'envoi par email est activé.
- **Google Drive** : Sauvegarde optionnelle sur Drive

### 7. Base de données (Drift)

Tables principales : `Categories`, `Products`, `ProductImages`, `ProductSerialNumbers`, `StockMovements`, `InventoryCounts`, `Clients`, `Suppliers`, `Employees`, `Users`, `Sales`, `SaleItems`, `CreditSales`, `CashSessions`, `CashMovements`, `AuditLog`, `Settings`, `DailyReportLog`.

Settings (clé-valeur) : `shop_name`, `shop_address`, `shop_phone`, `shop_logo_path`, `report_send_email`, config SMTP, etc.

## Configuration

### Variables d'environnement (.env)

- `SENDGRID_API_KEY` : (optionnel)
- `GOOGLE_CLIENT_ID` : pour Google Drive
- `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASSWORD` : pour l'envoi d'email (optionnel)

### Thème

`lib/core/theme/app_theme.dart` : thème clair/sombre, Material 3, couleur primaire #1565C0.

## Modules pouvant être ajoutés

Conformément à la logique métier d'ElectraDesk, les modules suivants sont des extensions naturelles :

1. **Promotions / Remises** : codes promo, remises par catégorie, dates de validité
2. **Points de fidélité** : règles d'attribution, échange contre réduction
3. **Commandes fournisseurs** : bons de commande, réception, factures fournisseur
4. **Gestion des dépenses** : dépenses courantes (loyer, électricité, etc.)
5. **Multi-entrepôts** : gestion de stock par emplacement
6. **Rapports planifiés** : génération automatique à heure fixe
7. **Alertes stock bas** : notifications quand stock < seuil
8. **Sauvegarde / Restauration** : export/import de la base de données

## Tests

Les tests unitaires couvrent :

- `auth_repository_test`
- `client_repository_test`
- `accounting_repository_test`
- `dashboard_repository_test`
- `pos_service_test`
- `pos_cart_item_test`
- `daily_report_service_test`
- `email_report_service_test`
- `env_config_test`
- `connectivity_service_test`
- `currency_formatter_test`

Exécuter : `flutter test`

## Commandes utiles

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d windows
flutter build windows
flutter test
flutter analyze
```
