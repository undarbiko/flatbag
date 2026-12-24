import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../components/app_scrollbar.dart';
import '../components/styled_surface.dart';
import '../components/styled_window_title_bar.dart';
import '../l10n/l10n_helper.dart';
import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/flatpak_app.dart';
import '../models/flatpak_remote_app.dart';
import '../models/theme_surface_spec.dart';
import '../services/flathub_service.dart';
import '../services/window_shape_service.dart';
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
  bool _isComposited = false;
  bool _isWindowMaximized = false;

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
    WindowShapeService.isComposited().then((composited) {
      if (mounted && composited != _isComposited) {
        setState(() => _isComposited = composited);
      }
    });
    windowManager.isMaximized().then((maximized) {
      if (mounted && maximized != _isWindowMaximized) {
        setState(() => _isWindowMaximized = maximized);
      }
    }).catchError((_) {});
    _state.fetchFlatpakList();
    _state.initSettings().then((_) {
      if (_state.settings.autoCheckUpdates && !_state.settings.offlineMode) {
        _state.runBackgroundUpdate();
      }
    });
  }

  @override
  void onWindowMaximize() {
    if (mounted && !_isWindowMaximized) {
      setState(() => _isWindowMaximized = true);
    }
  }

  @override
  void onWindowUnmaximize() {
    if (mounted && _isWindowMaximized) {
      setState(() => _isWindowMaximized = false);
    }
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

  void _refreshCurrentView() {
    switch (_state.currentView) {
      case AppView.installedApps:
        _state.fetchFlatpakList();
        break;
      case AppView.remoteApps:
        _state.runBackgroundUpdate(force: true);
        break;
      case AppView.updates:
        _state.fetchUpdates();
        break;
      case AppView.messages:
      case AppView.settings:
      case AppView.processes:
        break;
    }
  }

  KeyEventResult _handleNavigationKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final isEditingText = FocusManager.instance.primaryFocus?.context?.widget is EditableText;
    if (isEditingText) return KeyEventResult.ignored;
    if (_state.currentView != AppView.installedApps &&
        _state.currentView != AppView.remoteApps &&
        _state.currentView != AppView.updates) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.arrowRight) {
      _state.moveSelectionBy(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.arrowLeft) {
      _state.moveSelectionBy(-1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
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

        final customColors = Theme.of(context).extension<AppCustomThemeColors>();
        final styleTheme = AppStyleThemeData.of(context);
        final bool beosCutoutActive = styleTheme.titleBarStyle == StyleTitleBarMode.beosTab &&
            styleTheme.enableBeosCutout &&
            _isComposited &&
            !_isWindowMaximized;
        final windowFrameSpec = styleTheme.resolveRegion(ThemeRegionId.windowFrame);
        final windowFrameColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.windowFrame);
        final statusBarColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.statusBar);
        final pageBg = customColors?.pageBackground ?? Theme.of(context).scaffoldBackgroundColor;

        final bool drawWindowFrame = customColors != null || !styleTheme.isDefault;
        final BorderStyleSpec normalFrameBorder = styleTheme.isDefault
            ? const BorderStyleSpec(
                showTop: true,
                showRight: true,
                showBottom: true,
                showLeft: true,
                type: RegionBorderType.solid,
                width: 1.0,
                cornerRadius: 0.0,
              )
            : windowFrameSpec.border;
        final double effectiveOuterCornerRadius = (!beosCutoutActive && drawWindowFrame && !_isWindowMaximized)
            ? styleTheme.resolveCornerRadius(normalFrameBorder.cornerRadius)
            : 0.0;
        final BorderStyleSpec bodyFrameBorder = windowFrameSpec.border.copyWith(
          showTop: false,
          cornerRadius: 0.0,
        );

        Widget mainBody = Container(
          color: pageBg,
          child: Column(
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
                          _SidebarResizeDivider(state: _state),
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
              StyledRegionBox(
                region: ThemeRegionId.statusBar,
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: styleTheme.isDefault ? 2.0 : (styleTheme.internalPadding * 0.35).clamp(2.0, 8.0),
                ),
                showShadow: false,
                showGloss: false,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _getStatusBarText(),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: statusBarColors.text),
                      ),
                    ),
                    if (_state.isEffectivelyOffline) ...[
                      const SizedBox(width: 8),
                      Tooltip(
                        message: _state.settings.offlineMode
                            ? 'Offline Mode is enabled. Click to go online and retry.'
                            : (_state.offlineReason ?? 'Offline. Click to retry connection.'),
                        child: InkWell(
                          key: const Key('status_bar_offline_badge'),
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _state.retryConnection(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                            decoration: BoxDecoration(
                              color: Colors.orange.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.orange.withValues(alpha: 0.6), width: 0.8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.cloud_off, size: 11, color: Colors.orange.shade800),
                                const SizedBox(width: 4),
                                Text(
                                  _state.settings.offlineMode
                                      ? l10nOf(context).statusOfflineMode
                                      : l10nOf(context).statusOfflineRetry,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: statusBarColors.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ],
            ),
          );

        if (beosCutoutActive && drawWindowFrame && !_isWindowMaximized && (bodyFrameBorder.hasVisibleBorder || windowFrameSpec.border.showTop)) {
          final double shelfWidth = windowFrameSpec.border.showTop && windowFrameSpec.border.type != RegionBorderType.none
              ? windowFrameSpec.border.width.clamp(0.5, 6.0)
              : 0.0;
          final double tabWidth = StyledWindowTitleBar.beosTabWidthFor(styleTheme);
          final EdgeInsets bodyFramePadding = _computeFrameBorderPadding(bodyFrameBorder, styleTheme);
          final Widget bodyWithShelf = shelfWidth > 0.01
              ? Stack(
                  children: [
                    mainBody,
                    Positioned(
                      top: 0,
                      left: math.max(0.0, tabWidth - bodyFramePadding.left),
                      right: 0,
                      height: shelfWidth,
                      child: IgnorePointer(
                        child: ColoredBox(color: windowFrameColors.borderTop),
                      ),
                    ),
                  ],
                )
              : mainBody;
          mainBody = bodyFrameBorder.hasVisibleBorder
              ? StyledSurface(
                  styleOverride: styleTheme,
                  customColorsOverride: customColors,
                  regionStyle: RegionStyleSpec(
                    surface: const SurfaceStyleSpec(type: SurfaceFillType.solid),
                    border: bodyFrameBorder,
                  ),
                  regionColors: windowFrameColors.copyWith(
                    surface1: pageBg,
                    surface2: pageBg,
                    surface3: pageBg,
                  ),
                  color: pageBg,
                  padding: bodyFramePadding,
                  radius: 0.0,
                  bevelOverride: bodyFrameBorder.type == RegionBorderType.bevelRaised
                      ? StyleBevelType.raised
                      : bodyFrameBorder.type == RegionBorderType.bevelSunken
                      ? StyleBevelType.sunken
                      : bodyFrameBorder.type == RegionBorderType.etched
                      ? StyleBevelType.etched
                      : StyleBevelType.none,
                  applyOpacity: false,
                  showShadow: false,
                  showGloss: false,
                  showDithering: false,
                  child: bodyWithShelf,
                )
              : bodyWithShelf;
        }

        final scaffold = Scaffold(
          backgroundColor: (beosCutoutActive || effectiveOuterCornerRadius > 0.01) ? Colors.transparent : pageBg,
          appBar: StyledWindowTitleBar(
            title: 'FlatBag',
            leadingIcon: const _TitleBarAppIcon(),
            styleOverride: styleTheme,
            customColorsOverride: customColors,
            isBeosCutoutActive: beosCutoutActive,
            onMinimize: () async => await windowManager.minimize(),
            onMaximize: () async {
              bool isMaximized = await windowManager.isMaximized();
              if (isMaximized) {
                await windowManager.unmaximize();
              } else {
                await windowManager.maximize();
              }
            },
            onClose: () async {
              if (_state.settings.persistWindowSize) {
                final size = await windowManager.getSize();
                _state.settings.windowWidth = size.width;
                _state.settings.windowHeight = size.height;
                await _state.settings.save();
              }
              await windowManager.close();
            },
          ),
          body: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.keyF, control: true): _state.focusSearch,
              const SingleActivator(LogicalKeyboardKey.f5): _refreshCurrentView,
              const SingleActivator(LogicalKeyboardKey.keyR, control: true): _refreshCurrentView,
              const SingleActivator(LogicalKeyboardKey.escape): () {
                if (_state.searchQuery.isNotEmpty) {
                  _state.clearSearch();
                  _state.searchFocusNode.unfocus();
                } else if (_state.searchFocusNode.hasFocus) {
                  _state.searchFocusNode.unfocus();
                }
              },
            },
            child: Focus(
              autofocus: true,
              onKeyEvent: _handleNavigationKey,
              child: mainBody,
            ),
          ),
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final windowSize = Size(constraints.maxWidth, constraints.maxHeight);
            if (beosCutoutActive) {
              final rects = WindowShapeService.buildBeosCutoutRects(
                windowSize: windowSize,
                tabWidth: StyledWindowTitleBar.beosTabWidthFor(styleTheme),
                tabHeight: styleTheme.titleBarHeight,
              );
              WindowShapeService.setInteractiveRects(rects, sourceSize: windowSize);
              WindowShapeService.setCornerRadius(0.0);
              return _BeosWindowResizeOverlay(
                tabWidth: StyledWindowTitleBar.beosTabWidthFor(styleTheme),
                tabHeight: styleTheme.titleBarHeight,
                child: scaffold,
              );
            } else {
              WindowShapeService.resetShape();
              WindowShapeService.setCornerRadius(effectiveOuterCornerRadius);
            }

            if (!drawWindowFrame || _isWindowMaximized) {
              return scaffold;
            }
            final frameBorder = normalFrameBorder;

            if (!frameBorder.hasVisibleBorder && effectiveOuterCornerRadius <= 0.01) {
              return scaffold;
            }

            final framePadding = _computeFrameBorderPadding(frameBorder, styleTheme);
            final maxInset = math.max(
              math.max(framePadding.left, framePadding.right),
              math.max(framePadding.top, framePadding.bottom),
            );
            final innerRadius = math.max(0.0, effectiveOuterCornerRadius - maxInset);
            final Widget framedChild = innerRadius > 0.01
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(innerRadius),
                    child: scaffold,
                  )
                : scaffold;

            return StyledSurface(
              styleOverride: styleTheme,
              customColorsOverride: customColors,
              regionStyle: RegionStyleSpec(
                surface: const SurfaceStyleSpec(type: SurfaceFillType.solid),
                border: frameBorder,
              ),
              regionColors: windowFrameColors.copyWith(
                surface1: pageBg,
                surface2: pageBg,
                surface3: pageBg,
              ),
              color: pageBg,
              padding: framePadding,
              radius: frameBorder.cornerRadius,
              bevelOverride: frameBorder.type == RegionBorderType.bevelRaised
                  ? StyleBevelType.raised
                  : frameBorder.type == RegionBorderType.bevelSunken
                  ? StyleBevelType.sunken
                  : frameBorder.type == RegionBorderType.etched
                  ? StyleBevelType.etched
                  : StyleBevelType.none,
              applyOpacity: false,
              showShadow: false,
              showGloss: false,
              showDithering: false,
              child: framedChild,
            );
          },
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
    if (_state.isEffectivelyOffline) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          key: const Key('offline_install_warning_dialog'),
          title: Text(l10nOf(context).offlineWarningTitle),
          content: Text(
            'Installing "${app.name}" requires downloading from a Flatpak remote. '
            'Proceed anyway?',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10nOf(context).btnCancel)),
            ElevatedButton(onPressed: () => Navigator.pop(context, true), child: Text(l10nOf(context).offlineInstallAnyway)),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }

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
        final l10n = l10nOf(context);
        return AlertDialog(
          title: Row(children: [SvgPicture.asset('icons/flat_bag.svg', width: 40, height: 40), const SizedBox(width: 16), Text(l10n.aboutTitle)]),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${l10n.detailsVersion} $_appVersion (Build $_appBuild, $arch)', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(l10n.aboutDescription),
                const SizedBox(height: 16),
                Text(
                  l10n.aboutDisclaimer,
                  style: TextStyle(fontSize: 12, color: mutedColor),
                ),
                const SizedBox(height: 16),
                Text('${l10n.aboutLicense}\nCopyright (c) 2026 Alexey Nechay', style: TextStyle(fontSize: 12, color: mutedColor)),
              ],
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.btnClose))],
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

