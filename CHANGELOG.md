# Changelog

All notable changes to FlatBag are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- **Interface Style Theme Engine & Style Manager** (`AppStyleTheme`, `ThemeSurfaceSpec`, `StyleThemeStorageService`, `StyleThemeManagerDialog`, `StyledSurface`, `StyledWindowTitleBar`, `StyledDialogShell`, `WindowShapeService`, covered by `test/style_themes_test.dart`):
  - Added **Interface Style Theme** dropdown, **Manage Styles** popup, and **Apply Linked Color Theme Automatically** checkbox in Settings > Appearance, persisting user-created/copied styles to `~/.config/flatbag/style_themes.json`.
  - Added native Linux GTK3 RGBA transparency, `gdk_window_shape_combine_region` + `gdk_window_input_shape_combine_region` coordinate-translated shaping, and CSD shadow stripping in `linux/runner/my_application.cc` (`WindowShapeService`) for real non-rectangular **BeOS** tab-cutout windows on composited desktops (with automatic fallback on uncomposited X11 and flattening when maximized).
  - Added composable per-region **Surface** (`Solid`, `Linear Gradient`, `Radial Gradient`, `Sweep Gradient`, `Glossy`, `Frosted Glass`, `Striped Pattern`, `Dots Pattern`, `Grid Pattern`, `Brushed Metal` with direction, 3 percentage color stations, optional spare colors, and pattern scale/opacity) and **Per-Side Border** (`Top`/`Right`/`Bottom`/`Left` visibility, 4 independent side colors, `None`/`Solid`/`Dashed`/`Dotted`/`Double Line`/`Bevel Raised`/`Bevel Sunken`/`Etched Groove` types, width, and corner radius) across 22 dedicated regions (`Window Frame`, `Title Bar / Header`, `Actions Bar`, `Controls / Filter Toolbar`, `Sidebar / Page Switcher`, `Page Selector Control`, `Status Bar`, `Popups & Dialogs`, `Popup Header`, `Input Controls`, `Standard Buttons`, `Action Buttons`, `Window Frame Buttons`, `Ask Web Button`, `Logs Page`, `Settings Page`, plus individual unselected and selected **List View Items**, **Grid Card Items**, and **Icon View Items** across Installed, Remote, Updates, and Processes views), with sparse Option A color inheritance in **Manage Themes** and tabbed region editors in **Manage Styles**.
  - Added dedicated controls for Header bottom separator outline (enabled/disabled, type, width, auxiliary color), **Input Controls** label placement (`Above on Outline`, `Above Field`, `Same Line (Inline)`) and size factor (`Very Compact`, `Compact`, `Normal`, `Wide`) via height-matched `AppLabeledFieldFrame` / `AppSearchField`, **Popup Tab** styles (`Underline`, `Boxed`, `Segmented Pill`, `Classic Folder`), and **Page Selector** styles (`Pill`, `Rounded Box`, `Attached Side Tab`, `Classic Beveled Button`, `Accent Bar`).
  - Added 11 read-only built-in styles (**Default** preserving the existing UI, plus refactored **Windows Classic**, **Windows XP**, **Windows 10**, **macOS / iOS**, **BeOS**, **GTK2**, **Qt3**, **Plastic**, **Flat Design**, and **Skeuomorphic Design**), all copyable into user-owned editable styles with a toggleable **Compact Live Preview**.
  - Added optional **Linked Color Theme** assignment per style theme (automatically applied when selecting a style if enabled in Settings, or overridable/unlinkable), 7 read-only classic OS/toolkit color presets (**Windows Classic**, **Windows XP Luna**, **Windows 10 Light**, **macOS Light**, **BeOS Classic**, **GTK2 Clearlooks**, **Qt3 Plastik**), and 12 additional exact-color slots (Title Bar End Background, Bevel Highlight/Shadow, and 9 granular Text & Sub-Text slots verified for WCAG contrast across all 15 presets).
