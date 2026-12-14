#!/bin/bash
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
    echo "Please run this script as root (e.g., sudo ./install.sh)" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="/opt/flatbag"
BIN_DIR="/usr/local/bin"

# Auto-detect whether this script is running inside a compiled/extracted bundle or from the repo root.
if [ -f "$SCRIPT_DIR/flatbag" ] && [ -d "$SCRIPT_DIR/data" ] && [ -d "$SCRIPT_DIR/lib" ]; then
    BUNDLE_DIR="$SCRIPT_DIR"
else
    HOST_ARCH="$(uname -m)"
    case "$HOST_ARCH" in
        x86_64) FLUTTER_ARCH="x64" ;;
        aarch64|arm64) FLUTTER_ARCH="arm64" ;;
        *)
            echo "Error: Unsupported Linux architecture '$HOST_ARCH'. Supported architectures: x86_64, aarch64." >&2
            exit 1
            ;;
    esac

    REPO_BUNDLE="$SCRIPT_DIR/build/linux/${FLUTTER_ARCH}/release/bundle"
    if [ -f "$REPO_BUNDLE/flatbag" ] && [ -d "$REPO_BUNDLE/data" ] && [ -d "$REPO_BUNDLE/lib" ]; then
        BUNDLE_DIR="$REPO_BUNDLE"
    else
        echo "Error: Compiled FlatBag bundle not found next to install.sh or at $REPO_BUNDLE." >&2
        echo "If installing from source, please run './build.sh' first." >&2
        exit 1
    fi
fi

# Prevent wiping the source bundle if someone runs install.sh from inside /opt/flatbag.
RESOLVED_BUNDLE="$(cd "$BUNDLE_DIR" && pwd -P)"
if [ -d "$INSTALL_DIR" ]; then
    RESOLVED_INSTALL="$(cd "$INSTALL_DIR" && pwd -P)"
    if [ "$RESOLVED_BUNDLE" = "$RESOLVED_INSTALL" ]; then
        echo "Error: Cannot install from $INSTALL_DIR onto itself." >&2
        exit 1
    fi
fi

echo "==> Installing FlatBag from $BUNDLE_DIR to $INSTALL_DIR..."

# Remove previous installation to avoid stale files
rm -rf "$INSTALL_DIR"

# Create installation directory and copy core app files
mkdir -p "$INSTALL_DIR"
cp -a "$BUNDLE_DIR/flatbag" "$INSTALL_DIR/"
cp -a "$BUNDLE_DIR/data" "$INSTALL_DIR/"
cp -a "$BUNDLE_DIR/lib" "$INSTALL_DIR/"

# Copy uninstall.sh alongside the installed app for convenient future removal
if [ -f "$BUNDLE_DIR/uninstall.sh" ]; then
    cp -a "$BUNDLE_DIR/uninstall.sh" "$INSTALL_DIR/uninstall.sh"
    chmod +x "$INSTALL_DIR/uninstall.sh"
elif [ -f "$SCRIPT_DIR/uninstall.sh" ]; then
    cp -a "$SCRIPT_DIR/uninstall.sh" "$INSTALL_DIR/uninstall.sh"
    chmod +x "$INSTALL_DIR/uninstall.sh"
fi

# Copy license, changelog, and readme alongside the installed app if present
for doc_file in LICENSE CHANGELOG.md README.md; do
    if [ -f "$BUNDLE_DIR/$doc_file" ]; then
        cp -a "$BUNDLE_DIR/$doc_file" "$INSTALL_DIR/$doc_file"
    elif [ -f "$SCRIPT_DIR/$doc_file" ]; then
        cp -a "$SCRIPT_DIR/$doc_file" "$INSTALL_DIR/$doc_file"
    fi
done

# Symlink executable so it's globally available in the system PATH
echo "==> Creating symlink in $BIN_DIR..."
mkdir -p "$BIN_DIR"
ln -sf "$INSTALL_DIR/flatbag" "$BIN_DIR/flatbag"

# Install desktop entries and icons to the system share directory
if [ -d "$BUNDLE_DIR/share" ]; then
    echo "==> Installing desktop file and icons..."
    cp -r "$BUNDLE_DIR/share/"* /usr/share/
fi

if command -v gtk-update-icon-cache >/dev/null 2>&1 && [ -d /usr/share/icons/hicolor ]; then
    echo "==> Updating icon cache..."
    gtk-update-icon-cache -f -t /usr/share/icons/hicolor || true
fi

if command -v update-desktop-database >/dev/null 2>&1 && [ -d /usr/share/applications ]; then
    echo "==> Updating desktop database..."
    update-desktop-database /usr/share/applications || true
fi

echo "==> FlatBag installed successfully!"
if [ -x "$INSTALL_DIR/uninstall.sh" ]; then
    echo "    To uninstall later, run: sudo $INSTALL_DIR/uninstall.sh --binary-only (or --all)"
fi