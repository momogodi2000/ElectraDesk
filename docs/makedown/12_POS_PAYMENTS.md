# POS — Paiements (multi‑paiement, espèces reçues, crédit)

## Objectif

Permettre la validation d’une vente avec :
- un ou plusieurs moyens de paiement (multi‑paiement)
- saisie **espèces reçues** + calcul du **rendu**
- paiement **crédit** avec échéance

## Modèle de données

- `sale_payments` : lignes de paiement d’une vente (mode + amount TTC)
- `credit_sales` : suivi du montant dû + date d’échéance quand une partie est en `credit`

## Règles

- La somme des lignes de paiement doit être égale au total TTC de la vente (tolérance faible côté validation).
- Si `credit` est présent :
  - création d’une entrée `credit_sales` (échéance configurable, défaut +30 jours)
- Les mouvements de caisse (`cash_movements`) sont créés sur la **partie espèces** uniquement.

## UI

Dans le POS :
- bouton “Modifier” sur le bloc paiement → saisie par mode
- saisie “Espèces reçues” → affichage du “Rendu” dans le résumé
- sélection de la date d’échéance crédit (si utilisé)

## Tickets Unicode (polices)

Par défaut, les tickets PDF utilisent une police standard qui peut afficher des warnings (Unicode limité).

Pour activer une police Unicode (accents, symboles) :
- déposer des fichiers `.ttf` (ex: **Noto Sans**) sur le poste
- renseigner dans la table `settings` :
  - `pdf_font_regular_path` : chemin vers `NotoSans-Regular.ttf`
  - `pdf_font_bold_path` : chemin vers `NotoSans-Bold.ttf` (optionnel)

Exemple Windows (à adapter) :
- `C:\ProgramData\ElectraDesk\fonts\NotoSans-Regular.ttf`
- `C:\ProgramData\ElectraDesk\fonts\NotoSans-Bold.ttf`

