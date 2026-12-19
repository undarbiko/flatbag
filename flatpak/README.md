# FlatBag Flatpak Packaging

This directory contains the Flatpak manifests and build helper for local sandbox testing and Flathub offline source builds (`x86_64` and `aarch64`).

## Files

- `io.github.undarbiko.flatbag.yml` — Input manifest for [`flatpak-flutter`](https://github.com/TheAppgineer/flatpak-flutter) used to generate the vendored offline source-build manifest for Flathub (`org.gnome.Platform` / `org.gnome.Sdk` `50`, Flutter `3.50.3`).
- `io.github.undarbiko.flatbag.local.yml` — Local testing manifest that packages the precompiled `build/linux/<arch>/release/bundle` with the exact same `finish-args` as Flathub. Do not submit this file to Flathub.
- `build-flatpak.sh` — Helper script for local sandbox builds, metadata validation, and `flatpak-flutter` source generation.

## Prerequisites

Install the GNOME runtime/SDK and Flatpak builder:

```bash
flatpak install flathub org.gnome.Platform//50 org.gnome.Sdk//50 org.flatpak.Builder
```

## Local Sandbox Testing

Build the Linux release bundle, package it into a `--user` Flatpak, and run it inside the sandbox:

```bash
chmod +x flatpak/build-flatpak.sh
./flatpak/build-flatpak.sh --local
flatpak run io.github.undarbiko.flatbag
```

To verify both Wayland and X11 window behavior (`window_manager`, title bar dragging, minimum size, and window icon):

```bash
# Wayland (when running a Wayland session)
flatpak run --socket=wayland io.github.undarbiko.flatbag

# X11 fallback
flatpak run --nosocket=wayland --socket=x11 io.github.undarbiko.flatbag
```

## Generating Offline Sources for Flathub

Flathub builds run without network access, so Flutter SDK and pub dependencies must be vendored via `flatpak-flutter`:

1. Cut and push a Git release tag (e.g., `v1.2.0`), update `tag` (and pin `commit`) in `flatpak/io.github.undarbiko.flatbag.yml`, and pin screenshot URLs in `linux/runner/resources/io.github.undarbiko.flatbag.metainfo.xml` to that tag.
2. Generate offline sources:
   ```bash
   ./flatpak/build-flatpak.sh --generate-sources
   ```
3. Build from the generated offline manifest and validate with `flatpak-builder-lint`:
   ```bash
   flatpak run org.flatpak.Builder --force-clean --repo=flatpak/repo flatpak/build-dir flatpak/io.github.undarbiko.flatbag.yml
   flatpak run --command=flatpak-builder-lint org.flatpak.Builder repo flatpak/repo
   ```

## Sandbox Permissions Justification (Flathub Review)

| Permission | Reason |
| --- | --- |
| `--talk-name=org.freedesktop.Flatpak` | Required for `flatpak-spawn --host` so FlatBag can list, launch, install, update, and uninstall host Flatpak applications, manage per-app permission overrides, add the Flathub remote when missing, and run optional on-demand `journalctl --user` usage scans. |
| `--filesystem=/var/lib/flatpak:ro` | Read-only access to system Flatpak exports and metadata for app icons, `.desktop` categories/keywords, install dates, and sandbox permissions (without requesting `--filesystem=host`). |
| `--filesystem=xdg-data/flatpak:ro` | Read-only access to user Flatpak exports and metadata (`~/.local/share/flatpak`). |
| `--share=network` | Fetches Flathub AppStream catalog metadata, download statistics, EOL/rebase info, app details, and screenshots. |
| `--socket=wayland`, `--socket=fallback-x11`, `--share=ipc`, `--device=dri` | Standard GPU-accelerated Flutter GTK3 desktop rendering on Wayland and X11. |