- **Interface Color Theme & Custom Theme Manager** (`AppColorTheme`, `ThemeStorageService`, `ThemeManagerDialog`, `ColorPickerDialog`, covered by `test/custom_themes_test.dart`):
  - Renamed Settings **Theme Mode** to **Interface Color Theme** and added a **Manage Themes** popup to create, copy (from any built-in system mode, preset, or custom theme), modify, and delete user custom themes stored in `~/.config/flatbag/themes.json`.
  - Added 8 read-only built-in presets (4 Light: **Nord Light**, **Solarized Light**, **Paper Mint**, **Rose Quartz**; 4 Dark: **Nord Dark**, **Dracula**, **Gruvbox Dark**, **Midnight Ocean**) that can be selected directly or copied into editable custom themes; built-in system modes (`Default`, `Light Mode`, `Dark Mode`) and presets cannot be edited or deleted.
  - Exposed 31 exact-color slots (Window Title Bar, Action Buttons Bar, 1px Application Window Border, individual Minimize/Maximize/Close Background/Icon/Hover frame button colors, Page/Card/Field/Status Bar backgrounds, Primary/Secondary text, Outline/Divider, Accent, Selected Item background/text, Installed Item highlight, Scrollbar Thumb, Button Normal/Hover/Pressed/Toggled/Text, and Execute/Info/Danger action buttons) applied verbatim without Material 3 tonal shifting or light/dark modification, with a built-in HSV + `#RRGGBB` Hex picker and a toggleable **Compact Live Preview**.
  - Scoped the Settings **Accent Color** picker strictly to `Default`, `Light Mode`, and `Dark Mode` (displayed disabled with an explanatory subtitle when a preset or custom theme is active).
- **Statistics** tab in both **Remote App Details** and **Installed App Details** dialogs (covered by `test/app_statistics_test.dart`):
  - **Remote App Statistics (`RemoteStatisticsTab`):** Lazily fetches Flathub `/api/v2/stats/{app_id}` only when switched to the Statistics tab (cached per session with manual refresh), displaying Total Installs, Last 30 Days, Last 7 Days, and a 30-day daily installs bar chart with per-day tooltips.
  - **Local App Statistics (`LocalStatisticsTab`):** Automatically records FlatBag-initiated launches in `usage_history.json` (Last Launched, 30-day & total launches, tracked time, recent sessions, and Clear History) and provides an explicit on-demand **Scan System Journal** button (`journalctl --user` via `HostCommandRunner`, selectable 7/30/90-day lookback, no extra Flatpak permissions) to inspect system-wide Flatpak scope runs, wall-clock duration, and peak memory.
