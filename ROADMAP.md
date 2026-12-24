# FlatBag Roadmap

This document outlines the planned features and architectural improvements for FlatBag. It is a living document and subject to change based on community feedback and project needs.

## Release as Flatpak (Flathub)

- [x] **Host Command Execution (`flatpak-spawn --host`):** Detect Flatpak sandbox execution (`/.flatpak-info` / `FLATPAK_ID`) and route `flatpak` and desktop cache refresh commands through `flatpak-spawn --host` via a single centralized command runner (deduplicating `flatpak_utils.dart` and `flatpak_service.dart`), with `--talk-name=org.freedesktop.Flatpak` documented for Flathub review.
- [x] **Sandbox-Safe Host Data Access:** Scope or replace direct host filesystem reads (`/var/lib/flatpak/...`, `~/.local/share/flatpak/...`, `~/.local/share/applications/...`) using minimal read-only manifest grants (`--filesystem=/var/lib/flatpak:ro`, `--filesystem=xdg-data/flatpak:ro`) or `flatpak info` queries so installed app metadata, icons, install dates, and permissions work inside the sandbox without `--filesystem=host`.
- [ ] **Window Icon Path & Wayland Compatibility:** Resolve the window icon path relative to `Platform.resolvedExecutable` instead of a working-directory relative path (`icons/flat_bag_128.png`) *(done)*, and verify `window_manager` (`TitleBarStyle.hidden`, window dragging, minimum size, and size persistence) under both Wayland and X11 inside a Flatpak runtime *(pending Flatpak manifest build)*.
- [x] **AppStream MetaInfo & Desktop Entry Validation:** Add `io.github.undarbiko.flatbag.metainfo.xml` (description, MIT license, HTTPS screenshots, OARS `content_rating`, `<releases>` synced with `CHANGELOG.md`, and `<launchable type="desktop-id">`), remove the leftover `com.example.flatbag.desktop`, and pass `appstreamcli validate` and `desktop-file-validate`.
- [x] **Flathub Offline Source Build Manifest:** Create the Flatpak manifest (`flatpak/io.github.undarbiko.flatbag.yml` for `flatpak-flutter` offline vendoring, `flatpak/io.github.undarbiko.flatbag.local.yml` for local sandbox testing, and `flatpak/build-flatpak.sh`) supporting both `x86_64` and `aarch64`. *(Run `flatpak-flutter` against the release tag and verify via `org.flatpak.Builder` / `flatpak-builder-lint` when cutting the Flathub release.)*
- [x] **Missing Remote & First-Run Resilience:** Handle missing `flathub` remotes in `--user` / `--system` scopes and unreachable Flathub API responses gracefully (paired with Offline Mode) so first-run and Flathub review checks do not fail with raw CLI errors.

### Remaining Flatpak Build, Verification & Flathub Submission Instructions

