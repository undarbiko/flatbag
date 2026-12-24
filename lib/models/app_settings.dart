import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'app_color_theme.dart';
import 'app_style_theme.dart';

/// Visual shape options for the custom scrollbar drag handle.
enum ScrollbarHandleStyle { pill, rounded, square, beveled, classicGrip }

/// Behavior options when clicking the empty track above or below the scrollbar handle.
enum ScrollbarTrackClickBehavior { page, jump }

/// Immutable runtime configuration for [AppScrollbar].
class AppScrollbarConfig {
  static const double minWidth = 8.0;
  static const double maxWidth = 24.0;
  static const double defaultWidth = 16.0;

  final bool showArrows;
  final double width;
  final ScrollbarHandleStyle handleStyle;
  final ScrollbarTrackClickBehavior trackClickBehavior;

  const AppScrollbarConfig({
    this.showArrows = true,
    this.width = defaultWidth,
    this.handleStyle = ScrollbarHandleStyle.pill,
    this.trackClickBehavior = ScrollbarTrackClickBehavior.page,
  });

  factory AppScrollbarConfig.fromSettings(AppSettings settings) {
    return AppScrollbarConfig(
      showArrows: settings.scrollbarShowArrows,
      width: settings.scrollbarWidth.clamp(minWidth, maxWidth).toDouble(),
      handleStyle: parseHandleStyle(settings.scrollbarHandleStyle),
      trackClickBehavior: parseTrackClickBehavior(settings.scrollbarTrackClickBehavior),
    );
  }

  static ScrollbarHandleStyle parseHandleStyle(String value) {
    switch (value) {
      case 'rounded':
        return ScrollbarHandleStyle.rounded;
      case 'square':
        return ScrollbarHandleStyle.square;
      case 'beveled':
        return ScrollbarHandleStyle.beveled;
      case 'classicGrip':
        return ScrollbarHandleStyle.classicGrip;
      case 'pill':
      default:
        return ScrollbarHandleStyle.pill;
    }
  }

  static ScrollbarTrackClickBehavior parseTrackClickBehavior(String value) {
    switch (value) {
      case 'jump':
        return ScrollbarTrackClickBehavior.jump;
      case 'page':
      default:
        return ScrollbarTrackClickBehavior.page;
    }
  }

  AppScrollbarConfig copyWith({
    bool? showArrows,
    double? width,
    ScrollbarHandleStyle? handleStyle,
    ScrollbarTrackClickBehavior? trackClickBehavior,
  }) {
    return AppScrollbarConfig(
      showArrows: showArrows ?? this.showArrows,
      width: (width ?? this.width).clamp(minWidth, maxWidth).toDouble(),
      handleStyle: handleStyle ?? this.handleStyle,
      trackClickBehavior: trackClickBehavior ?? this.trackClickBehavior,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppScrollbarConfig &&
        other.showArrows == showArrows &&
        other.width == width &&
        other.handleStyle == handleStyle &&
        other.trackClickBehavior == trackClickBehavior;
  }

  @override
  int get hashCode => Object.hash(showArrows, width, handleStyle, trackClickBehavior);
}

/// Defines global theme state variables and utility methods.
class AppTheme {
  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.system);
  static final ValueNotifier<Locale?> locale = ValueNotifier(null);
  static final ValueNotifier<Color> seedColor = ValueNotifier(const Color(0xFF9BA2FF));

  static Locale? parseLocale(String code) {
    final normalized = AppSettings.normalizeLanguage(code);
    if (normalized == 'system') return null;
    return Locale(normalized);
  }
  static final ValueNotifier<AppColorTheme?> customTheme = ValueNotifier(null);
  static final ValueNotifier<AppStyleTheme> styleTheme = ValueNotifier(BuiltInStyleThemes.defaultStyle);
  static final ValueNotifier<double> textScale = ValueNotifier(1.0);
  static final ValueNotifier<AppScrollbarConfig> scrollbarConfig = ValueNotifier(const AppScrollbarConfig());