- Per-application **Sandbox Permissions Editor** tab (`PermissionsEditorTab`) inside `InstalledAppDetailsDialog` (upgraded to a 2-tab **Details** / **Permissions** dialog) using Settings-style right-aligned checkboxes for Share, Sockets, Devices, System & Home Filesystem presets, dedicated XDG user folder checkboxes (`xdg-desktop`, `xdg-documents`, `xdg-download`, `xdg-music`, `xdg-pictures`, `xdg-videos`) with `Read/Write`, `Read-Only`, and `Create` access modes, Custom Paths, Environment Variables, override badges, batched **Apply** / **Discard**, **Reset to Defaults**, and self-edit safeguards (inline warning banner, Apply confirmation dialog, and terminal recovery command) when editing FlatBag's own Flatpak permissions via `flatpak info --show-metadata` and incremental `flatpak override --user` commands through `HostCommandRunner` with no extra Flatpak manifest permissions (covered by `test/permissions_editor_test.dart`).
- **AI / Web Research** split button (`ResearchAppButton`) in both Remote App Details and Installed App Details dialogs to open pre-filled app research queries in the user's browser (Google Search default, Bing Search, Perplexity, ChatGPT, Claude, Custom URL, or Copy Prompt), with Settings controls to show/hide the button (**Show Web Search Button**, enabled by default), pick the default provider, set a validated custom URL template (`{prompt}`), and customize the prompt template (`{name}`, `{appId}`, `{summary}`, `{categories}`) with one-click reset (covered by `test/app_research_test.dart`).
- Visual launching indicator when starting an installed app (via double-click or the **Execute** button in Installed Apps or Remote Apps): dims the app item with a centered hourglass badge (`LaunchingItemOverlay`), shows a floating `"Launching <App Name>..."` SnackBar, guards against duplicate launches while starting, clears automatically when the FlatBag window loses focus (`WindowListener.onWindowBlur`) or after a 3-second fallback timeout, and reports immediate launch failures via an error SnackBar (covered by `test/launching_indicator_test.dart`).
- Clickable selected application name in the Installed Apps, Remote Apps, and Updates headers (with hover underline and tooltip) that scrolls the active List, Grid Cards, Icons, or Sort by Category view—including horizontal scroll when active—directly to the selected item, with an optional **Animate Scroll to Selected App** setting (default instant jump) and a SnackBar notice when the selected app is hidden by the current filter (covered by `test/scroll_to_selected_test.dart`).
- Flatpak packaging manifests and tooling under `flatpak/`: Flathub `flatpak-flutter` offline source-build manifest (`flatpak/io.github.undarbiko.flatbag.yml`), local sandbox testing manifest (`flatpak/io.github.undarbiko.flatbag.local.yml`), `flatpak/build-flatpak.sh` helper script, `flatpak/README.md` submission/review guide, and manifest consistency tests (`test/flatpak_manifest_test.dart`), targeting `org.gnome.Platform`/`org.gnome.Sdk` `50` on `x86_64` and `aarch64`.
- Missing-remote detection (`FlatpakService.getFlathubRemoteAvailability`) and one-click setup (`FlatpakService.addFlathubRemote`) before installation, prompting to add Flathub or switch to an already-configured scope instead of failing with raw CLI errors (covered by `test/first_run_resilience_test.dart`).
- AppStream MetaInfo file (`linux/runner/resources/io.github.undarbiko.flatbag.metainfo.xml`) with description, `MIT`/`CC0-1.0` licenses, branding colors, HTTPS screenshots, OARS `content_rating`, `<launchable type="desktop-id">`, and `<releases>` synced with `CHANGELOG.md`, installed via `linux/CMakeLists.txt` and cleaned up by `uninstall.sh`.
- Centralized `HostCommandRunner` (`lib/services/host_command_runner.dart`) that detects Flatpak sandbox execution (`FLATPAK_ID` or `/.flatpak-info`) and routes all `flatpak` and desktop cache refresh commands through `flatpak-spawn --host` (covered by `test/host_command_runner_test.dart`).
- **Minimum Items per Row** settings for Icon View (`1–20`, default `6`) and Grid View (`1–12`, default `3`), keeping at least the configured number of items per full row on narrow windows while still adding extra columns automatically on wider windows, and showing a custom horizontal scrollbar when the row exceeds the viewport width.
- Dual-axis `AppScrollbar` (`Axis.vertical` / `Axis.horizontal`), `AppScrollbarGutter`, and `AppDualScrollbar` (with bottom-right corner junction) ported from Antexter, plus `DualScrollGridViewport` and disabled state support on `AppDropdown`.
- Automatic multi-architecture support (`x86_64` and `aarch64`) in `FlathubService`, fetching Flathub AppStream XML and icons for the detected host architecture and recording `'arch'` in `flathub_apps_details.json.meta` for cross-architecture cache invalidation.
- Detected host architecture displayed read-only in the About dialog (`Version <version> (Build <build>, <arch>)`).
- Unit tests (`test/flathub_arch_test.dart`) covering ABI-to-Flatpak architecture mapping, Flathub URL generation, and `.meta` architecture cache freshness.

### Changed
- Hardened first-run and offline resilience across `FlathubService`, `HomeState`, `InstalledAppsView`, `RemoteAppsView`, and `UpdatesView`: added HTTP timeouts, prevented failed background syncs from wiping cached Flathub apps, added a dismissible offline banner when displaying cached apps, and replaced misleading empty/success states with clear error/retry screens.
- Polished `linux/runner/resources/io.github.undarbiko.flatbag.desktop` (`Keywords`, `StartupWMClass`, `Terminal=false`, `Categories=System;PackageManager;`) and removed the leftover `linux/runner/resources/com.example.flatbag.desktop`; validated both files with `desktop-file-validate` and `appstreamcli validate --pedantic --no-net`.
- Made host Flatpak metadata, icon, install-date, and permission lookups in `FlatpakService` scope-aware (`user` vs. `system`) and sandbox-safe for minimal read-only mounts (`--filesystem=/var/lib/flatpak:ro`, `--filesystem=xdg-data/flatpak:ro`), respecting `FLATPAK_USER_DIR`/`FLATPAK_SYSTEM_DIR` and falling back to `flatpak info --show-permissions` via `HostCommandRunner` when metadata files are not directly readable (covered by `test/sandbox_readiness_test.dart`).
- Resolved the window icon path in `lib/main.dart` relative to `Platform.resolvedExecutable` (with hicolor and dev fallbacks and guarded `windowManager.setIcon`) instead of relying on the current working directory.
- Routed `HomeState.fetchRemoteSizes` through `FlatpakService.getRemoteDownloadSizes()`, awaited best-effort desktop cache refreshes on uninstall (`update-desktop-database`, `kbuildsycoca6`, `kbuildsycoca5`) to prevent unhandled async exceptions, and removed the unused duplicate `lib/utils/flatpak_utils.dart`.
- Replaced native `DropdownButton` and `DropdownButtonFormField` controls across Settings and the Installed Apps, Remote Apps, and Updates toolbars with a custom desktop `AppDropdown` overlay featuring built-in `AppScrollbar` support for overflowing lists, keyboard navigation, and floating-label toolbar triggers (covered by `test/app_dropdown_test.dart`).
- Updated `build.sh` and `install.sh` to detect the host architecture via `uname -m` (`x86_64` / `aarch64`) for Flutter release bundle paths and binary release archive filenames.
- Updated `README.md` for `x86_64` and `aarch64` support and added a `Release as Flatpak (Flathub)` prerequisite section to `ROADMAP.md`.