1. **Install Flatpak build tools (one-time host setup):**
   ```bash
   flatpak install flathub org.gnome.Platform//50 org.gnome.Sdk//50 org.flatpak.Builder
   ```
   Install [`flatpak-flutter`](https://github.com/TheAppgineer/flatpak-flutter) in `PATH` when preparing the offline Flathub source build.

2. **Build and test locally inside the Flatpak sandbox:**
   ```bash
   chmod +x flatpak/build-flatpak.sh
   ./flatpak/build-flatpak.sh --local
   flatpak run io.github.undarbiko.flatbag
   ```
   Verify inside the running Flatpak:
   - Installed apps show real host icons, categories, install dates, and permissions (confirming `--filesystem=/var/lib/flatpak:ro` and `--filesystem=xdg-data/flatpak:ro`).
   - Running, installing, updating, and uninstalling an app works via `flatpak-spawn --host`, and newly installed apps appear in the normal host Start Menu.
   - Window icon, `TitleBarStyle.hidden`, drag-to-move, minimum window size, and window size persistence work under both Wayland and X11:
     ```bash
     # Wayland
     flatpak run --socket=wayland io.github.undarbiko.flatbag

     # X11 fallback
     flatpak run --nosocket=wayland --socket=x11 io.github.undarbiko.flatbag
     ```
   Once verified, check off **Window Icon Path & Wayland Compatibility** above.

3. **Prepare and cut the release tag for Flathub:**
   - Bump `version` in `pubspec.yaml`, move `[Unreleased]` entries to the new release version/date in `CHANGELOG.md`, and add the matching `<release>` entry in `linux/runner/resources/io.github.undarbiko.flatbag.metainfo.xml`.
   - Push the Git release tag (e.g., `v1.2.0`), then pin:
     - `tag` and `commit` for the `flatbag` source in `flatpak/io.github.undarbiko.flatbag.yml`.
     - Screenshot URLs in `linux/runner/resources/io.github.undarbiko.flatbag.metainfo.xml` from `main` to that immutable tag/commit hash.

4. **Generate offline sources and lint for Flathub:**
   ```bash
   ./flatpak/build-flatpak.sh --lint
   ./flatpak/build-flatpak.sh --generate-sources
   flatpak run org.flatpak.Builder --force-clean --repo=flatpak/repo flatpak/build-dir flatpak/io.github.undarbiko.flatbag.yml
   flatpak run --command=flatpak-builder-lint org.flatpak.Builder manifest flatpak/io.github.undarbiko.flatbag.yml
   flatpak run --command=flatpak-builder-lint org.flatpak.Builder repo flatpak/repo
   ```

5. **Submit to Flathub:**
   - Open a PR against `flathub/flathub` (`new-pr` branch) containing the `flatpak-flutter`-generated `io.github.undarbiko.flatbag.yml` and vendored source JSON files (do not submit `io.github.undarbiko.flatbag.local.yml`).
   - Include the permission justification table from `flatpak/README.md` (`--talk-name=org.freedesktop.Flatpak` for `flatpak-spawn --host`, plus minimal read-only `--filesystem=/var/lib/flatpak:ro` and `--filesystem=xdg-data/flatpak:ro`).

## Core Features

- [x] **Multi-Architecture Support:** Implement support for other architectures (e.g., `aarch64`, `ARM`) in addition to the currently supported `x86_64` flavor. This will involve dynamically checking the host architecture and fetching the appropriate AppStream data.
- [x] **Sandbox Permissions Editor:** Build a visual editor (similar to Flatseal) allowing users to easily toggle and manage sandbox permissions (Network, Filesystem, Devices, Sockets, XDG folders, Custom Paths, and Environment Variables) for installed applications directly from the details view.
- [x] **Advanced Theming Engine:** Expand the current theming capabilities to support custom user-defined exact color palettes and customizable interface style themes, plus distinct font family choices and contrast accessibility modes.

## Repository & Data Management

- [x] **Remote Management:** Add a UI to view, add, enable/disable, and remove Flatpak remotes (e.g., adding `flathub-beta` or enterprise-specific repositories).
- [x] **Backup & Restore:** Introduce a tool to export a list of currently installed applications as JSON and restore missing apps via the install queue *(optional `~/.var/app/` user data backup not yet included)*.
- [x] **Offline Mode:** Implement robust fallback mechanisms (manual Offline Mode setting, passive auto-offline detection, cache-only short-circuiting, clickable status bar Offline pill, and offline warnings before install/update actions) so the application gracefully degrades and manages installed apps when offline or when Flathub is unreachable.

## System Integration

- [ ] **System Tray & Notifications:** Create a system tray icon that runs in the background, periodically checks for Flatpak updates, and issues native desktop notifications when updates are available.
- [ ] **Localization (i18n):** Add support for multiple languages by extracting hardcoded English strings into localization bundles, making FlatBag accessible to a global audience.

## Codebase & Architecture

- [ ] **Feature-First Architecture Restructuring:** Migrate the current folder structure (`screens`, `models`, `state`) into a feature-based architecture (e.g., `features/installed_apps`, `features/remote_apps`) to better support horizontal scaling.
- [ ] **Automated Testing:** Increase unit and widget test coverage, specifically targeting the `HomeState` and `FlatpakService` layers using mock data.