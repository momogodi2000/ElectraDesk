#!/bin/bash

# EasyGestion Desktop - Linux DEB Builder
# Builds the Flutter app and packages it as a .deb file

APP_NAME="electradesk"
APP_DISPLAY_NAME="ElectraDesk"
VERSION="1.0.0"
ARCH="amd64"
BUILD_DIR="build/linux/x64/release/bundle"
DEB_DIR="build/linux/deb"
PACKAGE_NAME="${APP_NAME}_${VERSION}_${ARCH}"

echo "Building Flutter app..."
flutter build linux --release

echo "Creating DEB directory structure..."
mkdir -p "$DEB_DIR/$PACKAGE_NAME/DEBIAN"
mkdir -p "$DEB_DIR/$PACKAGE_NAME/usr/bin"
mkdir -p "$DEB_DIR/$PACKAGE_NAME/usr/lib/$APP_NAME"
mkdir -p "$DEB_DIR/$PACKAGE_NAME/usr/share/applications"
mkdir -p "$DEB_DIR/$PACKAGE_NAME/usr/share/icons/hicolor/512x512/apps"

echo "Copying application files..."
cp -r "$BUILD_DIR/"* "$DEB_DIR/$PACKAGE_NAME/usr/lib/$APP_NAME/"

echo "Creating launcher script..."
cat > "$DEB_DIR/$PACKAGE_NAME/usr/bin/$APP_NAME" << EOF
#!/bin/bash
/usr/lib/$APP_NAME/$APP_NAME "\$@"
EOF
chmod +x "$DEB_DIR/$PACKAGE_NAME/usr/bin/$APP_NAME"

echo "Creating desktop entry..."
cat > "$DEB_DIR/$PACKAGE_NAME/usr/share/applications/$APP_NAME.desktop" << EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=ElectraDesk
Comment=Gestion de boutique électronique
Exec=$APP_NAME
Icon=$APP_NAME
Categories=Office;Finance;
Terminal=false
EOF

echo "Copying icon..."
if [ -f "assets/logo/logo.png" ]; then
    cp "assets/logo/logo.png" "$DEB_DIR/$PACKAGE_NAME/usr/share/icons/hicolor/512x512/apps/$APP_NAME.png"
else
    echo "Warning: Icon not found at assets/logo/logo.png"
fi

echo "Creating control file..."
cat > "$DEB_DIR/$PACKAGE_NAME/DEBIAN/control" << EOF
Package: $APP_NAME
Version: $VERSION
Architecture: $ARCH
Maintainer: MONTHE NETWORK <support@easygestion.com>
Description: ElectraDesk - Gestion de Boutique Électronique
 Logiciel complet de gestion pour boutiques électroniques: POS, stock,
 clients, caisse, rapports.
Homepage: https://monthenetwork.com
EOF

echo "Building DEB package..."
dpkg-deb --build "$DEB_DIR/$PACKAGE_NAME"

echo "Done! Package saved to $DEB_DIR/$PACKAGE_NAME.deb"
