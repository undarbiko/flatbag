import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../components/app_scrollbar.dart';
import '../models/flatpak_app.dart';
import '../models/flatpak_remote_app.dart';
import '../services/flathub_service.dart';
import '../state/home_state.dart';
import 'installed_actions_panel.dart';
import '../screens/installed_apps_view.dart';
import '../screens/installed_apps_toolbar.dart';
import '../screens/remote_apps_toolbar.dart';
import '../screens/updates_toolbar.dart';
import '../screens/updates_view.dart';
import '../screens/settings_view.dart';
import '../screens/remote_actions_panel.dart';
import '../screens/updates_action_panel.dart';
import '../screens/remote_apps_view.dart';
import '../screens/message_view.dart';
import '../screens/side_navigation.dart';
import '../screens/messages_action_panel.dart';
import '../screens/processes_action_panel.dart';
import '../screens/processes_view.dart';
import '../screens/remote_app_details_dialog.dart';
import '../screens/installed_app_details_dialog.dart';
import '../screens/settings_action_panel.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> with WindowListener {
  final HomeState _state = HomeState();
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _launchSnackBarController;

  @override
  void dispose() {
    windowManager.removeListener(this);
    _launchSnackBarController = null;
    _state.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _state.fetchFlatpakList();
    _state.initSettings().then((_) {
      if (_state.settings.autoCheckUpdates) {
        _state.runBackgroundUpdate();
      }
    });
  }

  @override
  void onWindowBlur() {
    if (!_state.hasLaunchingApps) return;
    _state.clearAllLaunchingApps();
    _dismissLaunchSnackBar();
  }

  void _dismissLaunchSnackBar() {
    final controller = _launchSnackBarController;
    if (controller == null) return;
    _launchSnackBarController = null;
    if (mounted) {
      controller.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, child) {
        final selectedApp = _state.selectedAppId != null
            ? _state.flatpakInstalledApps.firstWhere((a) => a.uniqueId == _state.selectedAppId, orElse: () => _state.flatpakInstalledApps.first)
            : null;
        final selectedRemoteApp = _state.currentView == AppView.remoteApps && _state.selectedAppId != null
            ? _state.remoteApps.where((a) => a.flatpakAppId == _state.selectedAppId).firstOrNull
            : null;

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 40,
            backgroundColor: Theme.of(context).colorScheme.inversePrimary,
            titleSpacing: 0, // Removes default padding so drag area fills the space
            // Static Drag Area for the Title
            title: DragToMoveArea(
              child: Container(
                width: double.infinity,
                height: 40,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 16.0),
                child: Row(
                  children: [
                    const _TitleBarAppIcon(),
                    const SizedBox(width: 10),
                    const Text('FlatBag', style: TextStyle(fontSize: 15)),
                  ],
                ),
              ),
            ),

            // Window Controls
            actions: [
              IconButton(
                icon: const Icon(Icons.minimize, size: 18),
                tooltip: 'Minimize',
                splashRadius: 18,
                padding: EdgeInsets.zero,
                onPressed: () async => await windowManager.minimize(),
              ),
              IconButton(
                icon: const Icon(Icons.crop_square, size: 18),
                tooltip: 'Maximize',
                splashRadius: 18,
                padding: EdgeInsets.zero,
                onPressed: () async {
                  bool isMaximized = await windowManager.isMaximized();
                  if (isMaximized) {
                    await windowManager.unmaximize();
                  } else {
                    await windowManager.maximize();
                  }
                },
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 18),
                tooltip: 'Close',
                splashRadius: 18,
                padding: EdgeInsets.zero,
                hoverColor: Colors.red,
                onPressed: () async {
                  if (_state.settings.persistWindowSize) {
                    final size = await windowManager.getSize();
                    _state.settings.windowWidth = size.width;
                    _state.settings.windowHeight = size.height;
                    await _state.settings.save();
                  }
                  await windowManager.close();
                },
              ),
              const SizedBox(width: 8),
            ],
          ),

          body: Column(
            children: [
              // Actions / Details Panel (Full Width)
              if (_state.currentView == AppView.installedApps)
                ActionsPanel(
                  selectedApp: selectedApp,
                  onAppNameTap: selectedApp != null
                      ? () => _handleScrollToSelected(
                          isVisible: _state.filteredApps.any((a) => a.uniqueId == selectedApp.uniqueId),
                        )
                      : null,
                  onExecute: (selectedApp != null && !_state.isAppLaunching(selectedApp.application))
                      ? () => _executeApp(selectedApp)
                      : null,
                  onDetails: selectedApp != null ? () => _showDetails(selectedApp) : null,
                  onUninstall: selectedApp != null ? () => _uninstallApp(selectedApp) : null,
                ),
              if (_state.currentView == AppView.remoteApps)
                RemoteActionsPanel(
                  selectedApp: selectedRemoteApp,
                  onAppNameTap: selectedRemoteApp != null
                      ? () => _handleScrollToSelected(
                          isVisible: _state.filteredRemoteApps.any((a) => a.flatpakAppId == selectedRemoteApp.flatpakAppId),
                        )
                      : null,
                  onInstall: selectedRemoteApp != null ? () => _installApp(selectedRemoteApp) : null,
                  onExecute: (selectedRemoteApp != null && !_state.isAppLaunching(selectedRemoteApp.flatpakAppId))
                      ? () => _executeRemoteApp(selectedRemoteApp)
                      : null,
                  onDetails: selectedRemoteApp != null ? () => _showRemoteAppDetails(selectedRemoteApp) : null,
                ),
              if (_state.currentView == AppView.updates) UpdatesActionPanel(state: _state),
              if (_state.currentView == AppView.processes) ProcessesActionPanel(state: _state),
              if (_state.currentView == AppView.messages)
                MessagesActionPanel(
                  onCopy: () {
                    Clipboard.setData(ClipboardData(text: _state.appLogger.logs.join('\n')));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Logs copied to clipboard.')));
                  },
                ),
              if (_state.currentView == AppView.settings)
                SettingsActionPanel(
                  state: _state,
                  onCancel: () => _state.cancelSettings(),
                  onApply: () => _state.applySettings(),
                  onRestore: () => _state.restoreDefaultSettings(),
                  onAbout: _showAboutDialog,
                ),

              // Main Content Area (Rail + View)
              Expanded(
                child: _state.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : Row(
                        children: [
                          SideNavigation(state: _state),
                          VerticalDivider(thickness: 1, width: 1, color: Theme.of(context).dividerColor),
                          Expanded(
                            child: Column(
                              children: [
                                _buildToolBar(), // Inject the tool bar
                                Expanded(
                                  child: _state.currentView == AppView.installedApps || _state.currentView == AppView.remoteApps
                                      ? _buildCurrentMainView()
                                      : AppScrollbar(controller: _state.scrollController, child: _buildCurrentMainView()),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
              // --- Status Bar ---
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 2.0),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border(top: BorderSide(color: Theme.of(context).dividerColor, width: 1.0)),
                ),
                child: Text(_getStatusBarText(), style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurface)),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- Helper Methods ---

  void _handleScrollToSelected({required bool isVisible}) {
    if (!isVisible) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Selected app is hidden by the current filter.')));
      return;
    }
    _state.requestScrollToSelected();
  }

  String _getStatusBarText() {
    if (_state.statusTextOverride != null) {
      return _state.statusTextOverride!;
    }
    switch (_state.currentView) {
      case AppView.installedApps:
        return 'Installed Apps - shown ${_state.filteredApps.length} apps from total ${_state.flatpakInstalledApps.length} apps';
      case AppView.remoteApps:
        return 'Remote Apps - shown ${_state.filteredRemoteApps.length} apps from total ${_state.remoteApps.length} apps';
      case AppView.updates:
        return 'Available Updates - shown ${_state.filteredUpdates.length} updates from total ${_state.flatpakUpdates.length} updates';
      case AppView.messages:
        return 'System Logs - ${_state.appLogger.logs.length} messages';
      default:
        return 'Ready';
    }
  }

  Widget _buildCurrentMainView() {
    switch (_state.currentView) {
      case AppView.messages:
        return MessageView(state: _state);
      case AppView.installedApps:
        return InstalledAppsView(state: _state, onAppMainAction: _executeApp);
      case AppView.remoteApps:
        return RemoteAppsView(
          state: _state,
          onAppMainAction: (app) {
            if (app.isInstalled) {
              _executeRemoteApp(app);
            } else {
              _installApp(app, requireConfirmation: true);
            }
          },
        );
      case AppView.updates:
        return UpdatesView(state: _state);
      case AppView.settings:
        return SettingsView(state: _state);
      case AppView.processes:
        return ProcessesView(state: _state);
    }
  }

  Widget _buildToolBar() {
    if (_state.currentView == AppView.installedApps) {
      return InstalledAppsToolbar(state: _state);
    }
    if (_state.currentView == AppView.remoteApps) {
      return RemoteAppsToolbar(state: _state);
    }
    if (_state.currentView == AppView.updates) {
      return UpdatesToolbar(state: _state);
    }
    return const SizedBox();
  }

  Future<void> _executeApp(FlatpakApp app) => _launchFlatpakApp(appId: app.application, appName: app.name);

  Future<void> _executeRemoteApp(FlatpakRemoteApp app) => _launchFlatpakApp(appId: app.flatpakAppId, appName: app.name);

  /// Launches a Flatpak application with visual feedback and duplicate-launch protection.
  /// Flow:
  /// 1. Mark [appId] as launching (ignoring duplicate triggers while already starting).
  /// 2. Show a floating launch SnackBar that auto-dismisses after the fallback timeout or on window blur.
  /// 3. Run `flatpak run` and clear the indicator early if the process exits during startup, showing an error on non-zero failure.
  Future<void> _launchFlatpakApp({required String appId, required String appName}) async {
    if (!_state.markAppLaunching(appId)) return;

    final startedAt = DateTime.now();
    _state.recordAppLaunchStart(appId, startedAt);
    _state.log('Executing $appName...');

    if (mounted) {
      _dismissLaunchSnackBar();
      final colorScheme = Theme.of(context).colorScheme;
      final controller = ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.hourglass_top, size: 18, color: colorScheme.onInverseSurface),
              const SizedBox(width: 10),
              Expanded(child: Text('Launching $appName...', overflow: TextOverflow.ellipsis)),
            ],
          ),
          duration: HomeState.defaultLaunchIndicatorDuration,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _launchSnackBarController = controller;
      controller.closed.then((_) {
        if (_launchSnackBarController == controller) {
          _launchSnackBarController = null;
        }
      });
    }

    final result = await _state.executeAppCommand(appId);
    final endedAt = DateTime.now();
    if (!mounted) {
      if (result == 0) {
        await _state.completeAppLaunchSession(appId, startedAt, endedAt);
      }
      return;
    }

    final wasStillLaunching = _state.isAppLaunching(appId);
    _state.clearAppLaunching(appId);

    if (result == 0) {
      await _state.completeAppLaunchSession(appId, startedAt, endedAt);
      _state.log('$appName was successfully executed.');
      if (wasStillLaunching && !_state.hasLaunchingApps) {
        _dismissLaunchSnackBar();
      }
    } else if (wasStillLaunching) {
      await _state.removeAppLaunchSession(appId, startedAt);
      if (!mounted) return;
      _dismissLaunchSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to launch $appName (exit code $result). Check System Logs for details.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      await _state.completeAppLaunchSession(appId, startedAt, endedAt);
    }
  }

  Future<void> _installApp(FlatpakRemoteApp app, {bool requireConfirmation = false}) async {
    bool? isSystem;

    if (_state.settings.defaultInstallScope == 'system') {
      isSystem = true;
    } else if (_state.settings.defaultInstallScope == 'user') {
      isSystem = false;
    } else {
      isSystem = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Install ${app.name}'),
          content: const Text('Choose installation scope:'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, null), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.pop(context, false), child: const Text('User')),
            ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('System')),
          ],
        ),
      );
    }

    if (isSystem == null) return;

    // Verify the flathub remote exists in the chosen scope before queuing installation.
    final availability = await _state.checkFlathubRemotes();
    if (!availability.hasScope(isSystem: isSystem)) {
      if (!mounted) return;
      final scopeLabel = isSystem ? 'System-wide' : 'Current User';
      final alternateScopeLabel = isSystem ? 'Current User' : 'System-wide';
      final hasAlternate = availability.hasScope(isSystem: !isSystem);

      final action = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          key: const Key('missing_flathub_remote_dialog'),
          title: const Text('Flathub Remote Not Configured'),
          content: Text(
            hasAlternate
                ? 'The "flathub" remote is not configured for $scopeLabel installations, '
                      'but it is available for $alternateScopeLabel installations.'
                : 'The "flathub" remote is not configured for $scopeLabel installations. '
                      'Would you like FlatBag to add the official Flathub repository now?',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, 'cancel'), child: const Text('Cancel')),
            if (hasAlternate)
              OutlinedButton(
                onPressed: () => Navigator.pop(context, 'switch'),
                child: Text('Use $alternateScopeLabel'),
              ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, 'add'),
              child: const Text('Add Flathub & Install'),
            ),
          ],
        ),
      );

      if (action == null || action == 'cancel') return;
      if (action == 'switch') {
        isSystem = !isSystem;
      } else if (action == 'add') {
        final added = await _state.addFlathubRemote(isSystem: isSystem);
        if (!added) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to add the Flathub remote ($scopeLabel). Check System Logs for details.')),
          );
          return;
        }
      }
      requireConfirmation = false;
    }

    // Enforce confirmation when triggered via double-click and a default scope bypassed the scope picker dialog.
    if (requireConfirmation && _state.settings.defaultInstallScope != 'ask') {
      if (!mounted) return;
      final scopeLabel = isSystem ? 'System-wide' : 'Current User';
      final bool? confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Install ${app.name}'),
          content: Text('Are you sure you want to install ${app.name} ($scopeLabel)?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Install')),
          ],
        ),
      );
      if (confirm != true) return;
    }

    _state.installApp(app.name, app.flatpakAppId, isSystem);
  }

  void _showDetails(FlatpakApp app) {
    showDialog(
      context: context,
      builder: (context) => InstalledAppDetailsDialog(
        app: app,
        settings: _state.settings,
        loadPermissions: () => _state.getAppPermissionsState(app.application, installation: app.installation),
        applyPermissionOverrides: (args) => _state.applyPermissionOverrides(app.application, args),
        resetPermissionOverrides: () => _state.resetPermissionOverrides(app.application),
        onPermissionsUpdated: (updated) => _state.updateInstalledAppPermissionsSummary(app.application, updated),
        loadLocalUsage: () => _state.getLocalAppUsage(app.application),
        clearLocalUsage: () => _state.clearLocalAppUsage(app.application),
        scanSystemJournal: ({required int lookbackDays}) =>
            _state.scanSystemJournalUsage(app.application, lookbackDays: lookbackDays),
      ),
    );
  }

  void _showRemoteAppDetails(FlatpakRemoteApp app) {
    showDialog(
      context: context,
      builder: (context) => RemoteAppDetailsDialog(
        app: app,
        onInstall: () => _installApp(app),
        dataFetcher: _state.fetchRawAppDetails(app.flatpakAppId),
        settings: _state.settings,
        loadStatistics: ({bool forceRefresh = false}) =>
            _state.fetchRemoteAppStatistics(app.flatpakAppId, forceRefresh: forceRefresh),
      ),
    );
  }

  /// Initiates the uninstallation process for a specific application.
  /// Flow:
  /// 1. Display a confirmation dialog.
  /// 2. If confirmed, queue the uninstall task.
  /// 3. Display a snackbar notification.
  Future<void> _uninstallApp(FlatpakApp app) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Uninstall Application'),
        content: Text('Are you sure you want to completely remove ${app.name}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Uninstall'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    _state.uninstallApp(app.name, app.application, app.installation);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Uninstalling ${app.name} in the background.')));
  }

  static const String _appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '1.1.1');
  static const String _appBuild = String.fromEnvironment('APP_BUILD', defaultValue: 'dev');

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) {
        final mutedColor = Theme.of(context).colorScheme.onSurfaceVariant;
        final arch = FlathubService.detectFlatpakArch();
        return AlertDialog(
          title: Row(children: [SvgPicture.asset('icons/flat_bag.svg', width: 40, height: 40), const SizedBox(width: 16), const Text('About FlatBag')]),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Version $_appVersion (Build $_appBuild, $arch)', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('A graphical interface for managing Flatpak applications on Linux.'),
                const SizedBox(height: 16),
                Text(
                  'Disclaimer: The author takes no responsibility for any harm, data loss, or failures. Use at your own risk.',
                  style: TextStyle(fontSize: 12, color: mutedColor),
                ),
                const SizedBox(height: 16),
                Text('License: MIT\nCopyright (c) 2026 Alexey Nechay', style: TextStyle(fontSize: 12, color: mutedColor)),
              ],
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
        );
      },
    );
  }
}

/// Renders the title bar app icon with a soft dark silhouette drop shadow for contrast.
class _TitleBarAppIcon extends StatelessWidget {
  const _TitleBarAppIcon();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final shadowColor = Colors.black.withValues(alpha: isDark ? 0.70 : 0.45);

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Transform.translate(
          offset: const Offset(0, 1.0),
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 2.5, sigmaY: 2.5, tileMode: TileMode.decal),
            child: SvgPicture.asset(
              'icons/flat_bag.svg',
              width: 32,
              height: 32,
              colorFilter: ColorFilter.mode(shadowColor, BlendMode.srcIn),
            ),
          ),
        ),
        SvgPicture.asset('icons/flat_bag.svg', width: 32, height: 32),
      ],
    );
  }
}
