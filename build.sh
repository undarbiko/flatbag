#!/bin/bash
set -euo pipefail

CREATE_SOURCE=false
CREATE_BINARY=false

# Parse arguments
while [[ "$#" -gt 0 ]]; do
    case $1 in
        -s|--source) CREATE_SOURCE=true ;;
        -b|--binary) CREATE_BINARY=true ;;
        -h|--help)
            echo "Usage: ./build.sh [OPTIONS]"
            echo "Options:"
            echo "  -s, --source    Create a source code archive (.tar.gz)"
            echo "  -b, --binary    Create a binary release archive (.tar.gz)"
            echo "  -h, --help      Show this help message"
            exit 0
            ;;
        *) echo "Unknown parameter passed: $1"; exit 1 ;;
    esac
    shift
done

# Extract version and build numbers from pubspec.yaml
VERSION=$(grep '^version:' pubspec.yaml | awk '{print $2}' | cut -d '+' -f 1)
BUILD=$(grep '^version:' pubspec.yaml | awk '{print $2}' | cut -d '+' -f 2)

echo "==> Building FlatBag ${VERSION}+${BUILD} for Linux (Release)..."
flutter build linux --release --dart-define="APP_VERSION=${VERSION}"

BUNDLE_DIR="build/linux/x64/release/bundle"

# Bundle install and uninstall scripts directly inside the release output
echo "==> Copying install and uninstall scripts into $BUNDLE_DIR..."
cp install.sh uninstall.sh "$BUNDLE_DIR/"
chmod +x "$BUNDLE_DIR/install.sh" "$BUNDLE_DIR/uninstall.sh"

APP_NAME="flatbag"
PKG_NAME="${APP_NAME}-${VERSION}-${BUILD}-linux-x86_64"

if [ "$CREATE_BINARY" = true ]; then
    echo "==> Creating binary release package..."
    mkdir -p release
    rm -rf "release/${PKG_NAME}"
    cp -r "$BUNDLE_DIR" "release/${PKG_NAME}"
    tar -czvf "release/${PKG_NAME}.tar.gz" -C release "${PKG_NAME}"
    rm -rf "release/${PKG_NAME}"
    echo "==> Binary package created at release/${PKG_NAME}.tar.gz"
fi

if [ "$CREATE_SOURCE" = true ]; then
    echo "==> Creating source code package..."
    mkdir -p release
    SRC_PKG_NAME="${APP_NAME}-${VERSION}-${BUILD}-source"
    tar -czvf "release/${SRC_PKG_NAME}.tar.gz" --transform "s,^\.,${SRC_PKG_NAME}," --exclude=.git --exclude=.dart_tool --exclude=build --exclude=release --exclude=linux/flutter/ephemeral .
    echo "==> Source package created at release/${SRC_PKG_NAME}.tar.gz"
fi

echo "==> Build process completed successfully!"