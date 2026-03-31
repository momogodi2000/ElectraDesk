# Changelog

All notable changes to this project will be documented in this file.

## Unreleased

### Added
- Retours & SAV: création depuis facture (lignes vendues), approve/reject, impact stock, endpoints LAN.
- Session lock: écran `/lock` après inactivité (timeout paramétrable).
- POS paiements: split payments + espèces reçues (rendu) + crédit (échéance) + `sale_payments`.
- Catalogue: partage lien (token) + QR dans l’admin.

### Changed
- Migrations Drift: ajouts tables `sale_payments`, `return_cases`, `return_items`.