  static ThemeMode parseThemeMode(String mode) {
    if (mode == SystemThemeIds.light) return ThemeMode.light;
    if (mode == SystemThemeIds.dark) return ThemeMode.dark;
    return ThemeMode.system;
  }

  /// Resolves [themeId] against built-in system modes, built-in presets, and [customThemes]
  /// and updates global [themeMode] and [customTheme] notifiers.
  static void applyThemeSelection({
    required String themeId,
    required List<AppColorTheme> customThemes,
  }) {
    if (SystemThemeIds.isSystemTheme(themeId)) {
      customTheme.value = null;
      themeMode.value = parseThemeMode(themeId);
      return;
    }

    final preset = BuiltInColorThemes.findById(themeId);
    if (preset != null) {
      customTheme.value = preset;
      themeMode.value = preset.effectiveBrightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light;
      return;
    }

    for (final custom in customThemes) {
      if (custom.id == themeId) {
        customTheme.value = custom;
        themeMode.value = custom.effectiveBrightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light;
        return;
      }
    }

    customTheme.value = null;
    themeMode.value = ThemeMode.system;
  }

  /// Resolves [styleId] against built-in style presets and [customStyleThemes]
  /// and updates the global [styleTheme] notifier.
  static void applyStyleSelection({
    required String styleId,
    required List<AppStyleTheme> customStyleThemes,
  }) {
    final builtIn = BuiltInStyleThemes.findById(styleId);
    if (builtIn != null) {
      styleTheme.value = builtIn;
      return;
    }

    for (final custom in customStyleThemes) {
      if (custom.id == styleId) {
        styleTheme.value = custom;
        return;
      }
    }

    styleTheme.value = BuiltInStyleThemes.defaultStyle;
  }
}

/// A data model representing the user's saved application settings.
class AppSettings {
  static const int minIconViewColumns = 1;
  static const int maxIconViewColumns = 20;
  static const int defaultIconViewColumns = 6;
  static const int minGridViewColumns = 1;
  static const int maxGridViewColumns = 12;
  static const int defaultGridViewColumns = 3;
  static const String defaultAiSearchProvider = 'google';
  static const String defaultAiSearchCustomUrl = '';
  static const String defaultAiSearchPromptTemplate =
      'Are you familiar with the Linux Flatpak application "{name}" ({appId})? '
      'What should I know before using it, and what are its main pros and cons?';
  static const Set<String> validAiSearchProviders = {
    'google',
    'bing',
    'perplexity',
    'chatgpt',
    'claude',
    'custom',
  };

  static String normalizeAiSearchProvider(String? value) {
    if (value != null && validAiSearchProviders.contains(value)) {
      return value;
    }
    return defaultAiSearchProvider;
  }

  static const Set<String> validLanguages = {
    'system',
    'en',
    'he',
    'ar',
    'ru',
    'uk',
    'it',
    'es',
    'de',
    'fr',
    'pt',
    'ja',
    'zh',
  };

  static String normalizeLanguage(String? value) {
    if (value != null && validLanguages.contains(value)) {
      return value;
    }
    return 'system';
  }

  bool persistWindowSize;
  bool autoCheckUpdates;
  bool offlineMode;
  String language;
  bool doubleClickMainAction;
  bool animateScrollToSelected;
  String defaultInstallScope;
  String themeMode;
  String styleTheme;
  bool applyLinkedColorTheme;
  int accentColor;
  double textScale;
  bool scrollbarShowArrows;
  double scrollbarWidth;
  String scrollbarHandleStyle;
  String scrollbarTrackClickBehavior;
  int defaultInstalledAppsView;
  int defaultRemoteAppsView;
  int lastInstalledAppsView;
  int lastRemoteAppsView;
  bool iconViewShowCategory;
  bool iconViewShowVersion;
  bool iconViewFixedColumnsEnabled;
  int iconViewFixedColumns;
  bool gridViewShowCategory;
  bool gridViewShowVersion;
  bool gridViewShowAppId;
  bool gridViewShowSize;
  bool gridViewShowDate;
  bool gridViewFixedColumnsEnabled;
  int gridViewFixedColumns;
  bool listViewShowCategory;
  bool listViewShowVersion;
  bool listViewShowAppId;
  bool listViewShowSize;
  bool listViewShowDate;
  static const Set<String> validSortFields = {'Alphabet', 'Date', 'Size', 'Category'};

