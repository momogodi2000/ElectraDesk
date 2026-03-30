# ElectraDesk - Documentation complète

**Logiciel de Gestion de Boutique Électronique**  
**Par MONTHE NETWORK**  
**Version 1.0.0**

---

## Table des matières

1. [Vue d'ensemble](#1-vue-densemble)
2. [Guide utilisateur](#2-guide-utilisateur)
3. [Pile technique (Tech Stack)](#3-pile-technique-tech-stack)
4. [Architecture](#4-architecture)
5. [Installation et déploiement](#5-installation-et-déploiement)
6. [Configuration](#6-configuration)
7. [Base de données](#7-base-de-données)
8. [Sécurité](#8-sécurité)
9. [Dépannage](#9-dépannage)

---

## 1. Vue d'ensemble

### 1.1 Description

ElectraDesk est une application desktop Windows de gestion pour boutiques d'électronique : point de vente (POS), gestion des stocks, clients, fournisseurs, rapports et facturation.

### 1.2 Public cible

- Boutiques d'électronique et téléphonie
- Revendeurs de matériel informatique
- Commerces multi-produits avec gestion de stock

### 1.3 Fonctionnalités principales

| Module | Description |
|--------|-------------|
| **Point de vente (POS)** | Encaissement, panier, modes de paiement (Espèces, MTN MoMo, Orange Money, virement, crédit), promotions, fidélité |
| **Produits** | Catalogue, catégories, références, prix, seuils d'alerte |
| **Stock** | Mouvements, inventaires, entrées/sorties |
| **Clients** | Fiches clients, crédit, points de fidélité |
| **Fournisseurs** | Répertoire fournisseurs |
| **Commandes fournisseurs** | Bons de commande, statuts (brouillon, envoyé) |
| **Promotions** | Remises, codes promo |
| **Dépenses** | Suivi des dépenses (loyer, électricité, etc.) |
| **Caisse** | Ouverture/fermeture de caisse, mouvements |
| **Comptabilité** | Rapports de ventes, export Excel, impression PDF |
| **Rapports quotidiens** | PDF, envoi email (SMTP), Google Drive |
| **Paramètres** | Infos boutique, thème, langue (FR/EN), clavier virtuel |
| **Sauvegarde** | Export/import de la base de données |

---

## 2. Guide utilisateur

### 2.1 Premier lancement

1. **Configuration initiale**  
   Au premier lancement, l'assistant de configuration demande :
   - Nom de la boutique *
   - Adresse, téléphone, email, NIU/NIF
   - Logo (optionnel)
   - Nom et identifiants de l'administrateur *

2. **Connexion**  
   Utilisez l'identifiant et le mot de passe créés pour vous connecter.

### 2.2 Point de vente

1. Recherchez un produit par référence, désignation ou marque
2. Cliquez sur un produit pour l'ajouter au panier (quantité modifiable)
3. Sélectionnez un client (optionnel) pour la fidélité
4. Appliquez un code promo (optionnel)
5. Utilisez les points fidélité pour une réduction (optionnel)
6. Choisissez le mode de paiement et validez
7. Imprimez le ticket si souhaité

### 2.3 Gestion des produits

- **Ajouter** : bouton "Nouveau" → formulaire
- **Modifier** : clic sur un produit ou icône crayon
- **Stock** : seuil d'alerte pour signaler les stocks faibles

### 2.4 Gestion des clients

- **Ajouter** : bouton "Nouveau client"
- **Modifier / Supprimer** : menu ⋮ sur une carte client
- **Fidélité / Historique** : voir les points et transactions

### 2.5 Caisse

- **Ouvrir la caisse** : montant initial
- **Fermer la caisse** : solde de clôture
- **Mouvements** : entrées/sorties manuelles

### 2.6 Paramètres

- **Thème** : clair, sombre, système
- **Langue** : Français, English, Système
- **Clavier** : clavier virtuel de l'app ou clavier du périphérique
- **Informations boutique** : nom, adresse, logo
- **Rapport quotidien** : configuration email, Google Drive

### 2.7 Emplacement des données

- **Windows** : `C:\ProgramData\ElectraDesk\`
  - Base de données : `electradesk.db`
  - Logo : `electradesk_logo\`
  - Exports/rapports par défaut : dossier ElectraDesk

---

## 3. Pile technique (Tech Stack)

| Couche | Technologie |
|--------|-------------|
| **UI** | Flutter 3.x, Material 3 |
| **État** | Riverpod |
| **Navigation** | GoRouter |
| **Base de données** | SQLite via Drift |
| **Injection de dépendances** | GetIt |
| **PDF** | pdf, printing |
| **Excel** | excel |
| **Localisation** | flutter_localizations (ARB) |
| **Environnement** | flutter_dotenv |
| **Stockage sécurisé** | flutter_secure_storage |
| **Email** | mailer |
| **QR codes** | qr_flutter |
| **Fichiers** | file_picker, path_provider |

### Versions minimales

- Flutter SDK ^3.11.0
- Dart ^3.11.0
- Windows 10/11 (17763+)

---

## 4. Architecture

### 4.1 Structure des dossiers

```
lib/
├── app/                    # Application, routeur
├── core/                   # Configuration, base de données, DI, thème
│   ├── config/             # AppDataPathService, SecureCredentials, EnvConfig
│   ├── database/           # Schéma Drift
│   ├── di/                 # Injection de dépendances
│   ├── theme/              # Thème app
│   └── ...
├── features/               # Modules fonctionnels
│   ├── accounting/         # Comptabilité
│   ├── auth/               # Authentification
│   ├── backup/             # Sauvegarde
│   ├── cash/               # Caisse
│   ├── clients/            # Clients
│   ├── dashboard/          # Tableau de bord
│   ├── expenses/           # Dépenses
│   ├── loyalty/            # Fidélité
│   ├── pos/                # Point de vente
│   ├── products/           # Produits
│   ├── promotions/         # Promotions
│   ├── purchase_orders/    # Commandes fournisseurs
│   ├── reports/            # Rapports quotidiens
│   ├── setup/              # Configuration initiale
│   ├── settings/           # Paramètres
│   ├── stock/              # Stock
│   └── suppliers/          # Fournisseurs
├── l10n/                   # Fichiers de traduction (ARB)
└── shared/                 # Widgets partagés (scaffold, virtual keyboard, etc.)
```

### 4.2 Flux de données

- **Repositories** : accès à la base Drift
- **Services** : logique métier (POS, facturation, rapports, etc.)
- **Providers** : état global (auth, thème, langue, clavier)
- **Pages** : UI et interactions

---

## 5. Installation et déploiement

### 5.1 Développement

```bash
git clone <repo>
cd zidan
cp .env.example .env   # Configurer selon besoin
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d windows
```

### 5.2 Build release

```bash
flutter build windows
```

### 5.3 Création de l'installateur (Inno Setup)

1. Installer Inno Setup 6.x
2. Ouvrir `installer/setup.iss`
3. Compiler (Build → Compile)

**Sortie :** `dist/ElectraDesk-Setup-1.0.0.exe`

### 5.4 Comportement de l'installateur

- **Installation** : copie des fichiers dans `Program Files\ElectraDesk`
- **Données** : créées dans `C:\ProgramData\ElectraDesk\` au premier lancement
- **Désinstallation** :
  - Ouverture du questionnaire de feedback (HTML)
  - Suppression de l’application
  - Suppression de `C:\ProgramData\ElectraDesk\`

---

## 6. Configuration

### 6.1 Variables d'environnement (.env)

| Variable | Description | Obligatoire |
|----------|-------------|-------------|
| `GOOGLE_CLIENT_ID` | Client ID pour Google Drive | Non |
| `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASSWORD` | SMTP pour envoi d’emails | Non |
| `SENDGRID_API_KEY` | Clé SendGrid (alternative) | Non |

### 6.2 Configuration Formspree (feedback désinstallation)

1. Créer un formulaire sur [formspree.io](https://formspree.io)
2. Noter l’ID du formulaire
3. Modifier `installer/uninstall_survey.html` : remplacer `YOUR_FORM_ID` par cet ID
4. Les réponses seront envoyées à l’email associé au compte Formspree

---

## 7. Base de données

### 7.1 Tables principales

- **Categories**, **Products**, **ProductImages**, **ProductSerialNumbers**
- **StockMovements**, **InventoryCounts**
- **Clients**, **Suppliers**, **Employees**, **Users**
- **Sales**, **SaleItems**, **CreditSales**
- **CashSessions**, **CashMovements**
- **AuditLog**, **Settings**, **DailyReportLog**
- **Promotions**, **LoyaltyTransactions**
- **PurchaseOrders**, **PurchaseOrderItems**
- **Expenses**, **Warehouses**

### 7.2 Sauvegarde

- **Paramètres → Sauvegarde** : export manuel de la base
- Restauration : import du fichier .db exporté

---

## 8. Sécurité

- Mots de passe hashés (SHA256)
- Rôles utilisateur (ADMIN, etc.)
- Stockage des credentials SMTP via `flutter_secure_storage`
- Données locales uniquement (pas de cloud obligatoire)

---

## 9. Dépannage

| Problème | Solution |
|----------|----------|
| Erreur au démarrage | Vérifier que la base existe dans `C:\ProgramData\ElectraDesk\` |
| Export Excel échoue | Vérifier les droits en écriture sur le dossier de destination |
| Email non envoyé | Vérifier la configuration SMTP et les paramètres du rapport |
| Clavier virtuel ne s’affiche pas | Vérifier Paramètres → Clavier : "Clavier virtuel" sélectionné |
| Données perdues après désinstallation | Normal : la désinstallation supprime toutes les données. Faire une sauvegarde avant. |

---

## Références

- [Flutter](https://flutter.dev)
- [Drift](https://drift.simonbinder.eu)
- [Riverpod](https://riverpod.dev)
- [Inno Setup](https://jrsoftware.org/isinfo.php)
