# Observabilité — Sentry

## Activation

- Ajouter `SENTRY_DSN` dans `.env`
- En release uniquement
- Toggle runtime: `settings.sentry_enabled`

## Protection données

- `sendDefaultPii = false`
- Ne pas envoyer de données personnelles (pas d’utilisateur, pas de credentials)

## Où ça s’initialise

- `lib/main.dart`
- `lib/core/observability/sentry_service.dart`

