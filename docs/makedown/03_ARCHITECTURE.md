# Architecture

## Structure

```
lib/
  app/                 # App root + router
  core/                # DB, DI, réseau LAN, observabilité, etc.
  features/            # Domain modules (pos, products, ...)
  l10n/                # i18n (ARB)
  shared/              # Widgets partagés
```

## Data flow (offline-first)

UI (pages/widgets) → repositories/services → Drift (SQLite).

## Dépendances clés

- Drift (SQLite)
- Riverpod (state)
- GoRouter (navigation)
- GetIt (DI)
- Shelf (serveurs locaux: LAN master API + catalogue)

