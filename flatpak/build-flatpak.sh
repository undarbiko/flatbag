#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

MODE=""
SKIP_FLUTTER_BUILD=false

usage() {
    echo "Usage: ./flatpak/build-flatpak.sh [OPTION]"
    echo "Options:"
    echo "  --local               Build release bundle and install FlatBag locally into --user Flatpak"
    echo "  --skip-flutter-build  With --local, reuse existing build/linux/<arch>/release/bundle"
    echo "  --generate-sources    Run flatpak-flutter on flatpak/io.github.undarbiko.flatbag.yml to vendor offline sources"
    echo "  --lint                Validate desktop entry, AppStream MetaInfo, and run flatpak-builder-lint (if installed)"
    echo "  -h, --help            Show this help message"
}

if [ "$#" -eq 0 ]; then
    usage
    exit 0
fi

while [[ "$#" -gt 0 ]]; do
    case "$1" in
        --local) MODE="local" ;;
        --skip-flutter-build) SKIP_FLUTTER_BUILD=true ;;
        --generate-sources) MODE="generate-sources" ;;
        --lint) MODE="lint" ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
    shift
done

if [ -z "$MODE" ]; then
    echo "Error: Specify one of --local, --generate-sources, or --lint." >&2
    usage >&2
    exit 1
fi

run_validators() {
    local desktop_file="$REPO_ROOT/linux/runner/resources/io.github.undarbiko.flatbag.desktop"
    local metainfo_file="$REPO_ROOT/linux/runner/resources/io.github.undarbiko.flatbag.metainfo.xml"

    if command -v desktop-file-validate >/dev/null 2>&1; then
        echo "==> Validating desktop entry..."
        desktop-file-validate "$desktop_file"
    else
        echo "Warning: desktop-file-validate not found; skipping desktop validation." >&2
    fi

    if command -v appstreamcli >/dev/null 2>&1; then
        echo "==> Validating AppStream MetaInfo..."
        appstreamcli validate --pedantic --no-net "$metainfo_file"
    else
        echo "Warning: appstreamcli not found; skipping MetaInfo validation." >&2
    fi
}

run_flatpak_builder() {
    if command -v flatpak-builder >/dev/null 2>&1; then
        flatpak-builder "$@"
    elif flatpak info org.flatpak.Builder >/dev/null 2>&1; then
        flatpak run org.flatpak.Builder "$@"
    else
        echo "Error: Neither 'flatpak-builder' nor 'org.flatpak.Builder' is installed." >&2
        echo "Install via: flatpak install flathub org.flatpak.Builder" >&2
        exit 1
    fi
}

case "$MODE" in
    lint)
        run_validators
        if flatpak info org.flatpak.Builder >/dev/null 2>&1; then
            echo "==> Running flatpak-builder-lint on source manifest..."
            flatpak run --command=flatpak-builder-lint org.flatpak.Builder manifest "$SCRIPT_DIR/io.github.undarbiko.flatbag.yml"
        else
            echo "Note: org.flatpak.Builder not installed; skipping flatpak-builder-lint."
        fi
        ;;
    local)
        run_validators
        if [ "$SKIP_FLUTTER_BUILD" = false ]; then
            echo "==> Building Flutter Linux release bundle..."
            (cd "$REPO_ROOT" && ./build.sh)
        fi

        echo "==> Building and installing local Flatpak (--user)..."
        run_flatpak_builder \
            --force-clean \
            --user \
            --install \
            --repo="$SCRIPT_DIR/repo" \
            "$SCRIPT_DIR/build-dir" \
            "$SCRIPT_DIR/io.github.undarbiko.flatbag.local.yml"

        echo "==> Local Flatpak installed! Run with: flatpak run io.github.undarbiko.flatbag"
        ;;
    generate-sources)
        run_validators
        if ! command -v flatpak-flutter >/dev/null 2>&1; then
            echo "Error: 'flatpak-flutter' is not installed in PATH." >&2
            echo "See https://github.com/TheAppgineer/flatpak-flutter to install it." >&2
            exit 1
        fi

        echo "==> Generating vendored offline Flathub sources via flatpak-flutter..."
        (cd "$SCRIPT_DIR" && flatpak-flutter io.github.undarbiko.flatbag.yml)
        echo "==> Offline Flathub manifest and sources generated in $SCRIPT_DIR."
        ;;
esac
