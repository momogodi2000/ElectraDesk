#!/bin/bash

# EasyGestion Desktop - macOS DMG Builder
# Builds the Flutter app and packages it as a .dmg file
# Requires: create-dmg (brew install create-dmg)

APP_NAME="electradesk"
APP_DISPLAY_NAME="ElectraDesk"
BUILD_DIR="build/macos/Build/Products/Release"
DMG_NAME="ElectraDesk-Installer.dmg"

echo "Building Flutter app..."
flutter build macos --release

echo "Creating DMG..."
if ! command -v create-dmg &> /dev/null; then
    echo "Error: create-dmg is not installed. Please install it with: brew install create-dmg"
    exit 1
fi

if [ -f "$DMG_NAME" ]; then
    rm "$DMG_NAME"
fi

# Flutter macOS app is named after the project (easygestion_desktop.app)
create-dmg \
  --volname "$APP_DISPLAY_NAME Installer" \
  --volicon "assets/logo/logo.png" \
  --window-pos 200 120 \
  --window-size 800 400 \
  --icon-size 100 \
  --icon "$APP_NAME.app" 200 190 \
  --hide-extension "$APP_NAME.app" \
  --app-drop-link 600 185 \
  "$DMG_NAME" \
  "$BUILD_DIR/$APP_NAME.app"

echo "Done! DMG saved to $DMG_NAME"
