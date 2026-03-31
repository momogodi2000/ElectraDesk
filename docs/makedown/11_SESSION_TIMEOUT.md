# Timeout de session & verrouillage (inactivité)

## Objectif

Réduire les risques en boutique (poste de caisse laissé sans surveillance) via :
- détection d’inactivité
- passage sur un écran **verrouillé** (sans déconnecter immédiatement)
- déverrouillage par mot de passe

## Fonctionnement

- L’activité utilisateur est enregistrée globalement (événements pointer).
- Un watchdog vérifie périodiquement si la session a expiré.
- Si expirée :
  - l’app passe en mode **lock**
  - redirection vers `/lock`

## Paramétrage

Le délai se règle dans **Paramètres** → “Session timeout” (minutes).

## Pages / routes

- `/lock` : écran de verrouillage.

## Notes

- Le lock ne remplace pas une authentification forte ; il améliore la sécurité opérationnelle au quotidien.

