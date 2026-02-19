#!/bin/bash

set -e

# Configuration
APP_NAME="ant"
VERSION="0.6.4"
INSTALL_PATH="/usr/local/lib/backant"
BIN_PATH="/usr/local/bin"
WRAPPER_NAME="$APP_NAME"
OUTPUT_DIR="deb-pkg"
BUILD_DIR="$OUTPUT_DIR/$APP_NAME-$VERSION"
PYZ_FILE="$APP_NAME.pyz"

echo "🛠  Building .pyz using shiv..."
shiv . \
  --output-file "$PYZ_FILE" \
  --entry-point ant.cli:main

echo "📁 Setting up .deb folder structure..."
mkdir -p "$BUILD_DIR/DEBIAN"
mkdir -p "$BUILD_DIR$BIN_PATH"
mkdir -p "$BUILD_DIR$INSTALL_PATH"

echo "🚚 Copying files..."
cp "$PYZ_FILE" "$BUILD_DIR$INSTALL_PATH/"

# Create wrapper script
cat <<EOF > "$BUILD_DIR$BIN_PATH/$WRAPPER_NAME"
#!/bin/bash
exec python3 $INSTALL_PATH/$PYZ_FILE "\$@"
EOF

chmod +x "$BUILD_DIR$BIN_PATH/$WRAPPER_NAME"

echo "📝 Creating control file..."
cat <<EOF > "$BUILD_DIR/DEBIAN/control"
Package: $APP_NAME
Version: $VERSION
Section: utils
Priority: optional
Architecture: all
Depends: python3
Maintainer: Your Name <you@example.com>
Description: A CLI tool for backend generation using Shiv
EOF

echo "🔐 Setting permissions..."
chmod 755 "$BUILD_DIR$BIN_PATH/$WRAPPER_NAME"
chmod 644 "$BUILD_DIR$INSTALL_PATH/$PYZ_FILE"

echo "📦 Building .deb..."
dpkg-deb --build "$BUILD_DIR"

echo "✅ Done! Find your .deb here:"
echo "$BUILD_DIR.deb"
