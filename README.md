# FlatBag

A fast, elegant graphical interface for managing Flatpak applications on Linux, built with Flutter.

FlatBag supports `x86_64` and `aarch64` Linux systems, automatically detecting the host architecture when fetching Flathub AppStream data.

Flatpak is not part of this project.

FlatBag makes use of the Flathub online API in order to fetch updated data.


## Features

* **Browse, Filter & Sort:** Explore installed applications and the Flathub catalog in **List**, **Grid Cards**, or **Icons** views with search, category filtering, **Sort by Category** section headers, subtle highlights for already-installed remote apps, and clickable selected app names in headers to scroll directly to the selected item (instant or animated).
* **Launch, Install & Uninstall:** Launch apps via double-click or the **Execute** button (with a dimmed hourglass launching indicator, focus-blur auto-dismiss, and duplicate-launch guard), manage user and system-wide installations, and automatically detect or add a missing `flathub` remote before installing.
* **Sandbox Permissions Editor:** Manage per-application user overrides directly inside **Installed App Details** (`Permissions` tab) using checkboxes for Share, Sockets, Devices, System/Home and XDG user folders (`Read/Write`, `Read-Only`, `Create`), Custom Paths, and Environment Variables, with override indicators, batched Apply/Discard, Reset to Defaults, and built-in safeguards when editing FlatBag's own permissions.
* **App Details, Statistics & AI / Web Research:** Inspect technical metadata, release notes, screenshots, and online links; view lazy-loaded **Flathub Download Statistics** (total/30-day/7-day installs and daily trend chart) on remote apps and **Local Usage Statistics** (FlatBag launch history plus an explicit on-demand `journalctl --user` system scan) on installed apps; and use an optional customizable split-button (**Google Search**, **Bing Search**, **Perplexity**, **ChatGPT**, **Claude**, **Custom URL**, or **Copy Prompt**) to research applications in your browser.
* **Updates & Background Tasks:** Check for and apply Flatpak updates (including EOL migration/removal handling) and queue multiple operations in the built-in background process manager.
* **Desktop Customization & Offline Resilience:** Choose built-in **Default**, **Light Mode**, and **Dark Mode** themes (with Accent Color), 4 Light, 4 Dark, and 7 Classic OS/toolkit color presets, or create/copy/edit exact-color custom themes across 43 base color slots plus per-region color overrides (up to 3 surface colors, 4 per-side border colors, auxiliary, text, and sub-text across 22 UI regions, including individual unselected and selected List, Grid, and Icon view items) in **Manage Themes**; customize global effects (shadows, lighting, opacity, dithering, bevels, gloss, spacing), native click-through **BeOS** tab-cutout windows on composited Linux desktops, per-region surface fills (`Solid`, `Gradient`, `Glossy`, `Frosted Glass`, `Patterns`, `Brushed Metal`), 4-side borders, input label placement & size factors, popup tab styles, page selector styles, individual List/Grid/Icon item styles (selected & unselected), and dedicated Ask Web / Logs / Settings page styling in **Manage Styles** (with 11 built-in presets and optional automatic color-theme linking); configure font scaling, customizable dual-axis desktop scrollbars, minimum items-per-row grid layouts with horizontal scrolling, window size persistence, and cached Flathub browsing when offline.

## Screenshots

<img src="screenshots/flatbag_installed_apps_icons_view.png" width="500" alt="Installed Apps Icons">
<img src="screenshots/flatbag_remote_apps_grid_view.png" width="500" alt="Remote Apps Grid">
<img src="screenshots/flatbag_remote_apps_icons_view_dark.png" width="500" alt="Remote Apps Icons Dark">

## Requirements

To build and run FlatBag, you will need:
* [Flutter SDK](https://docs.flutter.dev/get-started/install/linux) (version 3.11.0 or later)
* `flatpak` installed on your Linux system
* A Linux desktop environment (GNOME, KDE, etc.)

## Installing from a Binary Release

If you downloaded a precompiled release archive (`flatbag-<version>-<build>-linux-<arch>.tar.gz`):

```bash
tar -xzf flatbag-*.tar.gz
cd flatbag-*/
sudo ./install.sh
```

The release archive includes both `install.sh` and `uninstall.sh`. Installing copies `uninstall.sh` into `/opt/flatbag/uninstall.sh` for convenient removal later.

## Compilation Instructions

1. Clone the repository and navigate into the project directory:
   ```bash
   git clone <your-repository-url>
   cd flatbag
   ```

2. Fetch the Flutter dependencies:
   ```bash
   flutter pub get
   ```

3. Build the release executable for Linux using the provided script:
   ```bash
       # Make scripts executable
       chmod +x build.sh install.sh uninstall.sh
       
       # Standard build
       ./build.sh
       
       # Build and create binary/source release archives (saved in release/ folder)
       ./build.sh --binary --source
   ```

4. Install the application system-wide:
       ```bash
       sudo ./install.sh
       ```
       *If you prefer to run it without installation, the compiled executable and required bundle files are located at `build/linux/<arch>/release/bundle/` (`x64` or `arm64`).*

## Uninstallation

Running `./uninstall.sh` (or `/opt/flatbag/uninstall.sh` after installation) with no arguments prints usage information. Available modes:

```bash
# Remove only the system-wide application files
sudo ./uninstall.sh --binary-only

# Remove only the current user's configuration and cache (~/.config/flatbag and ~/.cache/flatbag)
./uninstall.sh --data-only

# Remove both system-wide application files and user configuration/cache
sudo ./uninstall.sh --all
```

## Workflow Resources

During execution, FlatBag interacts with the following resources:

**Configuration Files:**
* Linux: `~/.config/flatbag/settings.json` (or `$XDG_CONFIG_HOME/flatbag/settings.json`)
* Linux: `~/.config/flatbag/themes.json` (user-created and copied custom color themes)
* Linux: `~/.config/flatbag/style_themes.json` (user-created and copied custom interface style themes)
* Linux: `~/.config/flatbag/usage_history.json` (FlatBag-initiated launch history)

**Cache Files:**
* Linux: `~/.cache/flatbag/` (or `$XDG_CACHE_HOME/flatbag/`)
  * `flathub_apps_details.json` & `flathub_apps_details.json.meta` (Flathub repository cache)
  * `flathub_eol.json` (End-of-life app registry)
  * `sizes_cache.json` (App download sizes cache)

**External Commands Executed:**
* `flatpak` (for `list`, `run`, `install`, `uninstall`, `update`, `remote-ls`, `info`, `override`, `remotes`, and `remote-add`)
* `journalctl --user` (only when explicitly triggered via **Scan System Journal** in Installed App Details > Statistics)
* Optional desktop cache refresh tools on uninstall (`update-desktop-database`, `kbuildsycoca6`, `kbuildsycoca5`)
* When running inside a Flatpak sandbox (`FLATPAK_ID` / `/.flatpak-info`), host commands are routed automatically via `flatpak-spawn --host` (requiring `--talk-name=org.freedesktop.Flatpak` in the Flatpak manifest). See [flatpak/README.md](flatpak/README.md) for local sandbox testing and Flathub packaging instructions.

## Disclaimer

The author takes no responsibility for any harm, data loss, or failures. Use at your own risk.

## License

This project is licensed under the MIT License - see the LICENSE file for details.
