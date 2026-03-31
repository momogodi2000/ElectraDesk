# LAN Mode (MASTER/CLIENT)

## Objectif

Permettre à des postes **CLIENT** (lecture/écriture) de passer par un poste **MASTER** sur le LAN, sans backend cloud obligatoire.

## Composants

- `LanServerService`: API HTTP (shelf) sur le MASTER
- `LanClientService`: client HTTP sur le CLIENT
- `NetworkDataAccess`: “switching” local vs remote selon le mode configuré

## Sécurité

- Token partagé via header `x-electradesk-token`
- Rôle via header `x-electradesk-role`
- Les routes d’écriture demandent `ADMIN` ou `MASTER` (côté server)

