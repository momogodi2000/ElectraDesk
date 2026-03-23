# ElectraDesk - Analyse d'optimisation des interfaces et modules

**Date:** 2026-03  
**Version:** 1.0.0

## Résumé exécutif

Ce document identifie les interfaces et modules ElectraDesk à optimiser pour améliorer les performances, l’ergonomie et la maintenabilité.

---

## 1. Interfaces à optimiser

### 1.1 Point de vente (POS) – **Priorité haute**

| Aspect | Problème | Recommandation |
|--------|----------|----------------|
| **Chargement initial** | `_loadProducts()` charge tous les produits actifs en mémoire | Pagination ou chargement progressif (ex. 50 premiers + lazy load) |
| **Recherche** | Filtrage en mémoire sur liste complète à chaque frappe | Indexer les produits ou recherche SQL avec `LIKE` côté base |
| **Grille produits** | `ListView.builder` sans `itemExtent`/`cacheExtent` | Fixer `itemExtent` ou `cacheExtent` pour optimiser le scroll |
| **Panier** | Rebuild complet du panier à chaque modification | Extraire le panier dans un widget dédié avec `const` où possible |
| **Validation** | Blocage UI pendant `_validating` | Désactiver uniquement le bouton, garder l’UI réactive |

**Fichier :** `lib/features/pos/presentation/pages/pos_page.dart`

### 1.2 Produits – **Priorité haute**

| Aspect | Problème | Recommandation |
|--------|----------|----------------|
| **Liste produits** | Tous les produits chargés en une fois | Pagination (ex. 100 par page) ou `ListView.builder` avec chargement à la demande |
| **Formulaires** | `ProductFormDialog` ouverture/fermeture répétée | Conserver le contexte du formulaire pour éviter des chargements inutiles |
| **Double action** | `onTap` et `IconButton` ouvrent le même dialogue | Un seul point d’entrée pour éditer |
| **Images produits** | Absence de gestion d’images optimisée | Chargement asynchrone, cache, placeholders pour images lourdes |

**Fichier :** `lib/features/products/presentation/pages/products_page.dart`

### 1.3 Stock – **Priorité moyenne**

| Aspect | Problème | Recommandation |
|--------|----------|----------------|
| **Onglets** | Changement d’onglet recharge toute la liste | Garder en cache les listes déjà chargées |
| **Mouvements** | `ListView.builder` sans pagination | Limiter l’historique affiché (ex. 500 derniers) |
| **Chaines** | Chaînes en dur non localisées | Utiliser `l10n` (ex. "Aucun produit en stock", "Aucun mouvement") |

**Fichier :** `lib/features/stock/presentation/pages/stock_page.dart`

### 1.4 Clients – **Priorité moyenne**

| Aspect | Problème | Recommandation |
|--------|----------|----------------|
| **Recherche** | Filtrage en mémoire | Recherche SQL avec index sur nom/téléphone/email |
| **Historique fidélité** | Chargement synchrone dans le dialogue | Charger l’historique de façon asynchrone avec indicateur de chargement |
| **Liste** | Pas de pagination | Pagination si > 200 clients |

**Fichier :** `lib/features/clients/presentation/pages/clients_page.dart`

### 1.5 Comptabilité – **Priorité moyenne**

| Aspect | Problème | Recommandation |
|--------|----------|----------------|
| **Export Excel** | N+1 pour les clients | Joindre les clients dans la requête SQL initiale |
| **Rapport PDF** | Génération synchrone | Mettre en place un état de chargement et éviter de bloquer l’UI |
| **Période** | Filtres par défaut peu adaptés | Proposer des presets (aujourd’hui, semaine, mois, année) |

**Fichiers :** `lib/features/accounting/presentation/pages/accounting_page.dart`, `accounting_repository.dart`, `sales_export_service.dart`

### 1.6 Paramètres – **Priorité basse**

| Aspect | Problème | Recommandation |
|--------|----------|----------------|
| **Dialogue boutique** | Utilisation de `TextField` au lieu de `AppTextField` | Remplacer pour activer le clavier virtuel de l’app si nécessaire |
| **Rapport config** | Navigation et états à clarifier | Clarifier le flux (SMTP, Drive, etc.) |