  static String normalizeSortBy(String? value) {
    if (value != null && validSortFields.contains(value)) {
      return value;
    }
    return 'Alphabet';
  }

  bool listViewShowDescription;
  String installedSortBy;
  bool installedSortAscending;
  String remoteSortBy;
  bool remoteSortAscending;
  bool showWebSearch;
  String aiSearchProvider;
  String aiSearchCustomUrl;
  String aiSearchPromptTemplate;
  double? windowWidth;
  double? windowHeight;
  double? sidebarWidth;

  AppSettings({
    this.persistWindowSize = true,
    this.autoCheckUpdates = true,
    this.offlineMode = false,
    this.language = 'system',
    this.doubleClickMainAction = true,
    this.animateScrollToSelected = false,
    this.defaultInstallScope = 'ask',
    this.themeMode = 'system',
    this.styleTheme = BuiltInStyleThemes.defaultId,
    this.applyLinkedColorTheme = true,
    this.accentColor = 0xFF9BA2FF,
    this.textScale = 1.0,
    this.scrollbarShowArrows = true,
    this.scrollbarWidth = AppScrollbarConfig.defaultWidth,
    this.scrollbarHandleStyle = 'pill',
    this.scrollbarTrackClickBehavior = 'page',
    this.defaultInstalledAppsView = 1,
    this.defaultRemoteAppsView = 1,
    this.lastInstalledAppsView = 1,
    this.lastRemoteAppsView = 1,
    this.iconViewShowCategory = true,
    this.iconViewShowVersion = true,
    this.iconViewFixedColumnsEnabled = false,
    this.iconViewFixedColumns = defaultIconViewColumns,
    this.gridViewShowCategory = true,
    this.gridViewShowVersion = true,
    this.gridViewShowAppId = true,
    this.gridViewShowSize = true,
    this.gridViewShowDate = true,
    this.gridViewFixedColumnsEnabled = false,
    this.gridViewFixedColumns = defaultGridViewColumns,
    this.listViewShowCategory = true,
    this.listViewShowVersion = true,
    this.listViewShowAppId = true,
    this.listViewShowSize = true,
    this.listViewShowDate = true,
    this.listViewShowDescription = true,
    this.installedSortBy = 'Alphabet',
    this.installedSortAscending = true,
    this.remoteSortBy = 'Alphabet',
    this.remoteSortAscending = true,
    this.showWebSearch = true,
    this.aiSearchProvider = defaultAiSearchProvider,
    this.aiSearchCustomUrl = defaultAiSearchCustomUrl,
    this.aiSearchPromptTemplate = defaultAiSearchPromptTemplate,
    this.windowWidth,
    this.windowHeight,
    this.sidebarWidth,
  });

