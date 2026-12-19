# FlatBag

A fast, elegant graphical interface for managing Flatpak applications on Linux, built with Flutter.

FlatBag supports `x86_64` and `aarch64` Linux systems, automatically detecting the host architecture when fetching Flathub AppStream data.

Flatpak is not part of this project.

FlatBag makes use of the Flathub online API in order to fetch updated data.


## Features

* **Browse & Search:** Easily find installed applications and search for new ones from Flathub.
* **Install & Uninstall:** Manage your Flatpak applications (both user and system-wide) with a simple click.
* **Updates:** Check for and apply Flatpak updates.
* **App Details:** View rich information, screenshots, and release notes powered by Flathub data.
* **Background Tasks:** Queue multiple operations (installations, updates, uninstalls) and track their progress via the built-in process manager.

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

**Cache Files:**
* Linux: `~/.cache/flatbag/` (or `$XDG_CACHE_HOME/flatbag/`)
  * `flathub_apps_details.json` & `flathub_apps_details.json.meta` (Flathub repository cache)
  * `flathub_eol.json` (End-of-life app registry)
  * `sizes_cache.json` (App download sizes cache)

**External Commands Executed:**
* `flatpak` (for `list`, `run`, `install`, `uninstall`, `update`, and `remote-ls`)
* Optional desktop cache refresh tools on uninstall (`update-desktop-database`, `kbuildsycoca6`, `kbuildsycoca5`)
* When running inside a Flatpak sandbox (`FLATPAK_ID` / `/.flatpak-info`), host commands are routed automatically via `flatpak-spawn --host` (requiring `--talk-name=org.freedesktop.Flatpak` in the Flatpak manifest).

## Disclaimer

The author takes no responsibility for any harm, data loss, or failures. Use at your own risk.

## License

This project is licensed under the MIT License - see the LICENSE file for details.
