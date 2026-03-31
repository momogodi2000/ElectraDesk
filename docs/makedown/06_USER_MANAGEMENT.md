# Gestion des utilisateurs (MASTER-only)

## Rôles

- `MASTER`: super-admin (gestion utilisateurs + accès admin)
- `ADMIN`: admin standard
- `CAISSIER`, `VENDEUR`, `COMPTABLE`

## État utilisateur

- `users.isActive` (1/0)

## Accès UI

- La page `/users` est protégée: **uniquement MASTER**.

## LAN

- Côté `LanServerService`, les endpoints `/api/v1/users` nécessitent `ADMIN` ou `MASTER`.
- Les opérations sur un utilisateur `MASTER` sont restreintes (pas de suppression du dernier MASTER).

