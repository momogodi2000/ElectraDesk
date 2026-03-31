# Installation & Build

## Pré-requis

- Flutter SDK (Dart inclus)
- Windows 10/11

## Setup (dev)

```bash
flutter clean
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter run -d windows
```

## Build release (Windows)

```bash
flutter build windows
```

