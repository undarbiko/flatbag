import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../models/background_task.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';
import '../models/app_color_theme.dart';
import '../models/app_statistics.dart';
import '../models/app_style_theme.dart';
import '../models/flatpak_app.dart';
import '../models/flatpak_permissions.dart';
import '../models/flatpak_remote_app.dart';
import '../utils/app_logger.dart';
import '../models/app_settings.dart';
import '../services/app_usage_service.dart';
import '../services/flathub_service.dart';
import '../services/flatpak_service.dart';
import '../services/installed_metadata_service.dart';
import '../services/style_theme_storage_service.dart';
import '../services/theme_storage_service.dart';

enum AppView { messages, installedApps, remoteApps, updates, settings, processes }

/// Represents a non-empty category section with its alphabetically sorted apps.
class AppCategoryGroup<T> {
  final String category;
  final List<T> apps;

  const AppCategoryGroup({required this.category, required this.apps});
}

class HomeState extends ChangeNotifier {
  // --- State Variables ---
  List<FlatpakApp> flatpakInstalledApps = [];
  List<FlatpakApp> flatpakUpdates = [];
  List<FlatpakRemoteApp> remoteApps = [];
  bool isLoading = true;
  bool isCheckingUpdates = false;
  AppView currentView = AppView.installedApps;

  AppSettings settings = AppSettings();
  AppSettings draftSettings = AppSettings();
  List<AppColorTheme> customThemes = [];
  List<AppStyleTheme> customStyleThemes = [];
  int installedAppsViewType = 1;
  int remoteAppsViewType = 1;

  int get appsViewType {
    if (currentView == AppView.remoteApps) return remoteAppsViewType;
    return installedAppsViewType;
  }

  String? statusTextOverride;
  String? installedAppsError;
  String? remoteAppsError;
  bool remoteOfflineBannerDismissed = false;
  String? updatesError;
  bool isOffline = false;
  String? offlineReason;
  FlathubRemoteAvailability? flathubRemoteAvailability;

  /// True when the user manually enabled Offline Mode or a recent network operation failed.
  bool get isEffectivelyOffline => settings.offlineMode || isOffline;

  /// Marks the current session offline without changing the persisted manual setting.
  void markOffline(String reason) {
    final changed = !isOffline || offlineReason != reason;
    isOffline = true;
    offlineReason = reason;
    if (changed) notifyListeners();
  }

  /// Clears the session-level offline flag after a successful network operation or retry.
  void markOnline() {
    if (!isOffline && offlineReason == null) return;
    isOffline = false;
    offlineReason = null;
    notifyListeners();
  }

  /// Persists manual Offline Mode immediately (e.g. from the status bar or dialog action).
  Future<void> setOfflineMode(bool enabled) async {
    settings.offlineMode = enabled;
    draftSettings.offlineMode = enabled;
    if (enabled) {
      offlineReason = 'Offline Mode is enabled in Settings.';
      remoteAppsError = offlineReason;
      remoteOfflineBannerDismissed = false;
    } else {
      isOffline = false;
      offlineReason = null;
      remoteAppsError = null;
      updatesError = null;
    }
    await settings.save();
    notifyListeners();
  }

  /// Clears any session-level offline flag and retries the active view's network fetch.
  Future<void> retryConnection() async {
    if (settings.offlineMode) {
      await setOfflineMode(false);
    } else {
      isOffline = false;
      offlineReason = null;
      remoteAppsError = null;
      remoteOfflineBannerDismissed = false;
      updatesError = null;
      notifyListeners();
    }

    if (currentView == AppView.updates) {
      await fetchUpdates();
    } else if (currentView == AppView.remoteApps) {
      await runBackgroundUpdate(force: true);
    } else {
      await runBackgroundUpdate(force: true);
    }
  }

  // --- Controllers ---
  final ScrollController scrollController = ScrollController();
  final TextEditingController searchController = TextEditingController();
  final FocusNode searchFocusNode = FocusNode();
  final ValueNotifier<int> scrollToSelectedRequest = ValueNotifier<int>(0);

  String? selectedAppId;
  String searchQuery = '';
  String selectedCategory = 'All';
  String sortBy = 'Alphabet'; // 'Alphabet', 'Date', 'Size', 'Category'
  bool isAscending = true;
  final Map<AppView, String> _tabSearchQueries = {};
  final Map<AppView, String> _tabSortBy = {};
  final Map<AppView, bool> _tabSortAscending = {};
  final AppLogger appLogger = AppLogger();

  // --- Flathub Integration ---
  final FlathubService _flathubService;
  final Map<String, Map<String, dynamic>> _flathubDetailsCache = {};
  final FlatpakService _flatpakService;
  final AppUsageService _appUsageService;
  final InstalledMetadataService _installedMetadataService;
  final ThemeStorageService _themeStorageService;
  final StyleThemeStorageService _styleThemeStorageService;

  HomeState({
    FlatpakService? flatpakService,
    FlathubService? flathubService,
    AppUsageService? appUsageService,
    InstalledMetadataService? installedMetadataService,
    ThemeStorageService? themeStorageService,
    StyleThemeStorageService? styleThemeStorageService,
  }) : _flatpakService = flatpakService ?? FlatpakService(),
       _flathubService = flathubService ?? FlathubService(),
       _appUsageService = appUsageService ?? AppUsageService(),
       _installedMetadataService = installedMetadataService ?? InstalledMetadataService(),
       _themeStorageService = themeStorageService ?? ThemeStorageService(),
       _styleThemeStorageService = styleThemeStorageService ?? StyleThemeStorageService();

  // --- Background Task State ---
  List<BackgroundTask> taskQueue = [];
  List<BackgroundTask> completedTasks = [];
  BackgroundTask? currentTask;
  bool _isProcessingQueue = false;
  String? selectedTaskId;

  // --- Launching App Indicator State ---
  static const Duration defaultLaunchIndicatorDuration = Duration(seconds: 3);
  final Map<String, Timer> _launchingAppTimers = {};

  Set<String> get launchingAppIds => Set<String>.unmodifiable(_launchingAppTimers.keys);
  bool get hasLaunchingApps => _launchingAppTimers.isNotEmpty;
  bool isAppLaunching(String appId) => _launchingAppTimers.containsKey(appId);

  /// Marks [appId] as launching for up to [duration] (default 3 seconds).
  /// Returns `false` if [appId] is already marked as launching (preventing duplicate launches).
  bool markAppLaunching(String appId, {Duration duration = defaultLaunchIndicatorDuration}) {
    if (_launchingAppTimers.containsKey(appId)) return false;
    _launchingAppTimers[appId] = Timer(duration, () => clearAppLaunching(appId));
    notifyListeners();
    return true;
  }

  /// Clears the launching indicator for [appId] and cancels its fallback timer.
  void clearAppLaunching(String appId) {
    final timer = _launchingAppTimers.remove(appId);
    if (timer == null) return;
    timer.cancel();
    notifyListeners();
  }

  /// Clears all active launching indicators (e.g. when the FlatBag window loses focus to a launched app).
  void clearAllLaunchingApps() {
    if (_launchingAppTimers.isEmpty) return;
    for (final timer in _launchingAppTimers.values) {
      timer.cancel();
    }
    _launchingAppTimers.clear();
    notifyListeners();
  }

  @override
  // --- Lifecycle Methods ---
  void dispose() {
    for (final timer in _launchingAppTimers.values) {
      timer.cancel();
    }
    _launchingAppTimers.clear();
    scrollController.dispose();
    searchController.dispose();
    searchFocusNode.dispose();
    scrollToSelectedRequest.dispose();
    super.dispose();
  }