/// Computes per-side inset padding matching the rendered stroke/bevel extent of [border]
/// so thick window frames never paint over adjacent controls such as the vertical scrollbar.
EdgeInsets _computeFrameBorderPadding(BorderStyleSpec border, AppStyleTheme style) {
  if (!border.hasVisibleBorder) return EdgeInsets.zero;
  final double stroke = border.width.clamp(0.5, 6.0);
  final double sideExtent;
  switch (border.type) {
    case RegionBorderType.none:
      return EdgeInsets.zero;
    case RegionBorderType.doubleLine:
      final lineW = math.max(0.8, stroke * 0.45);
      final gap = math.max(1.5, stroke * 0.65);
      sideExtent = math.max(stroke, lineW * 2.0 + gap);
      break;
    case RegionBorderType.bevelRaised:
    case RegionBorderType.bevelSunken:
      final depth = math.max(stroke, style.bevelDepth.clamp(1.0, 4.0)).clamp(0.5, 4.0);
      sideExtent = math.max(stroke, depth);
      break;
    case RegionBorderType.etched:
      final depth = math.max(stroke, style.bevelDepth.clamp(1.0, 4.0)).clamp(0.5, 4.0);
      sideExtent = math.max(stroke, (depth * 0.7).clamp(0.75, 2.0) * 2.0);
      break;
    case RegionBorderType.solid:
    case RegionBorderType.dashed:
    case RegionBorderType.dotted:
      sideExtent = stroke;
      break;
  }

  return EdgeInsets.fromLTRB(
    border.showLeft ? sideExtent : 0.0,
    border.showTop ? sideExtent : 0.0,
    border.showRight ? sideExtent : 0.0,
    border.showBottom ? sideExtent : 0.0,
  );
}

