# Configuration

## `.env`

Le fichier `.env` est inclus comme **template**. Ne mets pas de secrets en clair dans Git en production.

### Variables principales

- `APP_NAME`: nom utilisé dans certains écrans/rapports.

### SMTP (rapports email)

- `SMTP_HOST`
- `SMTP_PORT`
- `SMTP_USE_TLS`

### Google Drive

- `GOOGLE_CLIENT_ID`

### Observabilité

- `SENTRY_DSN`: DSN Sentry (si vide, désactivé). **Actif uniquement en release**.
- `POSTHOG_API_KEY`: clé PostHog (si vide, désactivé). **Actif uniquement en release**.
- `POSTHOG_HOST`: host PostHog (cloud ou self-hosted).

### Catalogue

- `CATALOG_BIND_HOST`
- `CATALOG_BIND_PORT`

## Toggles runtime (DB)

Ces toggles sont stockés dans `settings` (SQLite/Drift):

- `sentry_enabled` (0/1)
- `posthog_enabled` (0/1)
- `catalog_token` (auto-généré)