  /// Requests keyboard focus on the active toolbar search field.
  void focusSearch() {
    if (currentView == AppView.installedApps ||
        currentView == AppView.remoteApps ||
        currentView == AppView.updates) {
      searchFocusNode.requestFocus();
      searchController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: searchController.text.length,
      );
    }
  }

  /// Moves selection in the active list/grid/icon view by [delta] items (e.g. -1 or +1).
  void moveSelectionBy(int delta) {
    final apps = filteredApps;
    if (apps.isEmpty) return;
    final currentIndex = selectedAppId == null ? -1 : apps.indexWhere((a) => a.uniqueId == selectedAppId);
    final int nextIndex;
    if (currentIndex == -1) {
      nextIndex = delta >= 0 ? 0 : apps.length - 1;
    } else {
      nextIndex = (currentIndex + delta).clamp(0, apps.length - 1);
    }
    if (nextIndex != currentIndex) {
      selectApp(apps[nextIndex].uniqueId);
      requestScrollToSelected();
    }
  }

  /// Signals the active list/grid view to scroll to the currently selected application.
  void requestScrollToSelected() {
    if (selectedAppId == null) return;
    scrollToSelectedRequest.value++;
  }

  // --- Actions & State Updates ---

  void log(String message) {
    appLogger.addMessage(message);
    notifyListeners();
  }

  void setLoading(bool value) {
    isLoading = value;
    notifyListeners();
  }

  void setAppsViewType(int type) {
    if (currentView == AppView.remoteApps) {
      remoteAppsViewType = type;
      settings.lastRemoteAppsView = type;
    } else {
      installedAppsViewType = type;
      settings.lastInstalledAppsView = type;
    }
    settings.save(); // Persist the last used view immediately
    notifyListeners();
  }

  /// Updates the sidebar width (or clears to `null` for auto-fit). Persists when [persist] is true.
  void setSidebarWidth(double? width, {bool persist = true}) {
    final normalized = width?.clamp(56.0, 280.0);
    settings.sidebarWidth = normalized;
    draftSettings.sidebarWidth = normalized;
    if (persist) {
      settings.save();
    }
    notifyListeners();
  }

  void setStatusText(String? text) {
    statusTextOverride = text;
    notifyListeners();
  }

  void setView(AppView view) {
    // Revert any unapplied settings if navigating away from the settings view
    if (currentView == AppView.settings && view != AppView.settings) {
      if (settingsHasChanges) {
        cancelSettings();
      }
    }

    // Persist leaving tab's toolbar filter/sort state so switching tabs keeps each tab independent.
    _tabSearchQueries[currentView] = searchQuery;
    _tabSortBy[currentView] = sortBy;
    _tabSortAscending[currentView] = isAscending;

    currentView = view;

    final restoredQuery = _tabSearchQueries[currentView] ?? '';
    searchQuery = restoredQuery;
    if (searchController.text != restoredQuery) {
      searchController.value = TextEditingValue(
        text: restoredQuery,
        selection: TextSelection.collapsed(offset: restoredQuery.length),
      );
    }
    sortBy = _tabSortBy[currentView] ?? 'Alphabet';
    isAscending = _tabSortAscending[currentView] ?? true;

    // Auto-fetch updates when switching to the updates tab
    if (currentView == AppView.updates && flatpakUpdates.isEmpty) {
      fetchUpdates();
    }
    // Auto-fetch remote apps when switching to the remote apps tab
    if (currentView == AppView.remoteApps && remoteApps.isEmpty) {
      fetchRemoteApps();
    }

    // Ensure the selected category is valid for the new view to prevent DropdownButton errors
    if (!availableCategories.contains(selectedCategory)) {
      selectedCategory = 'All';
    }
    if (!canSortByCategory && sortBy == 'Category') {
      sortBy = 'Alphabet';
    }
    _lastTappedAppId = null;
    _lastTapTime = null;
    notifyListeners();
  }

  void updateSearch(String query) {
    searchQuery = query;
    _tabSearchQueries[currentView] = query;
    if (selectedAppId != null && !filteredApps.any((a) => a.uniqueId == selectedAppId)) {
      selectedAppId = null;
    }
    notifyListeners();
  }

  void clearSearch() {
    searchController.clear();
    searchQuery = '';
    _tabSearchQueries[currentView] = '';
    notifyListeners();
  }

  void setCategory(String category) {
    selectedCategory = category;
    if (!canSortByCategory && sortBy == 'Category') {
      sortBy = 'Alphabet';
    }
    if (selectedAppId != null && !filteredApps.any((a) => a.uniqueId == selectedAppId)) {
      selectedAppId = null;
    }
    notifyListeners();
  }

  void setSort(String sort) {
    if (sort == 'Category' && !canSortByCategory) return;
    sortBy = sort;
    _tabSortBy[currentView] = sort;
    _persistCurrentTabSort();
    notifyListeners();
  }

  void toggleSortOrder() {
    isAscending = !isAscending;
    _tabSortAscending[currentView] = isAscending;
    _persistCurrentTabSort();
    notifyListeners();
  }

  void _persistCurrentTabSort() {
    if (currentView == AppView.installedApps) {
      settings.installedSortBy = sortBy;
      settings.installedSortAscending = isAscending;
      draftSettings.installedSortBy = sortBy;
      draftSettings.installedSortAscending = isAscending;
      settings.save();
    } else if (currentView == AppView.remoteApps) {
      settings.remoteSortBy = sortBy;
      settings.remoteSortAscending = isAscending;
      draftSettings.remoteSortBy = sortBy;
      draftSettings.remoteSortAscending = isAscending;
      settings.save();
    }
  }

  static const Duration doubleClickWindow = Duration(milliseconds: 300);
  String? _lastTappedAppId;
  DateTime? _lastTapTime;

  void selectApp(String? appId) {
    selectedAppId = appId;
    if (appId != null) {
      _fetchFlathubDetails(appId);
    }
    notifyListeners();
  }

  /// Handles an item tap immediately with zero gesture-arena double-tap delay.
  /// Returns true when the tap qualifies as a double-click (and the setting is enabled),
  /// keeping the item selected so the caller can execute its main action.
  bool handleItemTap(
    String appId, {
    bool toggleSelectionWhenDisabled = true,
    DateTime? now,
  }) {
    final isAlreadySelected = selectedAppId == appId;

    if (!settings.doubleClickMainAction) {
      _lastTappedAppId = null;
      _lastTapTime = null;
      selectApp(toggleSelectionWhenDisabled && isAlreadySelected ? null : appId);
      return false;
    }

    final tapTime = now ?? DateTime.now();
    final isDoubleClick =
        _lastTappedAppId == appId &&
        _lastTapTime != null &&
        tapTime.difference(_lastTapTime!) <= doubleClickWindow;

    if (isDoubleClick) {
      // Clear tracking so a rapid triple-click does not fire the main action twice.
      _lastTappedAppId = null;
      _lastTapTime = null;
      if (!isAlreadySelected) {
        selectApp(appId);
      }
      return true;
    }

    _lastTappedAppId = appId;
    _lastTapTime = tapTime;
    if (!isAlreadySelected) {
      selectApp(appId);
    }
    return false;
  }

  void selectTask(String? taskId) {
    if (selectedTaskId == taskId) {
      selectedTaskId = null;
    } else {
      selectedTaskId = taskId;
    }
    notifyListeners();
  }

  void deleteTask(String taskId) {
    completedTasks.removeWhere((t) => t.id == taskId);
    taskQueue.removeWhere((t) => t.id == taskId);
    if (selectedTaskId == taskId) {
      selectedTaskId = null;
    }
    notifyListeners();
  }

  /// Cancels a task that is still waiting in [taskQueue] and moves it to [completedTasks].
  /// Returns `true` if the task was found and canceled.
  bool cancelQueuedTask(String taskId) {
    final index = taskQueue.indexWhere((t) => t.id == taskId);
    if (index == -1) return false;
    final task = taskQueue.removeAt(index);
    task.status = TaskStatus.canceled;
    task.endTime = DateTime.now();
    task.log.add('Canceled by user while queued.');
    completedTasks.add(task);
    log('Canceled queued task: ${task.type.name} for ${task.name}');
    notifyListeners();
    return true;
  }

  bool get settingsHasChanges {
    return jsonEncode(settings.toJson()) != jsonEncode(draftSettings.toJson());
  }

  Future<void> initSettings() async {
    settings = await AppSettings.load();
    customThemes = await _themeStorageService.loadCustomThemes();
    customStyleThemes = await _styleThemeStorageService.loadCustomStyleThemes();
    if (!_isValidThemeId(settings.themeMode)) {
      settings.themeMode = SystemThemeIds.system;
    }
    if (!_isValidStyleThemeId(settings.styleTheme)) {
      settings.styleTheme = BuiltInStyleThemes.defaultId;
    }
    draftSettings = AppSettings.fromJson(settings.toJson());
    AppTheme.locale.value = AppTheme.parseLocale(settings.language);
    AppTheme.seedColor.value = Color(settings.accentColor);
    AppTheme.applyThemeSelection(themeId: settings.themeMode, customThemes: customThemes);
    AppTheme.applyStyleSelection(styleId: settings.styleTheme, customStyleThemes: customStyleThemes);
    AppTheme.scrollbarConfig.value = AppScrollbarConfig.fromSettings(settings);
    installedAppsViewType = settings.defaultInstalledAppsView == -1 ? settings.lastInstalledAppsView : settings.defaultInstalledAppsView;
    remoteAppsViewType = settings.defaultRemoteAppsView == -1 ? settings.lastRemoteAppsView : settings.defaultRemoteAppsView;
    settings.lastInstalledAppsView = installedAppsViewType;
    settings.lastRemoteAppsView = remoteAppsViewType;
    _tabSortBy[AppView.installedApps] = settings.installedSortBy;
    _tabSortAscending[AppView.installedApps] = settings.installedSortAscending;
    _tabSortBy[AppView.remoteApps] = settings.remoteSortBy;
    _tabSortAscending[AppView.remoteApps] = settings.remoteSortAscending;
    sortBy = _tabSortBy[currentView] ?? sortBy;
    isAscending = _tabSortAscending[currentView] ?? isAscending;
    notifyListeners();
  }

  bool _isValidThemeId(String id) {
    if (SystemThemeIds.isSystemTheme(id)) return true;
    if (BuiltInColorThemes.findById(id) != null) return true;
    return customThemes.any((t) => t.id == id);
  }

  bool _isValidStyleThemeId(String id) {
    if (BuiltInStyleThemes.findById(id) != null) return true;
    return customStyleThemes.any((s) => s.id == id);
  }

  /// Resolves a preset or custom theme by [id], or returns null for built-in system modes.
  AppColorTheme? findColorThemeById(String id) {
    final preset = BuiltInColorThemes.findById(id);
    if (preset != null) return preset;
    for (final custom in customThemes) {
      if (custom.id == id) return custom;
    }
    return null;
  }

  /// Resolves a built-in or user custom style theme by [id].
  AppStyleTheme? findStyleThemeById(String id) {
    final builtIn = BuiltInStyleThemes.findById(id);
    if (builtIn != null) return builtIn;
    for (final custom in customStyleThemes) {
      if (custom.id == id) return custom;
    }
    return null;
  }

  /// Creates or updates a user-owned custom style theme and persists it immediately to `style_themes.json`.
  Future<void> saveCustomStyleTheme(AppStyleTheme style, {bool selectInDraft = false}) async {
    if (style.isBuiltIn || BuiltInStyleThemes.findById(style.id) != null) {
      return;
    }
    final sanitized = style.copyWith(isBuiltIn: false);
    final index = customStyleThemes.indexWhere((s) => s.id == sanitized.id);
    if (index != -1) {
      customStyleThemes = [
        for (int i = 0; i < customStyleThemes.length; i++) i == index ? sanitized : customStyleThemes[i],
      ];
    } else {
      customStyleThemes = [...customStyleThemes, sanitized];
    }
    await _styleThemeStorageService.saveCustomStyleThemes(customStyleThemes);

    if (selectInDraft) {
      draftSettings.styleTheme = sanitized.id;
      if (draftSettings.applyLinkedColorTheme &&
          sanitized.linkedColorThemeId != null &&
          _isValidThemeId(sanitized.linkedColorThemeId!)) {
        draftSettings.themeMode = sanitized.linkedColorThemeId!;
        AppTheme.applyThemeSelection(themeId: draftSettings.themeMode, customThemes: customThemes);
      }
    }
    if (draftSettings.styleTheme == sanitized.id || settings.styleTheme == sanitized.id) {
      AppTheme.applyStyleSelection(styleId: draftSettings.styleTheme, customStyleThemes: customStyleThemes);
    }
    notifyListeners();
  }

  /// Deletes a user-owned custom style theme and falls back to `Default` if it was active.
  Future<void> deleteCustomStyleTheme(String styleId) async {
    if (BuiltInStyleThemes.findById(styleId) != null) {
      return;
    }
    final beforeLen = customStyleThemes.length;
    customStyleThemes = customStyleThemes.where((s) => s.id != styleId).toList();
    if (customStyleThemes.length == beforeLen) return;
    await _styleThemeStorageService.saveCustomStyleThemes(customStyleThemes);

    bool savedSettingsChanged = false;
    if (settings.styleTheme == styleId) {
      settings.styleTheme = BuiltInStyleThemes.defaultId;
      savedSettingsChanged = true;
    }
    if (draftSettings.styleTheme == styleId) {
      draftSettings.styleTheme = BuiltInStyleThemes.defaultId;
    }
    if (savedSettingsChanged) {
      await settings.save();
    }
    AppTheme.applyStyleSelection(styleId: draftSettings.styleTheme, customStyleThemes: customStyleThemes);
    notifyListeners();
  }

  /// Creates or updates a user-owned custom theme and persists it immediately to `themes.json`.
  Future<void> saveCustomTheme(AppColorTheme theme, {bool selectInDraft = false}) async {
    if (theme.isBuiltIn || SystemThemeIds.isSystemTheme(theme.id) || BuiltInColorThemes.findById(theme.id) != null) {
      return;
    }
    final sanitized = theme.copyWith(isBuiltIn: false);
    final index = customThemes.indexWhere((t) => t.id == sanitized.id);
    if (index != -1) {
      customThemes = [
        for (int i = 0; i < customThemes.length; i++) i == index ? sanitized : customThemes[i],
      ];
    } else {
      customThemes = [...customThemes, sanitized];
    }
    await _themeStorageService.saveCustomThemes(customThemes);

    if (selectInDraft) {
      draftSettings.themeMode = sanitized.id;
    }
    if (draftSettings.themeMode == sanitized.id || settings.themeMode == sanitized.id) {
      AppTheme.applyThemeSelection(themeId: draftSettings.themeMode, customThemes: customThemes);
    }
    notifyListeners();
  }

  /// Deletes a user-owned custom theme and falls back to `Default` if it was active.
  Future<void> deleteCustomTheme(String themeId) async {
    if (SystemThemeIds.isSystemTheme(themeId) || BuiltInColorThemes.findById(themeId) != null) {
      return;
    }
    final beforeLen = customThemes.length;
    customThemes = customThemes.where((t) => t.id != themeId).toList();
    if (customThemes.length == beforeLen) return;
    await _themeStorageService.saveCustomThemes(customThemes);

    bool savedSettingsChanged = false;
    if (settings.themeMode == themeId) {
      settings.themeMode = SystemThemeIds.system;
      savedSettingsChanged = true;
    }
    if (draftSettings.themeMode == themeId) {
      draftSettings.themeMode = SystemThemeIds.system;
    }
    if (savedSettingsChanged) {
      await settings.save();
    }
    bool styleLinksChanged = false;
    final updatedStyles = customStyleThemes.map((style) {
      if (style.linkedColorThemeId == themeId) {
        styleLinksChanged = true;
        return style.copyWith(clearLinkedColorTheme: true);
      }
      return style;
    }).toList();
    if (styleLinksChanged) {
      customStyleThemes = updatedStyles;
      await _styleThemeStorageService.saveCustomStyleThemes(customStyleThemes);
      AppTheme.applyStyleSelection(styleId: draftSettings.styleTheme, customStyleThemes: customStyleThemes);
    }
    AppTheme.applyThemeSelection(themeId: draftSettings.themeMode, customThemes: customThemes);
    notifyListeners();
  }

  void updateDraftSettings({
    bool? persistWindowSize,
    bool? autoCheckUpdates,
    bool? offlineMode,
    String? language,
    bool? doubleClickMainAction,
    bool? animateScrollToSelected,
    String? defaultInstallScope,
    String? themeMode,
    String? styleTheme,
    bool? applyLinkedColorTheme,
    int? accentColor,
    double? textScale,
    bool? scrollbarShowArrows,
    double? scrollbarWidth,
    String? scrollbarHandleStyle,
    String? scrollbarTrackClickBehavior,
    int? defaultInstalledAppsView,
    int? defaultRemoteAppsView,
    bool? iconViewShowCategory,
    bool? iconViewShowVersion,
    bool? iconViewFixedColumnsEnabled,
    int? iconViewFixedColumns,
    bool? gridViewShowCategory,
    bool? gridViewShowVersion,
    bool? gridViewShowAppId,
    bool? gridViewShowSize,
    bool? gridViewShowDate,
    bool? gridViewFixedColumnsEnabled,
    int? gridViewFixedColumns,
    bool? listViewShowCategory,
    bool? listViewShowVersion,
    bool? listViewShowAppId,
    bool? listViewShowSize,
    bool? listViewShowDate,
    bool? listViewShowDescription,
    bool? showWebSearch,
    String? aiSearchProvider,
    String? aiSearchCustomUrl,
    String? aiSearchPromptTemplate,
  }) {
    if (persistWindowSize != null) draftSettings.persistWindowSize = persistWindowSize;
    if (autoCheckUpdates != null) draftSettings.autoCheckUpdates = autoCheckUpdates;
    if (offlineMode != null) draftSettings.offlineMode = offlineMode;
    if (language != null) {
      draftSettings.language = AppSettings.normalizeLanguage(language);
      AppTheme.locale.value = AppTheme.parseLocale(draftSettings.language);
    }
    if (doubleClickMainAction != null) draftSettings.doubleClickMainAction = doubleClickMainAction;
    if (animateScrollToSelected != null) draftSettings.animateScrollToSelected = animateScrollToSelected;
    if (defaultInstallScope != null) draftSettings.defaultInstallScope = defaultInstallScope;
    if (applyLinkedColorTheme != null) {
      draftSettings.applyLinkedColorTheme = applyLinkedColorTheme;
    }
    if (themeMode != null) {
      draftSettings.themeMode = _isValidThemeId(themeMode) ? themeMode : SystemThemeIds.system;
      AppTheme.applyThemeSelection(themeId: draftSettings.themeMode, customThemes: customThemes);
    }
    if (styleTheme != null) {
      final resolvedStyleId = _isValidStyleThemeId(styleTheme) ? styleTheme : BuiltInStyleThemes.defaultId;
      draftSettings.styleTheme = resolvedStyleId;
      AppTheme.applyStyleSelection(styleId: resolvedStyleId, customStyleThemes: customStyleThemes);
      if (themeMode == null && draftSettings.applyLinkedColorTheme) {
        final linkedColorId = findStyleThemeById(resolvedStyleId)?.linkedColorThemeId;
        if (linkedColorId != null && _isValidThemeId(linkedColorId)) {
          draftSettings.themeMode = linkedColorId;
          AppTheme.applyThemeSelection(themeId: linkedColorId, customThemes: customThemes);
        }
      }
    }
    if (accentColor != null) {
      draftSettings.accentColor = accentColor;
      AppTheme.seedColor.value = Color(accentColor);
    }
    if (textScale != null) {
      draftSettings.textScale = textScale;
      AppTheme.textScale.value = textScale;
      windowManager.setMinimumSize(Size(900 + (textScale - 1.0) * 300, 650 + (textScale - 1.0) * 300));
    }
    bool scrollbarChanged = false;
    if (scrollbarShowArrows != null) {
      draftSettings.scrollbarShowArrows = scrollbarShowArrows;
      scrollbarChanged = true;
    }
    if (scrollbarWidth != null) {
      draftSettings.scrollbarWidth = scrollbarWidth.clamp(AppScrollbarConfig.minWidth, AppScrollbarConfig.maxWidth).toDouble();
      scrollbarChanged = true;
    }
    if (scrollbarHandleStyle != null) {
      draftSettings.scrollbarHandleStyle = AppScrollbarConfig.parseHandleStyle(scrollbarHandleStyle).name;
      scrollbarChanged = true;
    }
    if (scrollbarTrackClickBehavior != null) {
      draftSettings.scrollbarTrackClickBehavior = AppScrollbarConfig.parseTrackClickBehavior(scrollbarTrackClickBehavior).name;
      scrollbarChanged = true;
    }
    if (scrollbarChanged) {
      AppTheme.scrollbarConfig.value = AppScrollbarConfig.fromSettings(draftSettings);
    }
    if (defaultInstalledAppsView != null) draftSettings.defaultInstalledAppsView = defaultInstalledAppsView;
    if (defaultRemoteAppsView != null) draftSettings.defaultRemoteAppsView = defaultRemoteAppsView;
    if (iconViewShowCategory != null) draftSettings.iconViewShowCategory = iconViewShowCategory;
    if (iconViewShowVersion != null) draftSettings.iconViewShowVersion = iconViewShowVersion;
    if (iconViewFixedColumnsEnabled != null) draftSettings.iconViewFixedColumnsEnabled = iconViewFixedColumnsEnabled;
    if (iconViewFixedColumns != null) {
      draftSettings.iconViewFixedColumns = iconViewFixedColumns.clamp(
        AppSettings.minIconViewColumns,
        AppSettings.maxIconViewColumns,
      );
    }
    if (gridViewShowCategory != null) draftSettings.gridViewShowCategory = gridViewShowCategory;
    if (gridViewShowVersion != null) draftSettings.gridViewShowVersion = gridViewShowVersion;
    if (gridViewShowAppId != null) draftSettings.gridViewShowAppId = gridViewShowAppId;
    if (gridViewShowSize != null) draftSettings.gridViewShowSize = gridViewShowSize;
    if (gridViewShowDate != null) draftSettings.gridViewShowDate = gridViewShowDate;
    if (gridViewFixedColumnsEnabled != null) draftSettings.gridViewFixedColumnsEnabled = gridViewFixedColumnsEnabled;
    if (gridViewFixedColumns != null) {
      draftSettings.gridViewFixedColumns = gridViewFixedColumns.clamp(
        AppSettings.minGridViewColumns,
        AppSettings.maxGridViewColumns,
      );
    }
    if (listViewShowCategory != null) draftSettings.listViewShowCategory = listViewShowCategory;
    if (listViewShowVersion != null) draftSettings.listViewShowVersion = listViewShowVersion;
    if (listViewShowAppId != null) draftSettings.listViewShowAppId = listViewShowAppId;
    if (listViewShowSize != null) draftSettings.listViewShowSize = listViewShowSize;
    if (listViewShowDate != null) draftSettings.listViewShowDate = listViewShowDate;
    if (listViewShowDescription != null) draftSettings.listViewShowDescription = listViewShowDescription;
    if (showWebSearch != null) draftSettings.showWebSearch = showWebSearch;
    if (aiSearchProvider != null) {
      draftSettings.aiSearchProvider = AppSettings.normalizeAiSearchProvider(aiSearchProvider);
    }
    if (aiSearchCustomUrl != null) draftSettings.aiSearchCustomUrl = aiSearchCustomUrl;
    if (aiSearchPromptTemplate != null) draftSettings.aiSearchPromptTemplate = aiSearchPromptTemplate;
    notifyListeners();
  }

  void applySettings() async {
    settings = AppSettings.fromJson(draftSettings.toJson());
    installedAppsViewType = settings.defaultInstalledAppsView == -1 ? settings.lastInstalledAppsView : settings.defaultInstalledAppsView;
    remoteAppsViewType = settings.defaultRemoteAppsView == -1 ? settings.lastRemoteAppsView : settings.defaultRemoteAppsView;
    settings.lastInstalledAppsView = installedAppsViewType;
    settings.lastRemoteAppsView = remoteAppsViewType;
    await settings.save();
    notifyListeners();
  }

  void cancelSettings() {
    draftSettings = AppSettings.fromJson(settings.toJson());
    AppTheme.locale.value = AppTheme.parseLocale(settings.language);
    AppTheme.seedColor.value = Color(settings.accentColor);
    AppTheme.applyThemeSelection(themeId: settings.themeMode, customThemes: customThemes);
    AppTheme.applyStyleSelection(styleId: settings.styleTheme, customStyleThemes: customStyleThemes);
    AppTheme.textScale.value = settings.textScale;
    AppTheme.scrollbarConfig.value = AppScrollbarConfig.fromSettings(settings);
    windowManager.setMinimumSize(Size(900 + (settings.textScale - 1.0) * 300, 650 + (settings.textScale - 1.0) * 300));
    notifyListeners();
  }

  void restoreDefaultSettings() {
    final currentWidth = draftSettings.windowWidth;
    final currentHeight = draftSettings.windowHeight;
    draftSettings = AppSettings();
    draftSettings.windowWidth = currentWidth;
    draftSettings.windowHeight = currentHeight;
    AppTheme.locale.value = AppTheme.parseLocale(draftSettings.language);
    AppTheme.seedColor.value = Color(draftSettings.accentColor);
    AppTheme.applyThemeSelection(themeId: draftSettings.themeMode, customThemes: customThemes);
    AppTheme.applyStyleSelection(styleId: draftSettings.styleTheme, customStyleThemes: customStyleThemes);
    AppTheme.textScale.value = draftSettings.textScale;
    AppTheme.scrollbarConfig.value = AppScrollbarConfig.fromSettings(draftSettings);
    windowManager.setMinimumSize(Size(900 + (draftSettings.textScale - 1.0) * 300, 650 + (draftSettings.textScale - 1.0) * 300));
    notifyListeners();
  }

  void removeApp(String uniqueId) {
    flatpakInstalledApps.removeWhere((a) => a.uniqueId == uniqueId);
    selectedAppId = null;
    isLoading = false;
    notifyListeners();
  }

  void updateAllApps() {
    for (var app in List.from(filteredUpdates)) {
      if (app.eolMessage != null) {
        if (app.eolRebaseId != null) {
          migrateApp(app);
        } else {
          uninstallApp(app.name, app.application, app.installation);
        }
      } else {
        updateApp(app);
      }
    }
  }

  Future<int> executeAppCommand(String appId) {
    return _flatpakService.executeAppCommand(appId);
  }

  /// Lazily fetches Flathub download statistics for [appId].
  Future<FlathubAppStats?> fetchRemoteAppStatistics(String appId, {bool forceRefresh = false}) {
    return _flathubService.getAppStatistics(appId, forceRefresh: forceRefresh);
  }

  /// Records the start of a FlatBag-initiated app launch.
  Future<void> recordAppLaunchStart(String appId, DateTime startedAt) {
    return _appUsageService.recordLaunchStart(appId, startedAt);
  }

  /// Completes a previously recorded FlatBag-initiated app launch with its exit time.
  Future<void> completeAppLaunchSession(String appId, DateTime startedAt, DateTime endedAt) {
    return _appUsageService.completeLaunchSession(appId, startedAt, endedAt);
  }

  /// Removes a launch record when startup fails immediately.
  Future<void> removeAppLaunchSession(String appId, DateTime startedAt) {
    return _appUsageService.removeLaunchSession(appId, startedAt);
  }

  /// Loads locally recorded FlatBag launch history for [appId].
  Future<LocalUsageSummary> getLocalAppUsage(String appId) {
    return _appUsageService.getLocalUsageSummary(appId);
  }

  /// Clears locally recorded FlatBag launch history for [appId].
  Future<void> clearLocalAppUsage(String appId) {
    return _appUsageService.clearAppHistory(appId);
  }

  /// Explicitly scans the host systemd user journal for [appId] launch scopes over [lookbackDays] days.
  Future<SystemJournalUsageResult> scanSystemJournalUsage(String appId, {int lookbackDays = 30}) {
    return _flatpakService.scanSystemJournalUsage(appId, lookbackDays: lookbackDays);
  }

  /// Loads base metadata and user overrides for [appId].
  Future<FlatpakPermissionsState> getAppPermissionsState(String appId, {String? installation}) {
    return _flatpakService.getAppPermissionsState(appId, installation: installation);
  }

  /// Applies incremental user permission overrides for [appId]. Returns null on success, or an error message.
  Future<String?> applyPermissionOverrides(String appId, List<String> overrideArgs) {
    return _flatpakService.applyPermissionOverrides(appId, overrideArgs);
  }

  /// Resets all user permission overrides for [appId]. Returns null on success, or an error message.
  Future<String?> resetPermissionOverrides(String appId) {
    return _flatpakService.resetPermissionOverrides(appId);
  }

  /// Updates the cached summary permission labels for matching installed app entries after an edit or reset.
  void updateInstalledAppPermissionsSummary(String appId, List<String> permissions) {
    bool changed = false;
    flatpakInstalledApps = [
      for (final app in flatpakInstalledApps)
        if (app.application == appId)
          (() {
            changed = true;
            return app.copyWith(permissions: permissions);
          })()
        else
          app,
    ];
    if (changed) {
      notifyListeners();
    }
  }

  /// Dismisses the offline catalog banner for the current session until the next failed refresh.
  void dismissRemoteOfflineBanner() {
    remoteOfflineBannerDismissed = true;
    notifyListeners();
  }

  /// Queries whether the `flathub` remote is configured in user and/or system scopes.
  Future<FlathubRemoteAvailability> checkFlathubRemotes() async {
    final availability = await _flatpakService.getFlathubRemoteAvailability();
    flathubRemoteAvailability = availability;
    notifyListeners();
    return availability;
  }

  /// Adds the official Flathub remote in the selected scope and refreshes availability state.
  Future<bool> addFlathubRemote({required bool isSystem}) async {
    final scopeLabel = isSystem ? 'system' : 'user';
    log('Adding official Flathub remote ($scopeLabel scope)...');
    final exitCode = await _flatpakService.addFlathubRemote(isSystem: isSystem);
    if (exitCode == 0) {
      log('Successfully added Flathub remote ($scopeLabel scope).');
      await checkFlathubRemotes();
      return true;
    }
    log('Failed to add Flathub remote ($scopeLabel scope, exit code $exitCode).');
    return false;
  }

  // --- Application Logic ---

  Future<void> fetchFlatpakList() async {
    installedAppsError = null;
    log('Fetching flatpak list...');
    try {
      final List<FlatpakApp> parsedApps = await _flatpakService.getInstalledApps();
      final Map<String, InstalledAppMetadata> storedMeta = await _installedMetadataService.loadAll();

      if (parsedApps.isNotEmpty) {
        log('Successfully loaded ${parsedApps.length} applications.');
        flatpakInstalledApps = parsedApps.map((app) {
          final meta = storedMeta[app.application];
          if (meta == null) return app;
          final versionMatches = meta.version == null || app.version.isEmpty || meta.version == app.version;
          if (!versionMatches) return app;
          return app.copyWith(
            releaseDate: meta.releaseDate,
            downloadSize: meta.downloadSize,
          );
        }).toList();
        _updateRemoteAppsInstalledStatus();
        isLoading = false;
      } else {
        log('No flatpak apps found.');
        log('There are no flatpak apps to display.');
        flatpakInstalledApps = [];
        isLoading = false;
      }
    } catch (e) {
      log('Failed to execute command: $e');
      installedAppsError = 'Unable to load installed Flatpak applications. Ensure flatpak is installed and accessible.';
      isLoading = false;
    }
    notifyListeners();
  }

  Future<void> fetchUpdates() async {
    if (isCheckingUpdates) return;

    if (settings.offlineMode) {
      updatesError = 'Offline Mode is enabled. Disable Offline Mode to check for updates.';
      offlineReason = updatesError;
      notifyListeners();
      return;
    }

    isCheckingUpdates = true;
    updatesError = null;
    notifyListeners();
    log('Checking for updates...');

    try {
      final updates = await _flatpakService.getUpdates();
      flatpakUpdates = updates;
      markOnline();
      log('Found ${updates.length} available updates.');

      log('Checking installed apps against EOL data...');
      final eolData = isEffectivelyOffline ? const <String, String>{} : await _flathubService.getEolData();

      if (eolData.isNotEmpty) {
        for (var app in flatpakInstalledApps) {
          if (eolData.containsKey(app.application)) {
            log('Found EOL match for ${app.name} (${app.application})');
            final eolReason = eolData[app.application]!;
            // Heuristic: If the reason looks like an ID (no spaces), it's a rebase.
            final String? newId = !eolReason.contains(' ') ? eolReason.replaceAll('[', '').replaceAll(']', '').replaceAll('"', '').trim() : null;
            final String displayMessage = newId != null ? 'Rebased to $newId' : eolReason;

            // Check if this app is already in the updates list (e.g. normal update + EOL)
            final existingIndex = flatpakUpdates.indexWhere((u) => u.application == app.application);

            if (existingIndex != -1) {
              flatpakUpdates[existingIndex] = flatpakUpdates[existingIndex].copyWith(eolMessage: displayMessage, eolRebaseId: newId);
            } else {
              // Add as a special update entry
              flatpakUpdates.add(app.copyWith(eolMessage: displayMessage, eolRebaseId: newId));
            }
          }
        }
      } else {
        log('No EOL data available or list is empty.');
      }
    } catch (e) {
      log('Error checking updates: $e');
      updatesError = 'Unable to check for updates. Check your internet connection and configured Flatpak remotes.';
      markOffline(updatesError!);
    }

    isCheckingUpdates = false;
    notifyListeners();
  }

  Future<void> fetchRemoteApps({bool force = false, bool forceSizes = false}) async {
    if (remoteApps.isNotEmpty && !force) return; // Don't refetch if we already have them

    final allowNetwork = !settings.offlineMode && (!isOffline || force);
    remoteAppsError = null;
    if (allowNetwork) {
      remoteOfflineBannerDismissed = false;
    }
    log('Fetching remote apps from Flathub...');
    try {
      final apps = await _flathubService.getRemoteApps(
        forceRefresh: force && allowNetwork,
        allowNetwork: allowNetwork,
      );
      if (apps.isNotEmpty) {
        remoteApps = apps;
        log('Successfully loaded ${apps.length} remote applications.');
        _updateRemoteAppsInstalledStatus();
        fetchRemoteSizes(force: (force || forceSizes) && allowNetwork);
      }
      if (_flathubService.lastRemoteError != null) {
        remoteAppsError = settings.offlineMode
            ? 'Offline Mode is enabled.'
            : 'Unable to reach Flathub. Check your internet connection and try again.';
        if (!settings.offlineMode) {
          markOffline(remoteAppsError!);
        }
        log(_flathubService.lastRemoteError!);
      } else if (apps.isEmpty && remoteApps.isEmpty) {
        remoteAppsError = settings.offlineMode
            ? 'Offline Mode is enabled.'
            : 'Unable to reach Flathub. Check your internet connection and try again.';
        if (!settings.offlineMode) {
          markOffline(remoteAppsError!);
        }
      } else if (allowNetwork) {
        markOnline();
      }
    } catch (e) {
      log('Failed to fetch remote apps: $e');
      remoteAppsError = 'Unable to reach Flathub. Check your internet connection and try again.';
      markOffline(remoteAppsError!);
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> runBackgroundUpdate({bool force = false}) async {
    if (settings.offlineMode) {
      offlineReason = 'Offline Mode is enabled.';
      if (force) {
        remoteAppsError = 'Offline Mode is enabled.';
        remoteOfflineBannerDismissed = false;
        isLoading = false;
        notifyListeners();
      }
      return;
    }
    if (!force && isOffline) {
      return;
    }
    if (force) setLoading(true);
    bool appCountChanged = false;
    await _flathubService.fetchAndSaveRemoteAppsInBackground(
      forceRefresh: force,
      onLog: (msg) {
        log(msg);
        if (msg == 'App count changed.') {
          appCountChanged = true;
        }
        if (msg == 'Successfully saved Flathub apps list.') {
          // The background worker finished. Reload from the newly saved disk cache.
          remoteAppsError = null;
          remoteOfflineBannerDismissed = false;
          markOnline();
          remoteApps = [];
          fetchRemoteApps(force: false, forceSizes: force || appCountChanged);
        } else if (msg.startsWith('Error:')) {
          remoteAppsError = 'Unable to refresh the Flathub catalog. You may be offline.';
          remoteOfflineBannerDismissed = false;
          markOffline(remoteAppsError!);
          if (isLoading) setLoading(false);
          notifyListeners();
        } else if (msg == 'DONE') {
          if (isLoading) setLoading(false);
        }
      },
    );
  }

  void _updateRemoteAppsInstalledStatus() {
    if (remoteApps.isEmpty) return;
    final installedIds = flatpakInstalledApps.map((a) => a.application).toSet();

    remoteApps = remoteApps.map((app) {
      final isInstalled = installedIds.contains(app.flatpakAppId);
      return app.isInstalled != isInstalled ? app.copyWith(isInstalled: isInstalled) : app;
    }).toList();
  }

  /// Fetches the download sizes for remote apps.
  /// Flow:
  /// 1. Try to load previously cached sizes from disk.
  /// 2. If forced or cache is stale, execute 'flatpak remote-ls' for system and user scopes.
  /// 3. Parse the output and merge the sizes into the remote apps list.
  /// 4. Update the local cache file.
  Future<void> fetchRemoteSizes({bool force = false}) async {
    final cacheFile = await _getSizesCacheFile();
    bool isStale = false;

    if (!force && await cacheFile.exists()) {
      // Check if cache is stale (older than 24 hours)
      final lastModified = await cacheFile.lastModified();
      if (DateTime.now().difference(lastModified).inHours >= 24) {
        isStale = true;
        log('Sizes cache is stale (>24h). Refreshing...');
      }

      try {
        final content = await cacheFile.readAsString();
        final Map<String, dynamic> cachedSizes = json.decode(content);

        bool changed = false;
        remoteApps = remoteApps.map((app) {
          if (app.size == null && cachedSizes.containsKey(app.flatpakAppId)) {
            changed = true;
            return app.copyWith(size: cachedSizes[app.flatpakAppId] as String);
          }
          return app;
        }).toList();

        if (changed) notifyListeners();

        // If we successfully loaded sizes, we can skip the slow command unless forced or stale
        if (!isStale && remoteApps.any((app) => app.size != null)) return;
      } catch (e) {
        log('Error reading sizes cache: $e');
      }
    }

    if (!force && !isStale && remoteApps.any((app) => app.size != null)) return;
    if (isEffectivelyOffline) {
      log('Skipping remote app sizes fetch while offline.');
      return;
    }

    log('Fetching remote app sizes...');
    try {
      final sizesByAppId = await _flatpakService.getRemoteDownloadSizes();

      remoteApps = remoteApps.map((app) {
        final size = sizesByAppId[app.flatpakAppId] ?? 'N/A';
        return app.copyWith(size: size);
      }).toList();

      notifyListeners();

      // Save to cache
      final Map<String, String> cacheToSave = {};
      for (var app in remoteApps) {
        if (app.size != null && app.size != 'N/A') {
          cacheToSave[app.flatpakAppId] = app.size!;
        }
      }
      await cacheFile.writeAsString(json.encode(cacheToSave));
    } catch (e) {
      log('Failed to fetch remote sizes: $e');
    }
  }

  Future<File> _getSizesCacheFile() async {
    String dir;
    if (Platform.isWindows) {
      dir = Platform.environment['LOCALAPPDATA'] ?? '.';
      dir = '$dir\\flatbag';
    } else {
      String? home = Platform.environment['HOME'];
      String? xdgCache = Platform.environment['XDG_CACHE_HOME'];
      if (xdgCache != null && xdgCache.isNotEmpty) {
        dir = '$xdgCache/flatbag';
      } else if (home != null) {
        dir = '$home/.cache/flatbag';
      } else {
        dir = Directory.systemTemp.path;
      }
    }
    final d = Directory(dir);
    if (!await d.exists()) {
      await d.create(recursive: true);
    }
    return File('$dir/sizes_cache.json');
  }

  // --- Task Queue Management ---
  int _taskIdCounter = 0;

  void _addTask(TaskType type, String name, String details) {
    final id = '${DateTime.now().microsecondsSinceEpoch}_${_taskIdCounter++}';
    final task = BackgroundTask(id: id, type: type, name: name, details: details);
    taskQueue.add(task);
    log('Queued task: ${type.name} for $name');
    notifyListeners();
    _processQueue();
  }

  /// Processes the background task queue sequentially.
  /// Flow:
  /// 1. Mark the next task as running.
  /// 2. Listen to process output to parse progress metrics.
  /// 3. Execute the corresponding Flatpak command.
  /// 4. Update task status and trigger UI refreshes upon completion.
  Future<void> _processQueue() async {
    if (_isProcessingQueue || taskQueue.isEmpty) return;

    _isProcessingQueue = true;
    currentTask = taskQueue.removeAt(0);
    currentTask!.status = TaskStatus.running;
    log('Starting task: ${currentTask!.type.name} for ${currentTask!.name}');
    notifyListeners();

    int exitCode = 1;

    void handleOutput(String line) {
      currentTask!.log.add(line);

      // Example line: "Receiving delta parts: 169/170 12.3 MB/s 5.3 MB/5.3 MB"
      final progressRegex = RegExp(r'(\d+)%|(\d+)\/(\d+)');
      final match = progressRegex.firstMatch(line);
      if (match != null) {
        double progress = 0;
        if (match.group(1) != null) {
          progress = (double.tryParse(match.group(1)!) ?? 0) / 100.0;
        } else if (match.group(2) != null && match.group(3) != null) {
          final current = double.tryParse(match.group(2)!) ?? 0;
          final total = double.tryParse(match.group(3)!) ?? 1;
          if (total > 0) {
            progress = current / total;
          }
        }
        currentTask!.progress = progress;
      }

      notifyListeners();
    }

    switch (currentTask!.type) {
      case TaskType.update:
        exitCode = await _flatpakService.updateAppCommand(currentTask!.details!, onStdOut: handleOutput, onStdErr: handleOutput);
        break;
      case TaskType.migrate:
        final parts = currentTask!.details!.split('->');
        final oldId = parts[0];
        final newId = parts[1];
        final appToMigrate = flatpakInstalledApps.where((a) => a.application == oldId).firstOrNull;
        final isSystem = appToMigrate?.installation == 'system';

        if (oldId == newId) {
          handleOutput('Old and new app IDs are identical ($oldId). Skipping migration.');
          exitCode = 0;
          break;
        }

        handleOutput('Removing old app: $oldId...');
        exitCode = await _flatpakService.uninstallAppCommand(
          oldId,
          isSystem ? 'system' : 'user',
          deleteData: false,
          onStdOut: handleOutput,
          onStdErr: handleOutput,
        );

        if (exitCode == 0) {
          handleOutput('Installing new app: $newId...');
          exitCode = await _flatpakService.installAppCommand(newId, isSystem: isSystem, onStdOut: handleOutput, onStdErr: handleOutput);
        }
        break;
      case TaskType.install:
        final parts = currentTask!.details!.split('|');
        final appId = parts[0];
        final isSystem = parts[1] == 'system';
        exitCode = await _flatpakService.installAppCommand(appId, isSystem: isSystem, onStdOut: handleOutput, onStdErr: handleOutput);
        break;
      case TaskType.uninstall:
        final parts = currentTask!.details!.split('|');
        final appId = parts[0];
        final installation = parts[1];
        exitCode = await _flatpakService.uninstallAppCommand(appId, installation, deleteData: true, onStdOut: handleOutput, onStdErr: handleOutput);
        break;
      default:
        handleOutput('Unknown task type');
        exitCode = -1;
    }

    currentTask!.status = exitCode == 0 ? TaskStatus.success : TaskStatus.failed;
    currentTask!.endTime = DateTime.now();
    currentTask!.progress = 1.0;
    log('Task finished: ${currentTask!.type.name} for ${currentTask!.name} with exit code $exitCode');

    completedTasks.add(currentTask!);

    if (exitCode == 0) {
      await _updateInstalledMetadataForTask(currentTask!);
      if (currentTask!.type != TaskType.update) {
        await fetchFlatpakList();
      }
      if (currentTask!.type == TaskType.update || currentTask!.type == TaskType.migrate) {
        String? targetId = currentTask!.details;
        if (currentTask!.type == TaskType.migrate && targetId != null) {
          targetId = targetId.split('->').first;
        }
        flatpakUpdates.removeWhere((a) => a.application == currentTask!.name || a.application == targetId);
        await fetchFlatpakList();
      }
    }

    currentTask = null;
    _isProcessingQueue = false;
    notifyListeners();

    _processQueue();
  }

  /// Persists remote release date and download size when an install/update/migrate
  /// succeeds, and removes stored metadata on uninstall.
  Future<void> _updateInstalledMetadataForTask(BackgroundTask task) async {
    final details = task.details;
    if (details == null || details.isEmpty) return;

    switch (task.type) {
      case TaskType.install:
        final appId = details.split('|').first;
        await _saveRemoteMetadataForAppId(appId);
        break;
      case TaskType.update:
        await _saveRemoteMetadataForAppId(details);
        break;
      case TaskType.migrate:
        final parts = details.split('->');
        if (parts.length == 2) {
          await _installedMetadataService.removeRecord(parts[0]);
          await _saveRemoteMetadataForAppId(parts[1]);
        }
        break;
      case TaskType.uninstall:
        final appId = details.split('|').first;
        await _installedMetadataService.removeRecord(appId);
        break;
      default:
        break;
    }
  }

  Future<void> _saveRemoteMetadataForAppId(String appId) async {
    final remote = remoteApps.where((r) => r.flatpakAppId == appId).firstOrNull;
    if (remote == null) return;
    final meta = InstalledAppMetadata(
      version: remote.currentReleaseVersion,
      releaseDate: remote.currentReleaseDate,
      downloadSize: remote.size,
    );
    if (!meta.isEmpty) {
      await _installedMetadataService.saveRecord(appId, meta);
    }
  }

  Future<void> updateApp(FlatpakApp app) async {
    _addTask(TaskType.update, app.name, app.application);
    _removeFromUpdates(app.application);
  }

  void migrateApp(FlatpakApp app) {
    if (app.eolRebaseId != null) {
      // Failsafe: Validate that the target app actually exists in Flathub
      final bool targetExists = remoteApps.any((r) => r.flatpakAppId == app.eolRebaseId);
      if (!targetExists && remoteApps.isNotEmpty) {
        log('Warning: Target ${app.eolRebaseId} is not in remote apps. Falling back to uninstall.');
        _addTask(TaskType.uninstall, app.name, '${app.application}|${app.installation}');
        _removeFromUpdates(app.application);
        return;
      }

      _addTask(TaskType.migrate, app.name, '${app.application}->${app.eolRebaseId}');
      _removeFromUpdates(app.application);
    }
  }

  void installApp(String name, String appId, bool isSystem) {
    _addTask(TaskType.install, name, '$appId|${isSystem ? 'system' : 'user'}');
  }

  void uninstallApp(String name, String appId, String installation) {
    _addTask(TaskType.uninstall, name, '$appId|$installation');
    _removeFromUpdates(appId);
  }

  void _removeFromUpdates(String appId) {
    final initialCount = flatpakUpdates.length;
    flatpakUpdates.removeWhere((a) => a.application == appId);
    if (flatpakUpdates.length < initialCount) {
      if (currentView == AppView.updates && selectedAppId != null) {
        if (!flatpakUpdates.any((a) => a.uniqueId == selectedAppId)) {
          selectedAppId = null;
        }
      }
      notifyListeners();
    }
  }

  Future<void> _fetchFlathubDetails(String appId) async {
    if (_flathubDetailsCache.containsKey(appId)) return;
    log('Fetching Flathub details for $appId...');

    try {
      final details = await _flathubService.getAppDetails(appId, allowNetwork: !isEffectivelyOffline);
      if (details != null) {
        _flathubDetailsCache[appId] = details;
        if (selectedAppId == appId) {
          notifyListeners();
        }
      }
    } catch (e) {
      log('Error fetching Flathub details for $appId: $e');
    }
  }

  Future<Map<String, dynamic>?> fetchRawAppDetails(String appId) {
    return _flathubService.getAppDetails(appId, allowNetwork: !isEffectivelyOffline);
  }

  Map<String, dynamic>? getRemoteAppCache(String appId) {
    return _flathubService.getCachedAppStreamData(appId);
  }

  // --- Getters / Computed Properties ---

  List<String> get availableCategories {
    final Set<String> categories = {};

    if (currentView == AppView.remoteApps) {
      for (var app in remoteApps) {
        categories.addAll(app.categories);
      }
    } else if (currentView == AppView.updates) {
      for (var app in flatpakUpdates) {
        categories.addAll(app.categories);
      }
    } else {
      for (var app in flatpakInstalledApps) {
        categories.addAll(app.categories);
      }
    }
    final list = categories.toList();
    list.sort();
    return ['All', 'All (show uncategorized)', ...list];
  }

  /// Whether sorting by category is currently permitted (only when viewing all categories).
  bool get canSortByCategory => selectedCategory == 'All' || selectedCategory == 'All (show uncategorized)';

  /// Whether apps should currently be rendered grouped by category.
  bool get isCategorySortActive => sortBy == 'Category' && canSortByCategory;

  /// Sort options shown in the Installed and Remote toolbars.
  List<String> get availableSortOptions =>
      canSortByCategory ? const ['Alphabet', 'Date', 'Size', 'Category'] : const ['Alphabet', 'Date', 'Size'];

  List<FlatpakApp> get filteredApps {
    List<FlatpakApp> list = flatpakInstalledApps.where((app) {
      final matchesSearch =
          searchQuery.isEmpty ||
          app.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
          app.application.toLowerCase().contains(searchQuery.toLowerCase()) ||
          app.description.toLowerCase().contains(searchQuery.toLowerCase()) ||
          app.keywords.any((keyword) => keyword.toLowerCase().contains(searchQuery.toLowerCase())) ||
          app.categories.any((category) => category.toLowerCase().contains(searchQuery.toLowerCase()));

      bool matchesCategory = false;
      if (selectedCategory == 'All') {
        matchesCategory = app.categories.isNotEmpty && !app.categories.contains('Uncategorized');
      } else if (selectedCategory == 'All (show uncategorized)') {
        matchesCategory = true;
      } else {
        matchesCategory = app.categories.contains(selectedCategory);
      }
      return matchesSearch && matchesCategory;
    }).toList();

    list.sort((a, b) {
      int result;
      switch (sortBy) {
        case 'Date':
          result = (a.installDate ?? DateTime(0)).compareTo(b.installDate ?? DateTime(0));
          break;
        case 'Size':
          result = _compareSizes(a.size, b.size);
          break;
        case 'Alphabet':
        default:
          result = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      }
      if (result == 0 && sortBy != 'Alphabet') {
        result = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        if (!isAscending) {
          result = -result;
        }
      }
      return isAscending ? result : -result;
    });

    return list;
  }

  /// Installed apps grouped by category (non-empty categories only, items sorted A-Z inside each category).
  List<AppCategoryGroup<FlatpakApp>> get groupedInstalledApps {
    return _groupAppsByCategory<FlatpakApp>(
      filteredApps,
      getCategories: (app) => app.categories,
      getName: (app) => app.name,
      getId: (app) => app.uniqueId,
    );
  }

  List<FlatpakApp> get filteredUpdates {
    List<FlatpakApp> list = flatpakUpdates.where((app) {
      final matchesSearch =
          searchQuery.isEmpty ||
          app.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
          app.application.toLowerCase().contains(searchQuery.toLowerCase()) ||
          app.description.toLowerCase().contains(searchQuery.toLowerCase()) ||
          app.keywords.any((keyword) => keyword.toLowerCase().contains(searchQuery.toLowerCase())) ||
          app.categories.any((category) => category.toLowerCase().contains(searchQuery.toLowerCase()));

      bool matchesCategory = false;
      if (selectedCategory == 'All') {
        matchesCategory = !app.categories.contains('Uncategorized');
      } else if (selectedCategory == 'All (show uncategorized)') {
        matchesCategory = true;
      } else {
        matchesCategory = app.categories.contains(selectedCategory);
      }
      return matchesSearch && matchesCategory;
    }).toList();

    return list;
  }

  List<FlatpakRemoteApp> get filteredRemoteApps {
    List<FlatpakRemoteApp> list = remoteApps.where((app) {
      final matchesSearch =
          searchQuery.isEmpty ||
          app.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
          app.flatpakAppId.toLowerCase().contains(searchQuery.toLowerCase()) ||
          app.summary.toLowerCase().contains(searchQuery.toLowerCase());

      bool matchesCategory = false;
      if (selectedCategory == 'All') {
        matchesCategory = true;
      } else if (selectedCategory == 'All (show uncategorized)') {
        matchesCategory = true;
      } else {
        matchesCategory = app.categories.contains(selectedCategory);
      }
      return matchesSearch && matchesCategory;
    }).toList();

    list.sort((a, b) {
      int result;
      switch (sortBy) {
        case 'Date':
          result = (a.currentReleaseDate ?? DateTime(0)).compareTo(b.currentReleaseDate ?? DateTime(0));
          break;
        case 'Size':
          result = _compareSizes(a.size ?? '', b.size ?? '');
          break;
        case 'Alphabet':
        default:
          result = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      }
      if (result == 0 && sortBy != 'Alphabet') {
        result = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        if (!isAscending) {
          result = -result;
        }
      }
      return isAscending ? result : -result;
    });

    return list;
  }

  /// Remote apps grouped by category (non-empty categories only, items sorted A-Z inside each category).
  List<AppCategoryGroup<FlatpakRemoteApp>> get groupedRemoteApps {
    return _groupAppsByCategory<FlatpakRemoteApp>(
      filteredRemoteApps,
      getCategories: (app) => app.categories,
      getName: (app) => app.name,
      getId: (app) => app.flatpakAppId,
    );
  }

  List<AppCategoryGroup<T>> _groupAppsByCategory<T>(
    List<T> apps, {
    required List<String> Function(T) getCategories,
    required String Function(T) getName,
    required String Function(T) getId,
  }) {
    final Map<String, List<T>> grouped = {};
    for (final app in apps) {
      final categories = getCategories(app).map((c) => c.trim()).where((c) => c.isNotEmpty).toSet();
      if (categories.isEmpty) {
        grouped.putIfAbsent('Uncategorized', () => <T>[]).add(app);
      } else {
        for (final category in categories) {
          grouped.putIfAbsent(category, () => <T>[]).add(app);
        }
      }
    }

    final namedCategories = grouped.keys.where((c) => c != 'Uncategorized').toList()
      ..sort((a, b) {
        final cmp = a.toLowerCase().compareTo(b.toLowerCase());
        return isAscending ? cmp : -cmp;
      });

    final orderedCategories = [
      ...namedCategories,
      if (grouped.containsKey('Uncategorized')) 'Uncategorized',
    ];

    return orderedCategories.map((category) {
      final categoryApps = grouped[category]!
        ..sort((a, b) {
          final nameCmp = getName(a).toLowerCase().compareTo(getName(b).toLowerCase());
          if (nameCmp != 0) return nameCmp;
          return getId(a).compareTo(getId(b));
        });
      return AppCategoryGroup<T>(category: category, apps: categoryApps);
    }).toList();
  }

  // Helper to parse "10.5 MB" or "1.2 GB" for sorting
  int _compareSizes(String sizeA, String sizeB) {
    double toMb(String sizeStr) {
      if (sizeStr.trim().isEmpty) return 0.0;
      String normalizedStr = sizeStr.replaceAll(',', '.');
      final match = RegExp(r'([\d.]+)\s*([a-zA-Z]+)?').firstMatch(normalizedStr);
      if (match == null) return 0.0;
      double val = double.tryParse(match.group(1) ?? '0') ?? 0.0;
      String unit = (match.group(2) ?? '').toUpperCase();
      if (unit.contains('G')) return val * 1024.0;
      if (unit.contains('K')) return val / 1024.0;
      if (unit == 'B' || unit == 'BYTES') return val / (1024.0 * 1024.0);
      return val;
    }

    return toMb(sizeA).compareTo(toMb(sizeB));
  }

  /// Returns the cached Flathub details for the currently selected app, if available.
  Map<String, dynamic>? get selectedAppFlathubDetails {
    return selectedAppId != null ? _flathubDetailsCache[selectedAppId] : null;
  }

  /// Returns the latest release information (version, notes, date) from Flathub.
  Map<String, dynamic>? get selectedAppLatestRelease {
    final details = selectedAppFlathubDetails;
    if (details == null || details['releases'] == null) return null;

    // {
    //   "version": "1.2.3",
    //   "timestamp": 1699315200,
    //   "description": "<p>Fixed a bug in the rendering engine.</p><ul><li>New feature A</li></ul>",
    //   "url": "https://example.com/release-notes"
    // }
    final releases = details['releases'] as List;
    if (releases.isEmpty) return null;
    return releases.first as Map<String, dynamic>;
  }

  // --- Remote Repository Management ---

  Future<List<FlatpakRemoteInfo>> listRemotes() => _flatpakService.listRemotes();

  Future<String?> addRemote({
    required String name,
    required String url,
    required bool isSystem,
  }) async {
    final error = await _flatpakService.addRemote(name: name, url: url, isSystem: isSystem);
    if (error == null) {
      log('Added Flatpak remote "$name" (${isSystem ? 'system' : 'user'}).');
      await checkFlathubRemotes();
    }
    return error;
  }

  Future<String?> setRemoteEnabled({
    required String name,
    required bool isSystem,
    required bool enabled,
  }) async {
    final error = await _flatpakService.setRemoteEnabled(name: name, isSystem: isSystem, enabled: enabled);
    if (error == null) {
      log('${enabled ? 'Enabled' : 'Disabled'} Flatpak remote "$name" (${isSystem ? 'system' : 'user'}).');
      await checkFlathubRemotes();
    }
    return error;
  }

  Future<String?> removeRemote({
    required String name,
    required bool isSystem,
  }) async {
    final error = await _flatpakService.removeRemote(name: name, isSystem: isSystem);
    if (error == null) {
      log('Removed Flatpak remote "$name" (${isSystem ? 'system' : 'user'}).');
      await checkFlathubRemotes();
    }
    return error;
  }

  // --- Backup & Restore Installed App List ---

  /// Builds a portable JSON backup map of installed Flatpak applications.
  Map<String, dynamic> exportInstalledAppsBackup() {
    final sorted = List<FlatpakApp>.from(flatpakInstalledApps)
      ..sort((a, b) => a.application.toLowerCase().compareTo(b.application.toLowerCase()));
    return {
      'version': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'apps': sorted
          .map(
            (app) => {
              'id': app.application,
              'name': app.name,
              'installation': app.installation.toLowerCase().startsWith('system') ? 'system' : 'user',
            },
          )
          .toList(),
    };
  }

  /// Queues installations for apps listed in a backup JSON payload that are not yet installed.
  /// Returns counts of queued, already-installed, and invalid entries.
  ({int queued, int skipped, int invalid}) restoreInstalledAppsFromBackup(Map<String, dynamic> data) {
    final rawApps = data['apps'];
    if (rawApps is! List) {
      throw const FormatException('Backup JSON must contain an "apps" array.');
    }
    final installedIds = flatpakInstalledApps.map((a) => a.application.trim().toLowerCase()).toSet();
    final seenInPayload = <String>{};
    int queued = 0;
    int skipped = 0;
    int invalid = 0;

    for (final entry in rawApps) {
      if (entry is! Map) {
        invalid++;
        continue;
      }
      final appId = (entry['id'] ?? entry['application'])?.toString().trim() ?? '';
      if (appId.isEmpty) {
        invalid++;
        continue;
      }
      final key = appId.toLowerCase();
      if (installedIds.contains(key) || !seenInPayload.add(key)) {
        skipped++;
        continue;
      }
      final rawName = entry['name']?.toString().trim();
      final name = (rawName != null && rawName.isNotEmpty) ? rawName : appId;
      final scopeRaw = entry['installation']?.toString().trim().toLowerCase() ?? '';
      final isSystem = scopeRaw == 'system'
          ? true
          : (scopeRaw == 'user' ? false : settings.defaultInstallScope == 'system');
      installApp(name, appId, isSystem);
      queued++;
    }

    log('Restore backup: queued $queued, skipped $skipped already installed, $invalid invalid.');
    return (queued: queued, skipped: skipped, invalid: invalid);
  }
}
