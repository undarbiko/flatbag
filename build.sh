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

# Detect host Linux architecture for Flutter bundle path and release naming
HOST_ARCH="$(uname -m)"
case "$HOST_ARCH" in
    x86_64)
        FLUTTER_ARCH="x64"
        PKG_ARCH="x86_64"
        ;;
    aarch64|arm64)
        FLUTTER_ARCH="arm64"
        PKG_ARCH="aarch64"
        ;;
    *)
        echo "Error: Unsupported Linux architecture '$HOST_ARCH'. Supported architectures: x86_64, aarch64." >&2
        exit 1
        ;;
esac

# Extract version from pubspec.yaml and generate UTC timestamp build number (overridable via APP_BUILD)
VERSION=$(grep '^version:' pubspec.yaml | awk '{print $2}' | cut -d '+' -f 1)
BUILD="${APP_BUILD:-$(date -u +%Y%m%d%H%M)}"

echo "==> Building FlatBag ${VERSION} (Build ${BUILD}) for Linux ${PKG_ARCH} (Release)..."
flutter build linux --release \
    --build-number="${BUILD}" \
    --dart-define="APP_VERSION=${VERSION}" \
    --dart-define="APP_BUILD=${BUILD}"

BUNDLE_DIR="build/linux/${FLUTTER_ARCH}/release/bundle"

# Bundle install/uninstall scripts and release docs directly inside the release output
echo "==> Copying scripts, LICENSE, CHANGELOG.md, and README.md into $BUNDLE_DIR..."
cp install.sh uninstall.sh LICENSE CHANGELOG.md README.md "$BUNDLE_DIR/"
chmod +x "$BUNDLE_DIR/install.sh" "$BUNDLE_DIR/uninstall.sh"

APP_NAME="flatbag"
PKG_NAME="${APP_NAME}-${VERSION}-${BUILD}-linux-${PKG_ARCH}"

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
    tar -czvf "release/${SRC_PKG_NAME}.tar.gz" \
        --transform "s,^\.,${SRC_PKG_NAME}," \
        --exclude=.git \
        --exclude=.dart_tool \
        --exclude=.idea \
        --exclude=.metadata \
        --exclude=.flutter-plugins \
        --exclude=.flutter-plugins-dependencies \
        --exclude=build \
        --exclude=release \
        --exclude=.flatpak-builder \
        --exclude=flatpak/build-dir \
        --exclude=flatpak/repo \
        --exclude=pubspec.lock \
        --exclude=analysis_options.yaml \
        --exclude=linux/flutter/ephemeral \
        --exclude=linux/flutter/generated_plugin_registrant.cc \
        --exclude=linux/flutter/generated_plugin_registrant.h \
        --exclude=linux/flutter/generated_plugins.cmake \
        .
    echo "==> Source package created at release/${SRC_PKG_NAME}.tar.gz"
fi

echo "==> Build process completed successfully!"