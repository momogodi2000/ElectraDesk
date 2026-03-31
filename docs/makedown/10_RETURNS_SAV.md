# Retours & SAV

## Objectif

Permettre la gestion des **retours** (et SAV basique) en boutique, avec :
- **Liaison à une vente** (facture / `invoiceNumber`)
- **Workflow** : `requested` → `approved` ou `rejected`
- **Impact stock** : à l’approbation, les quantités retournées reviennent en stock + mouvement `entree`

## Modèle de données (Drift)

- `return_cases`
  - `saleId` (nullable) : lien vers `sales.id`
  - `invoiceNumber` (nullable) : cache/lookup rapide (ex: `FAC-YYYYMMDD-0001`)
  - `status` : `requested | approved | rejected`
  - `refundAmount` : total calculé des lignes de retour
  - `userId` : utilisateur qui a créé la demande
  - `createdAt`, `updatedAt`
- `return_items`
  - `returnCaseId`
  - `productId`
  - `qty`
  - `unitPrice`, `total`

## Règles métier clés

- **Sélection facture** : on charge les lignes vendues (`sale_items`) via `invoiceNumber`.
- **Max retournable** : \(qtySold - qtyAlreadyReturned\) (les retours `rejected` ne comptent pas).
- **Approuver** :
  - passe `return_cases.status` à `approved`
  - **+stock** sur `products.qtyStock`
  - insère un `stock_movements` de type `entree` avec `reason = Retour <invoice>`
- **Rejeter** :
  - passe `return_cases.status` à `rejected`
  - pas d’impact stock

## UI

Page : `/returns` (navigation “Retours & SAV”).

Création :
- saisie facture + bouton **Charger**
- sélection des quantités à retourner par ligne (sans dépasser le max)
- “Approuver / Rejeter” depuis la liste

## LAN (parité)

Endpoints LAN (Master) :
- `GET /api/v1/returns`
- `POST /api/v1/returns`
- `PUT /api/v1/returns/<id>` (status)
- `GET /api/v1/sales/by-invoice/<invoice>` (détails vente + max retournable)

Sécurité :
- endpoints protégés par token LAN + rôle (écriture = ADMIN/MASTER).