/// Lightweight L-shaped window edge & corner resize handles for BeOS cutout mode,
/// where GTK3's outer CSD resize ring is clipped away to achieve a clean cutout.
/// Edge strips are kept thin (4px) so the right-edge handle sits on the frame border
/// and gutter margin without overlapping the vertical scrollbar thumb.
class _BeosWindowResizeOverlay extends StatelessWidget {
  final double tabWidth;
  final double tabHeight;
  final Widget child;

  const _BeosWindowResizeOverlay({
    required this.tabWidth,
    required this.tabHeight,
    required this.child,
  });

  static const double _edgeThickness = 4.0;
  static const double _cornerSize = 10.0;

  Widget _buildHandle({
    required Key key,
    required ResizeEdge edge,
    required MouseCursor cursor,
  }) {
    return MouseRegion(
      key: key,
      cursor: cursor,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onPanStart: (_) => windowManager.startResizing(edge),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        // Left body edge
        Positioned(
          left: 0,
          top: tabHeight,
          bottom: _cornerSize,
          width: _edgeThickness,
          child: _buildHandle(
            key: const Key('beos_resize_left'),
            edge: ResizeEdge.left,
            cursor: SystemMouseCursors.resizeLeft,
          ),
        ),
        // Right body edge (thin 4px strip so vertical scrollbar thumb stays unobstructed)
        Positioned(
          right: 0,
          top: tabHeight + _cornerSize,
          bottom: _cornerSize,
          width: _edgeThickness,
          child: _buildHandle(
            key: const Key('beos_resize_right'),
            edge: ResizeEdge.right,
            cursor: SystemMouseCursors.resizeRight,
          ),
        ),
        // Bottom body edge
        Positioned(
          left: _cornerSize,
          right: _cornerSize,
          bottom: 0,
          height: _edgeThickness,
          child: _buildHandle(
            key: const Key('beos_resize_bottom'),
            edge: ResizeEdge.bottom,
            cursor: SystemMouseCursors.resizeDown,
          ),
        ),
        // Top body shelf edge (to the right of the BeOS tab)
        Positioned(
          left: tabWidth,
          right: _cornerSize,
          top: tabHeight,
          height: _edgeThickness,
          child: _buildHandle(
            key: const Key('beos_resize_top_shelf'),
            edge: ResizeEdge.top,
            cursor: SystemMouseCursors.resizeUp,
          ),
        ),
        // Top tab edge
        Positioned(
          left: 8.0,
          width: math.max(0.0, tabWidth - 16.0),
          top: 0,
          height: 3.0,
          child: _buildHandle(
            key: const Key('beos_resize_top_tab'),
            edge: ResizeEdge.top,
            cursor: SystemMouseCursors.resizeUp,
          ),
        ),
        // Bottom-left corner
        Positioned(
          left: 0,
          bottom: 0,
          width: _cornerSize,
          height: _cornerSize,
          child: _buildHandle(
            key: const Key('beos_resize_bottom_left'),
            edge: ResizeEdge.bottomLeft,
            cursor: SystemMouseCursors.resizeDownLeft,
          ),
        ),
        // Bottom-right corner
        Positioned(
          right: 0,
          bottom: 0,
          width: _cornerSize,
          height: _cornerSize,
          child: _buildHandle(
            key: const Key('beos_resize_bottom_right'),
            edge: ResizeEdge.bottomRight,
            cursor: SystemMouseCursors.resizeDownRight,
          ),
        ),
        // Top-right corner of the main body (at the right end of the BeOS shelf)
        Positioned(
          right: 0,
          top: tabHeight,
          width: _cornerSize,
          height: _cornerSize,
          child: _buildHandle(
            key: const Key('beos_resize_top_right'),
            edge: ResizeEdge.topRight,
            cursor: SystemMouseCursors.resizeUpRight,
          ),
        ),
        // Top-left corner of the BeOS tab
        Positioned(
          left: 0,
          top: 0,
          width: 7.0,
          height: 7.0,
          child: _buildHandle(
            key: const Key('beos_resize_top_left'),
            edge: ResizeEdge.topLeft,
            cursor: SystemMouseCursors.resizeUpLeft,
          ),
        ),
      ],
    );
  }
}

