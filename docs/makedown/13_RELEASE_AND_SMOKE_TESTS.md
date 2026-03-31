# Release & Smoke tests (Windows + LAN)

## Versioning

- La version de l’app est gérée dans `pubspec.yaml` (champ `version:`).
- Les notes de version doivent être tenues dans `CHANGELOG.md`.

## Build Windows (release)

Commande :

```bash
flutter clean
flutter pub get
flutter test
flutter build windows --release
```

Artefacts :
- `build/windows/x64/runner/Release/` (exe + dll)

## CI

Workflow GitHub Actions : `.github/workflows/build.yml`
- `quality` : pub get + analyze + tests (+ coverage gate)
- `build_windows` : build release Windows

## Smoke tests LAN (checklist)

### Master
- Setup terminé (compte MASTER)
- Démarrer serveur LAN (si UI/feature activée)
- Vérifier accès token

### Client
- Se connecter au Master (IP/port + token)
- Tester lecture/écriture : produits, clients, retours, users (selon rôle)

### Scénarios POS
- Vente simple espèces
- Vente split (espèces + momo)
- Vente crédit (échéance) → vérifier entrée `credit_sales`
- Impression ticket (A4 + thermique)

### Catalogue
- Produit `isPublic = 1` visible
- Lien avec `t=` fonctionne
- Tunnel Cloudflare (si `cloudflared` installé) → URL publique OK

