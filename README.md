# ElectraDesk

ElectraDesk est une application Flutter desktop (offline-first) pour la gestion complète d'une boutique d'électronique: POS, stock, clients, rapports, impression de tickets et étiquettes.

## Project Overview

- Offline-first avec SQLite (Drift), sans backend obligatoire
- Flux POS orienté productivité caisse (clavier/scanner)
- Gestion catalogue produits, stock et alertes
- Reporting PDF, envoi email SMTP optionnel, sauvegarde Drive optionnelle
- Mode LAN (MASTER/CLIENT) pour multi‑poste
- Catalogue public optionnel (token + tunnel)
- Retours & SAV (workflow + impact stock)
- Timeout de session + écran de verrouillage

## Architecture

L'application suit une architecture modulaire:

- `lib/core`: configuration, base de données, DI, services transverses
- `lib/features/*`: modules métier par domaine (POS, produits, clients, etc.)
- `lib/shared`: widgets partagés et composants UI communs
- `lib/app`: bootstrap applicatif et routing

Flux principal:
`UI (pages/widgets) -> data services/repositories -> Drift (SQLite local)`

## QR / Barcode System

Le module produit supporte désormais:

- `barcode` (EAN-13 recommandé, généré automatiquement)
- `qrCode` (payload QR optionnel)

Principes:

- Génération automatique à la création d'un produit
- Persistance locale SQLite
- Index de performance pour lookup rapide en caisse:
  - `idx_products_barcode`
  - `idx_products_qr_code`

## POS Workflow With Scan Integration

Le POS supporte un workflow scanner-first:

- Champ scan dédié en autofocus continu (USB scanner clavier)
- Validation scanner: code + Entrée
- Lookup immédiat produit par `barcode` ou `qrCode`
- Ajout automatique au panier
- Feedback visuel + sonore (succès/échec)
- **Scan caméra**: sur Android/iOS, le bouton caméra ouvre un scanner live (`mobile_scanner`); sur Windows, fallback dialog de saisie manuelle du code

Objectif opérationnel: minimiser les interactions souris en caisse.

## Label Printing Module

Le module étiquettes produit est intégré:

- Prévisualisation PDF avant impression
- Impression unitaire (par produit) ou en lot (page catalogue)
- Contenu étiquette:
  - Nom produit
  - Prix (XAF/FCFA)
  - Code-barres
  - QR code (si présent)

## Database Strategy (Dev vs Production)

L'emplacement de la base de données dépend de l'environnement:

| Mode | Chemin |
|------|--------|
| **Développement** (`kDebugMode`) | `C:\Users\<USER>\Documents\ElectraDesk\dev\` (Windows) ou équivalent sur autres plateformes |
| **Production** (release .exe) | `C:\ProgramData\ElectraDesk\` (Windows) ou répertoire documents applicatif |

La séparation permet: tests sans polluer le projet, inspection manuelle en dev, et données de production persistantes et nettoyables à la désinstallation.

## Setup / Onboarding

Au premier lancement (aucun utilisateur), l'écran de configuration initiale permet de définir:

- Informations boutique: nom, adresse, téléphone, email
- **Informations légales**: pays, NIU/NIF, RCCM, TVA (adaptées au pays sélectionné)
- Logo (optionnel)
- Compte administrateur

Ces données alimentent les **tickets de caisse** et les rapports de manière automatique.

## Legal Compliance & Receipt System

Le module **Business Profile** (table `business_profiles`) stocke:

- Nom boutique, propriétaire, coordonnées, adresse, pays
- Numéros légaux: NIU/NIF, RCCM, TVA (optionnels selon pays)

Les **tickets/factures** générés incluent automatiquement:

- Logo, nom boutique, adresse, téléphone, email
- NIU/NIF, RCCM, TVA, pays
- Date/heure, caissier, détail des lignes, totaux HT/TVA/TTC, mode de paiement

Layout optimisé pour imprimantes thermiques (58mm/80mm) et A4.

## Documentation

Voir `docs/makedown/INDEX.md` (installation, configuration, LAN, sécurité, observabilité, catalogue, retours, POS paiements, session timeout).

## Setup

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
```

Pour Drift après modifications de schéma:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## Supported Hardware

- Barcode scanner USB (keyboard emulation)
- **Scanner caméra** (Android/iOS) via `mobile_scanner` pour scan live
- Thermal printers (58mm/80mm) pour tickets
- Imprimantes standard (A4) pour étiquettes PDF

## Contribution Guidelines

- Respecter l'architecture modulaire existante
- Éviter les refactors non nécessaires
- Ajouter/mettre à jour les tests avec chaque évolution métier
- Garantir `flutter analyze` propre et tests verts avant merge

## Documentation

| Fichier | Description |
|---------|-------------|
- [docs/makedown/INDEX.md](docs/makedown/INDEX.md) : index documentation (tech + produit)
- [docs/makedown/USER_GUIDE.md](docs/makedown/USER_GUIDE.md) : guide utilisateur
- [docs/makedown/OPTIMIZATION_ANALYSIS.md](docs/makedown/OPTIMIZATION_ANALYSIS.md) : analyse/perf
- [docs/makedown/BUSINESS_PROMOTION.md](docs/makedown/BUSINESS_PROMOTION.md) : marketing & commercial
