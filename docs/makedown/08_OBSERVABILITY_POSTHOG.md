# Observabilité — PostHog

## Pourquoi une implémentation HTTP ?

Le package `posthog_flutter` ne cible pas Windows desktop. ElectraDesk utilise donc une implémentation **HTTP** compatible desktop.

## Activation

- `.env`: `POSTHOG_API_KEY`, `POSTHOG_HOST`
- En release uniquement
- Toggle runtime: `settings.posthog_enabled`

## Anonymisation

- Distinct id généré localement (SharedPreferences)
- Envoi côté PostHog sous forme **hashée**

## Feature flags

- Préchargement via `/decide/`
- Accès via `PosthogService.isFeatureEnabled(key)`

## Événements

- `app_start`
- `login_success` (inclut `user_role`, sans PII)

