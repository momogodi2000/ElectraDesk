# Catalogue public (local)

## Objectif

Exposer un catalogue “public” depuis l’app offline via un serveur local (Shelf), filtré par produits `isPublic=1`.

## Sécurité

- Token obligatoire: query `t=...`
- Token stocké en DB: `settings.catalog_token`

## Serveur

- Service: `CatalogServerService`
- Routes:
  - `/catalog`
  - `/p/<id>`
  - `/img/<id>`

## Admin UI

- Page: `/catalog-admin` (MASTER-only)
- Boutons:
  - Démarrer/Arrêter serveur local
  - Tunnel Cloudflare “quick” via binaire `cloudflared` (doit être installé)

## Tunnel Cloudflare (quick)

Le quick tunnel utilise:

```bash
cloudflared tunnel --url http://127.0.0.1:8099
```

L’URL `trycloudflare.com` détectée est affichée dans l’UI.

