# Sécurité

## Principes

- **Offline-first**: données locales, contrôle d’accès via rôles.
- **Moins de données sensibles**: pas de PII envoyée vers Sentry; PostHog en distinct id hashé.
- **Protection LAN**: token partagé + contrôle des rôles.

## Stockage

- SQLite via Drift
- Secrets applicatifs (ex: SMTP password) via `flutter_secure_storage` si applicable

## Bonnes pratiques

- Valider/sanitizer les entrées (min/max, numeric-only, etc.)
- Ne pas logger de mots de passe / tokens