  Map<String, dynamic> toJson() => {
    'persistWindowSize': persistWindowSize,
    'autoCheckUpdates': autoCheckUpdates,
    'offlineMode': offlineMode,
    'language': language,
    'doubleClickMainAction': doubleClickMainAction,
    'animateScrollToSelected': animateScrollToSelected,
    'defaultInstallScope': defaultInstallScope,
    'themeMode': themeMode,
    'styleTheme': styleTheme,
    'applyLinkedColorTheme': applyLinkedColorTheme,
    'accentColor': accentColor,
    'textScale': textScale,
    'scrollbarShowArrows': scrollbarShowArrows,
    'scrollbarWidth': scrollbarWidth,
    'scrollbarHandleStyle': scrollbarHandleStyle,
    'scrollbarTrackClickBehavior': scrollbarTrackClickBehavior,
    'defaultInstalledAppsView': defaultInstalledAppsView,
    'defaultRemoteAppsView': defaultRemoteAppsView,
    'lastInstalledAppsView': lastInstalledAppsView,
    'lastRemoteAppsView': lastRemoteAppsView,
    'iconViewShowCategory': iconViewShowCategory,
    'iconViewShowVersion': iconViewShowVersion,
    'iconViewFixedColumnsEnabled': iconViewFixedColumnsEnabled,
    'iconViewFixedColumns': iconViewFixedColumns,
    'gridViewShowCategory': gridViewShowCategory,
    'gridViewShowVersion': gridViewShowVersion,
    'gridViewShowAppId': gridViewShowAppId,
    'gridViewShowSize': gridViewShowSize,
    'gridViewShowDate': gridViewShowDate,
    'gridViewFixedColumnsEnabled': gridViewFixedColumnsEnabled,
    'gridViewFixedColumns': gridViewFixedColumns,
    'listViewShowCategory': listViewShowCategory,
    'listViewShowVersion': listViewShowVersion,
    'listViewShowAppId': listViewShowAppId,
    'listViewShowSize': listViewShowSize,
    'listViewShowDate': listViewShowDate,
    'listViewShowDescription': listViewShowDescription,
    'installedSortBy': installedSortBy,
    'installedSortAscending': installedSortAscending,
    'remoteSortBy': remoteSortBy,
    'remoteSortAscending': remoteSortAscending,
    'showWebSearch': showWebSearch,
    'aiSearchProvider': aiSearchProvider,
    'aiSearchCustomUrl': aiSearchCustomUrl,
    'aiSearchPromptTemplate': aiSearchPromptTemplate,
    'windowWidth': windowWidth,
    'windowHeight': windowHeight,
    'sidebarWidth': sidebarWidth,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      persistWindowSize: json['persistWindowSize'] ?? true,
      autoCheckUpdates: json['autoCheckUpdates'] ?? true,
      offlineMode: json['offlineMode'] ?? false,
      language: normalizeLanguage(json['language']?.toString()),
      doubleClickMainAction: json['doubleClickMainAction'] ?? true,
      animateScrollToSelected: json['animateScrollToSelected'] ?? false,
      defaultInstallScope: json['defaultInstallScope'] ?? 'ask',
      themeMode: json['themeMode'] ?? 'system',
      styleTheme: (json['styleTheme']?.toString().trim().isNotEmpty ?? false)
          ? json['styleTheme'].toString().trim()
          : BuiltInStyleThemes.defaultId,
      applyLinkedColorTheme: json['applyLinkedColorTheme'] ?? true,
      accentColor: json['accentColor'] ?? 0xFF9BA2FF,
      textScale: (json['textScale'] ?? 1.0).toDouble(),
      scrollbarShowArrows: json['scrollbarShowArrows'] ?? true,
      scrollbarWidth: ((json['scrollbarWidth'] ?? AppScrollbarConfig.defaultWidth) as num)
          .toDouble()
          .clamp(AppScrollbarConfig.minWidth, AppScrollbarConfig.maxWidth)
          .toDouble(),
      scrollbarHandleStyle: AppScrollbarConfig.parseHandleStyle(json['scrollbarHandleStyle']?.toString() ?? 'pill').name,
      scrollbarTrackClickBehavior: AppScrollbarConfig.parseTrackClickBehavior(json['scrollbarTrackClickBehavior']?.toString() ?? 'page').name,
      defaultInstalledAppsView: json['defaultInstalledAppsView'] ?? 1,
      defaultRemoteAppsView: json['defaultRemoteAppsView'] ?? 1,
      lastInstalledAppsView: json['lastInstalledAppsView'] ?? 1,
      lastRemoteAppsView: json['lastRemoteAppsView'] ?? 1,
      iconViewShowCategory: json['iconViewShowCategory'] ?? true,
      iconViewShowVersion: json['iconViewShowVersion'] ?? true,
      iconViewFixedColumnsEnabled: json['iconViewFixedColumnsEnabled'] ?? false,
      iconViewFixedColumns: ((json['iconViewFixedColumns'] ?? defaultIconViewColumns) as num)
          .round()
          .clamp(minIconViewColumns, maxIconViewColumns),
      gridViewShowCategory: json['gridViewShowCategory'] ?? true,
      gridViewShowVersion: json['gridViewShowVersion'] ?? true,
      gridViewShowAppId: json['gridViewShowAppId'] ?? true,
      gridViewShowSize: json['gridViewShowSize'] ?? true,
      gridViewShowDate: json['gridViewShowDate'] ?? true,
      gridViewFixedColumnsEnabled: json['gridViewFixedColumnsEnabled'] ?? false,
      gridViewFixedColumns: ((json['gridViewFixedColumns'] ?? defaultGridViewColumns) as num)
          .round()
          .clamp(minGridViewColumns, maxGridViewColumns),
      listViewShowCategory: json['listViewShowCategory'] ?? true,
      listViewShowVersion: json['listViewShowVersion'] ?? true,
      listViewShowAppId: json['listViewShowAppId'] ?? true,
      listViewShowSize: json['listViewShowSize'] ?? true,
      listViewShowDate: json['listViewShowDate'] ?? true,
      listViewShowDescription: json['listViewShowDescription'] ?? true,
      installedSortBy: normalizeSortBy(json['installedSortBy']?.toString()),
      installedSortAscending: json['installedSortAscending'] ?? true,
      remoteSortBy: normalizeSortBy(json['remoteSortBy']?.toString()),
      remoteSortAscending: json['remoteSortAscending'] ?? true,
      showWebSearch: json['showWebSearch'] ?? true,
      aiSearchProvider: normalizeAiSearchProvider(json['aiSearchProvider']?.toString()),
      aiSearchCustomUrl: json['aiSearchCustomUrl']?.toString() ?? defaultAiSearchCustomUrl,
      aiSearchPromptTemplate: json['aiSearchPromptTemplate']?.toString() ?? defaultAiSearchPromptTemplate,
      windowWidth: json['windowWidth']?.toDouble(),
      windowHeight: json['windowHeight']?.toDouble(),
      sidebarWidth: json['sidebarWidth']?.toDouble(),
    );
  }

  static Future<File> _getConfigFile() async {
    String dir;
    if (Platform.isWindows) {
      dir = Platform.environment['LOCALAPPDATA'] ?? '.';
      dir = '$dir\\flatbag';
    } else {
      String? home = Platform.environment['HOME'];
      String? xdgConfig = Platform.environment['XDG_CONFIG_HOME'];
      if (xdgConfig != null && xdgConfig.isNotEmpty) {
        dir = '$xdgConfig/flatbag';
      } else if (home != null) {
        dir = '$home/.config/flatbag';
      } else {
        dir = Directory.systemTemp.path;
      }
    }
    final d = Directory(dir);
    if (!await d.exists()) {
      await d.create(recursive: true);
    }
    return File('$dir/settings.json');
  }

  /// Loads the settings from the local JSON configuration file.
  /// Returns a default instance if the file does not exist or fails to parse.
  static Future<AppSettings> load() async {
    try {
      final file = await _getConfigFile();
      if (await file.exists()) {
        final content = await file.readAsString();
        return AppSettings.fromJson(json.decode(content));
      }
    } catch (_) {}
    return AppSettings();
  }

  /// Saves the current settings to the local JSON configuration file.
  Future<void> save() async {
    try {
      final file = await _getConfigFile();
      await file.writeAsString(json.encode(toJson()));
    } catch (_) {}
  }
}