/// Draggable 1px divider between [SideNavigation] and the main content area.
/// Dragging resizes the sidebar and persists on release; double-clicking resets to auto-fit.
class _SidebarResizeDivider extends StatefulWidget {
  final HomeState state;

  const _SidebarResizeDivider({required this.state});

  @override
  State<_SidebarResizeDivider> createState() => _SidebarResizeDividerState();
}

class _SidebarResizeDividerState extends State<_SidebarResizeDivider> {
  double? _dragWidth;
  bool _isHovered = false;

  double _currentRenderedWidth(BuildContext context) {
    final l10n = l10nOf(context);
    final autoWidth = SideNavigation.computeAutoWidth(context, [
      l10n.navInstalled,
      l10n.navRemote,
      l10n.navUpdates,
      l10n.navProcesses,
      l10n.navSettings,
      l10n.navLogs,
    ]);
    return widget.state.draftSettings.sidebarWidth ?? autoWidth;
  }

  @override
  Widget build(BuildContext context) {
    final dividerColor = _isHovered || _dragWidth != null
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).dividerColor;

    return Tooltip(
      message: 'Drag to resize sidebar (double-click to auto-fit)',
      waitDuration: const Duration(milliseconds: 600),
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeColumn,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          key: const Key('sidebar_resize_divider'),
          behavior: HitTestBehavior.opaque,
          onDoubleTap: () {
            _dragWidth = null;
            widget.state.setSidebarWidth(null, persist: true);
          },
          onHorizontalDragStart: (_) {
            _dragWidth = _currentRenderedWidth(context);
          },
          onHorizontalDragUpdate: (details) {
            final next = ((_dragWidth ?? _currentRenderedWidth(context)) + details.delta.dx).clamp(56.0, 280.0);
            _dragWidth = next;
            widget.state.setSidebarWidth(next, persist: false);
          },
          onHorizontalDragEnd: (_) {
            final finalWidth = _dragWidth;
            _dragWidth = null;
            if (finalWidth != null) {
              widget.state.setSidebarWidth(finalWidth, persist: true);
            }
          },
          child: SizedBox(
            width: 5,
            child: Center(
              child: Container(
                width: _isHovered || _dragWidth != null ? 2 : 1,
                color: dividerColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