## [1.1.1] - 2026-12-14

### Added
- Customizable desktop vertical scrollbar (`AppScrollbar`) across scrollable views and dialogs, with Settings controls for arrow buttons, adjustable width (`8-24 px`), five drag handle styles, and configurable track click behavior (#11).
- Zero-delay double-click main action setting to launch installed apps or install remote apps (#9).
- **Sort by Category** option with category section headers for Installed Apps and Remote Apps views (#7).
- Subtle theme-aware highlight for already-installed applications in the Remote Apps view (#6).
- `uninstall.sh` script supporting `--binary-only`, `--data-only`, and `--all` cleanup modes (#4).
- Build-time `APP_VERSION` injection (#10) and automatic UTC timestamp build number (`APP_BUILD`) in `build.sh`, displayed in the About dialog as `Version <version> (Build <timestamp>)` and used in release archive filenames.
- Liability disclaimer in the About dialog and `README.md`.
- Self-detecting `install.sh` and bundled `install.sh`, `uninstall.sh`, `LICENSE`, `CHANGELOG.md`, and `README.md` inside compiled release bundles and binary release archives (installing `uninstall.sh`, `LICENSE`, `CHANGELOG.md`, and `README.md` to `/opt/flatbag/`), with updated binary release installation docs in `README.md`.
- `CHANGELOG.md` documenting project release history.

### Changed
- Added a soft dark silhouette drop shadow behind the title bar application icon for improved contrast (#13).
- Added a 1px bottom border to the Installed Apps, Remote Apps, and Updates search/sort toolbars (#11).
- Polished Settings view layout with right-aligned checkboxes, zebra-striped section rows, hairline dividers, and slim dropdown outlines (#8).
- Bumped application version to `1.1.1+1` (superseding `1.1.0+2` from #10).
- Expanded source archive exclusions in `build.sh` to omit local IDE/metadata/lock files (`.idea`, `.metadata`, `.flutter-plugins*`, `pubspec.lock`, `analysis_options.yaml`, and generated Linux plugin files).
- Clarified the `--binary-only` follow-up message in `uninstall.sh` so user data paths remain accurate when invoked from `/opt/flatbag/uninstall.sh`.

### Fixed
- Fixed unreadable dark dropdown text and low-contrast vertical dividers in Dark mode across the Installed Apps, Remote Apps, and Updates toolbars (#12).
- Aligned the side navigation vertical divider and app-wide `DividerThemeData` color with `Theme.of(context).dividerColor` so vertical and horizontal dividers match consistently across Light, Dark, and System themes.
- Fixed Remote Apps sorting by Date and reading release date fields directly from the model (#5).
- Removed duplicate nested scrollbars in Settings and Messages views, attached `ScrollController` to the Processes view, and fixed `ScrollController` disposal in the background task log dialog (#11).

### Removed
- Removed unused Flutter template `test/widget_test.dart`.

## [1.0.0] - 2026-03-28

### Added
- Initial Linux Flutter GUI for managing `x86_64` Flatpak applications (#1).
- Views for Installed Apps, Remote Apps (Flathub API integration), Available Updates, Background Processes queue, System Logs, and Application Settings (#1).
- List, Grid Cards, and Icons display modes with search, category filtering, sorting, and theme/accent/font-scale customization (#1).
- Application details dialogs displaying metadata, permissions, release information, and a screenshot viewer (#1).
- Application icons, Linux `.desktop` launcher entry, and `build.sh` / `install.sh` scripts (#2).
- Documentation (`README.md`, `ROADMAP.md`, `CODE_STYLEGUIDE.md`, `COMMENTS_STYLEGUIDE.md`) and README screenshots (#1).

### Fixed
- Fixed installation script path and packaging issues in `install.sh` (#3).