**Fichier :** `lib/features/settings/presentation/pages/settings_page.dart`

---

## 2. Modules à optimiser

### 2.1 Base de données (Drift)

| Aspect | Problème | Recommandation |
|--------|----------|----------------|
| **Requêtes** | Certaines requêtes chargent tout le tableau | Limiter avec `limit()`, `orderBy()`, `where()` |
| **Index** | Index implicites uniquement | Ajouter des index sur colonnes fréquemment recherchées (ex. `products.ref`, `clients.name`, `sales.createdAt`) |
| **Migrations** | Schéma versionné, migrations à maintenir | Tester les migrations sur des copies de BDD de prod |

### 2.2 Repositories

| Module | Problème | Recommandation |
|--------|----------|----------------|
| `AccountingRepository` | `getSalesInRange` peut retourner beaucoup de lignes | Pagination ou agrégation côté SQL |
| `ProductRepository` | Pas de pagination | Méthode `getProducts(page, limit)` |
| `ClientRepository` | `getAllClients()` charge tout | Méthode avec pagination ou recherche |
| `DashboardRepository` | Requêtes multiples pour le dashboard | Regrouper en une seule requête ou vue si possible |

### 2.3 Services

| Service | Problème | Recommandation |
|---------|----------|----------------|
| `DailyReportService` | Génération PDF synchrone | Indicateur de progression ou exécution en arrière-plan |
| `SalesExportService` | Boucle N+1 pour les noms clients | Utiliser une jointure ou un préchargement des clients |
| `EmailReportService` | Timeout possible sur SMTP lent | Timeout explicite, retry, feedback utilisateur |
| `DriveBackupService` | Uploads potentiellement longs | Feedback de progression (barre de progression) |

### 2.4 Clavier virtuel

| Aspect | Problème | Recommandation |
|--------|----------|----------------|
| **Animation** | Animation à chaque ouverture | Vérifier les performances sur machines plus lentes |
| **Overlay** | Widget monté même si non utilisé | Montage différé pour limiter l’impact au démarrage |

---

## 3. Plan d’action suggéré

### Phase 1 – Impact élevé, effort modéré
1. Pagination sur les listes (produits, clients, ventes)
2. Optimisation de `SalesExportService` (suppression du N+1)
3. Recherche SQL pour le POS au lieu du filtrage en mémoire

### Phase 2 – UX
4. Loading states et feedback sur export/impression
5. Localisation des chaînes restantes (stock, fournisseurs, etc.)
6. `AppTextField` dans le dialogue boutique des paramètres

### Phase 3 – Maintenance
7. Index sur les colonnes de recherche
8. Tests de charge sur gros volumes
9. Profilage avec Flutter DevTools

---

## 4. Métriques à surveiller

- Temps de chargement du POS
- Temps d’export Excel (ex. 1000 ventes)
- Temps de génération du rapport PDF
- Utilisation mémoire avec 500+ produits
- Fluidité du scroll sur les grandes listes

---

## 5. Profilage avec Flutter DevTools

### Démarrer le profilage

1. Lancez l'app en mode debug : `flutter run -d windows`
2. Ouvrez DevTools : bouton "Open DevTools" dans la console, ou `dart devtools`
3. Connectez-vous à l'app en cours d'exécution

### Outils utiles

| Onglet | Usage |
|--------|-------|
| **Performance** | Enregistrer une session pour analyser les frames, le temps CPU, les rebuilds |
| **CPU Profiler** | Identifier les fonctions lentes, les hot spots |
| **Memory** | Détecter les fuites mémoire, l'utilisation du heap |
| **Network** | Si l'app fait des appels réseau (email, Drive) |

### Scénarios à profiler

- **POS** : Recherche produit → ajout au panier → validation
- **Catalogue** : Scroll sur une liste de 200+ produits
- **Export Excel** : Exporter 500 ventes
- **Comptabilité** : Charger les ventes sur 1 an

### Bonnes pratiques

- Profiler en **release mode** pour des métriques réalistes
- Garder 60 FPS (16 ms par frame) pour une UI fluide
- Surveiller les `setState` excessifs et les rebuilds inutiles
