import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'theme_surface_spec.dart';

/// Identifies the built-in system theme modes that use [ColorScheme.fromSeed] + Accent Color.
class SystemThemeIds {
  static const String system = 'system';
  static const String light = 'light';
  static const String dark = 'dark';

  static const Set<String> all = {system, light, dark};

  static bool isSystemTheme(String id) => all.contains(id);
}

/// Complete exact-color definition for a FlatBag preset or user-created custom interface theme.
/// Every color slot is applied verbatim without Material 3 tonal shifting or brightness mutation.
class AppColorTheme {
  final String id;
  final String name;
  final bool isBuiltIn;
  final bool isDarkGroup;

  // Window Frame & Bars
  final int titleBarBackground;
  final int titleBarEndBackground;
  final int actionBarBackground;
  final int windowBorderColor;
  final int bevelHighlightColor;
  final int bevelShadowColor;
  final int windowMinimizeBackground;
  final int windowMinimizeIcon;
  final int windowMinimizeHover;
  final int windowMaximizeBackground;
  final int windowMaximizeIcon;
  final int windowMaximizeHover;
  final int windowCloseBackground;
  final int windowCloseIcon;
  final int windowCloseHover;
  final int statusBarBackground;

  // Surfaces & Backgrounds
  final int pageBackground;
  final int cardBackground;
  final int fieldBackground;

  // Text & Borders
  final int primaryText;
  final int secondaryText;
  final int titleBarText;
  final int actionBarTitleText;
  final int actionBarSubtitleText;
  final int statusBarText;
  final int itemTitleText;
  final int itemDescriptionText;
  final int itemMetaText;
  final int disabledText;
  final int outlineColor;

  // Selection, Scrollbar & Accents
  final int accentColor;
  final int selectedItemBackground;
  final int selectedItemText;
  final int selectedItemSecondaryText;
  final int installedItemTint;
  final int scrollbarThumb;

  // Buttons
  final int buttonNormal;
  final int buttonHover;
  final int buttonPressed;
  final int buttonToggled;
  final int buttonText;

  // Semantic Action Buttons
  final int actionExecuteColor;
  final int actionInfoColor;
  final int actionDangerColor;

  /// Sparse per-region color overrides (3 surface + 4 border + auxiliary + text/subText).
  /// Missing regions or null fields inherit automatically from the base palette above.
  final Map<ThemeRegionId, RegionColorPalette> regionOverrides;

  const AppColorTheme({
    required this.id,
    required this.name,
    this.isBuiltIn = false,
    this.isDarkGroup = false,
    required this.titleBarBackground,
    int? titleBarEndBackground,
    required this.actionBarBackground,
    required this.windowBorderColor,
    int? bevelHighlightColor,
    int? bevelShadowColor,
    required this.windowMinimizeBackground,
    required this.windowMinimizeIcon,
    required this.windowMinimizeHover,
    required this.windowMaximizeBackground,
    required this.windowMaximizeIcon,
    required this.windowMaximizeHover,
    required this.windowCloseBackground,
    required this.windowCloseIcon,
    required this.windowCloseHover,
    required this.pageBackground,
    required this.cardBackground,
    required this.fieldBackground,
    required this.statusBarBackground,
    required this.primaryText,
    required this.secondaryText,
    int? titleBarText,
    int? actionBarTitleText,
    int? actionBarSubtitleText,
    int? statusBarText,
    int? itemTitleText,
    int? itemDescriptionText,
    int? itemMetaText,
    int? disabledText,
    required this.outlineColor,
    required this.accentColor,
    required this.selectedItemBackground,
    required this.selectedItemText,
    int? selectedItemSecondaryText,
    required this.installedItemTint,
    required this.scrollbarThumb,
    required this.buttonNormal,
    required this.buttonHover,
    required this.buttonPressed,
    required this.buttonToggled,
    required this.buttonText,
    required this.actionExecuteColor,
    required this.actionInfoColor,
    required this.actionDangerColor,
    this.regionOverrides = const {},
  }) : titleBarEndBackground = titleBarEndBackground ?? titleBarBackground,
       bevelHighlightColor = bevelHighlightColor ?? (isDarkGroup ? 0xFF5A6270 : 0xFFFFFFFF),
       bevelShadowColor = bevelShadowColor ?? (isDarkGroup ? 0xFF101318 : 0xFF808080),
       titleBarText = titleBarText ?? primaryText,
       actionBarTitleText = actionBarTitleText ?? primaryText,
       actionBarSubtitleText = actionBarSubtitleText ?? secondaryText,
       statusBarText = statusBarText ?? primaryText,
       itemTitleText = itemTitleText ?? primaryText,
       itemDescriptionText = itemDescriptionText ?? primaryText,
       itemMetaText = itemMetaText ?? secondaryText,
       disabledText = disabledText ?? secondaryText,
       selectedItemSecondaryText = selectedItemSecondaryText ?? selectedItemText;

  Brightness get effectiveBrightness =>
      Color(pageBackground).computeLuminance() < 0.5 ? Brightness.dark : Brightness.light;

  AppColorTheme copyWith({
    String? id,
    String? name,
    bool? isBuiltIn,
    bool? isDarkGroup,
    int? titleBarBackground,
    int? titleBarEndBackground,
    int? actionBarBackground,
    int? windowBorderColor,
    int? bevelHighlightColor,
    int? bevelShadowColor,
    int? windowMinimizeBackground,
    int? windowMinimizeIcon,
    int? windowMinimizeHover,
    int? windowMaximizeBackground,
    int? windowMaximizeIcon,
    int? windowMaximizeHover,
    int? windowCloseBackground,
    int? windowCloseIcon,
    int? windowCloseHover,
    int? pageBackground,
    int? cardBackground,
    int? fieldBackground,
    int? statusBarBackground,
    int? primaryText,
    int? secondaryText,
    int? titleBarText,
    int? actionBarTitleText,
    int? actionBarSubtitleText,
    int? statusBarText,
    int? itemTitleText,
    int? itemDescriptionText,
    int? itemMetaText,
    int? disabledText,
    int? outlineColor,
    int? accentColor,
    int? selectedItemBackground,
    int? selectedItemText,
    int? selectedItemSecondaryText,
    int? installedItemTint,
    int? scrollbarThumb,
    int? buttonNormal,
    int? buttonHover,
    int? buttonPressed,
    int? buttonToggled,
    int? buttonText,
    int? actionExecuteColor,
    int? actionInfoColor,
    int? actionDangerColor,
    Map<ThemeRegionId, RegionColorPalette>? regionOverrides,
  }) {
    return AppColorTheme(
      id: id ?? this.id,
      name: name ?? this.name,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      isDarkGroup: isDarkGroup ?? this.isDarkGroup,
      titleBarBackground: titleBarBackground ?? this.titleBarBackground,
      titleBarEndBackground: titleBarEndBackground ?? this.titleBarEndBackground,
      actionBarBackground: actionBarBackground ?? this.actionBarBackground,
      windowBorderColor: windowBorderColor ?? this.windowBorderColor,
      bevelHighlightColor: bevelHighlightColor ?? this.bevelHighlightColor,
      bevelShadowColor: bevelShadowColor ?? this.bevelShadowColor,
      windowMinimizeBackground: windowMinimizeBackground ?? this.windowMinimizeBackground,
      windowMinimizeIcon: windowMinimizeIcon ?? this.windowMinimizeIcon,
      windowMinimizeHover: windowMinimizeHover ?? this.windowMinimizeHover,
      windowMaximizeBackground: windowMaximizeBackground ?? this.windowMaximizeBackground,
      windowMaximizeIcon: windowMaximizeIcon ?? this.windowMaximizeIcon,
      windowMaximizeHover: windowMaximizeHover ?? this.windowMaximizeHover,
      windowCloseBackground: windowCloseBackground ?? this.windowCloseBackground,
      windowCloseIcon: windowCloseIcon ?? this.windowCloseIcon,
      windowCloseHover: windowCloseHover ?? this.windowCloseHover,
      pageBackground: pageBackground ?? this.pageBackground,
      cardBackground: cardBackground ?? this.cardBackground,
      fieldBackground: fieldBackground ?? this.fieldBackground,
      statusBarBackground: statusBarBackground ?? this.statusBarBackground,
      primaryText: primaryText ?? this.primaryText,
      secondaryText: secondaryText ?? this.secondaryText,
      titleBarText: titleBarText ?? this.titleBarText,
      actionBarTitleText: actionBarTitleText ?? this.actionBarTitleText,
      actionBarSubtitleText: actionBarSubtitleText ?? this.actionBarSubtitleText,
      statusBarText: statusBarText ?? this.statusBarText,
      itemTitleText: itemTitleText ?? this.itemTitleText,
      itemDescriptionText: itemDescriptionText ?? this.itemDescriptionText,
      itemMetaText: itemMetaText ?? this.itemMetaText,
      disabledText: disabledText ?? this.disabledText,
      outlineColor: outlineColor ?? this.outlineColor,
      accentColor: accentColor ?? this.accentColor,
      selectedItemBackground: selectedItemBackground ?? this.selectedItemBackground,
      selectedItemText: selectedItemText ?? this.selectedItemText,
      selectedItemSecondaryText: selectedItemSecondaryText ?? this.selectedItemSecondaryText,
      installedItemTint: installedItemTint ?? this.installedItemTint,
      scrollbarThumb: scrollbarThumb ?? this.scrollbarThumb,
      buttonNormal: buttonNormal ?? this.buttonNormal,
      buttonHover: buttonHover ?? this.buttonHover,
      buttonPressed: buttonPressed ?? this.buttonPressed,
      buttonToggled: buttonToggled ?? this.buttonToggled,
      buttonText: buttonText ?? this.buttonText,
      actionExecuteColor: actionExecuteColor ?? this.actionExecuteColor,
      actionInfoColor: actionInfoColor ?? this.actionInfoColor,
      actionDangerColor: actionDangerColor ?? this.actionDangerColor,
      regionOverrides: regionOverrides ?? this.regionOverrides,
    );
  }

  /// Resolves concrete colors for [region] by layering any sparse [regionOverrides]
  /// over this color theme's base palette.
  ResolvedRegionColors resolveRegion(ThemeRegionId region) {
    return AppCustomThemeColors.fromTheme(this).resolveRegion(region);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'isDarkGroup': isDarkGroup,
    'titleBarBackground': titleBarBackground,
    'titleBarEndBackground': titleBarEndBackground,
    'actionBarBackground': actionBarBackground,
    'windowBorderColor': windowBorderColor,
    'bevelHighlightColor': bevelHighlightColor,
    'bevelShadowColor': bevelShadowColor,
    'windowMinimizeBackground': windowMinimizeBackground,
    'windowMinimizeIcon': windowMinimizeIcon,
    'windowMinimizeHover': windowMinimizeHover,
    'windowMaximizeBackground': windowMaximizeBackground,
    'windowMaximizeIcon': windowMaximizeIcon,
    'windowMaximizeHover': windowMaximizeHover,
    'windowCloseBackground': windowCloseBackground,
    'windowCloseIcon': windowCloseIcon,
    'windowCloseHover': windowCloseHover,
    'pageBackground': pageBackground,
    'cardBackground': cardBackground,
    'fieldBackground': fieldBackground,
    'statusBarBackground': statusBarBackground,
    'primaryText': primaryText,
    'secondaryText': secondaryText,
    'titleBarText': titleBarText,
    'actionBarTitleText': actionBarTitleText,
    'actionBarSubtitleText': actionBarSubtitleText,
    'statusBarText': statusBarText,
    'itemTitleText': itemTitleText,
    'itemDescriptionText': itemDescriptionText,
    'itemMetaText': itemMetaText,
    'disabledText': disabledText,
    'outlineColor': outlineColor,
    'accentColor': accentColor,
    'selectedItemBackground': selectedItemBackground,
    'selectedItemText': selectedItemText,
    'selectedItemSecondaryText': selectedItemSecondaryText,
    'installedItemTint': installedItemTint,
    'scrollbarThumb': scrollbarThumb,
    'buttonNormal': buttonNormal,
    'buttonHover': buttonHover,
    'buttonPressed': buttonPressed,
    'buttonToggled': buttonToggled,
    'buttonText': buttonText,
    'actionExecuteColor': actionExecuteColor,
    'actionInfoColor': actionInfoColor,
    'actionDangerColor': actionDangerColor,
    if (regionOverrides.isNotEmpty)
      'regionOverrides': {
        for (final entry in regionOverrides.entries)
          if (!entry.value.isEmpty) entry.key.name: entry.value.toJson(),
      },
  };

  factory AppColorTheme.fromJson(Map<String, dynamic> json) {
    final fallback = BuiltInColorThemes.lightPresets.first;
    int readColor(String key, int defaultValue) {
      final raw = json[key];
      if (raw is int) return raw;
      if (raw is num) return raw.toInt();
      return defaultValue;
    }

    final legacyPanel = json['panelBackground'];
    int readColorWithLegacy(String key, Object? legacyRaw, int defaultValue) {
      final raw = json[key] ?? legacyRaw;
      if (raw is int) return raw;
      if (raw is num) return raw.toInt();
      return defaultValue;
    }

    final legacyBtnBg = json['windowButtonBackground'] ?? legacyPanel;
    final legacyBtnIcon = json['windowButtonIcon'] ?? json['primaryText'];
    final legacyBtnHover = json['windowButtonHover'] ?? json['buttonHover'];

    final isDark = json['isDarkGroup'] == true;
    final resolvedTitleBarBg = readColorWithLegacy('titleBarBackground', legacyPanel, fallback.titleBarBackground);

    final parsedOverrides = <ThemeRegionId, RegionColorPalette>{};
    final rawOverrides = json['regionOverrides'];
    if (rawOverrides is Map) {
      for (final entry in rawOverrides.entries) {
        final regionId = ThemeRegionId.fromName(entry.key?.toString());
        if (regionId != null && entry.value is Map) {
          final palette = RegionColorPalette.fromJson(Map<String, dynamic>.from(entry.value as Map));
          if (!palette.isEmpty) {
            parsedOverrides[regionId] = palette;
          }
        }
      }
    }

    return AppColorTheme(
      id: (json['id']?.toString().trim().isNotEmpty ?? false)
          ? json['id'].toString().trim()
          : 'custom_${DateTime.now().microsecondsSinceEpoch}',
      name: (json['name']?.toString().trim().isNotEmpty ?? false) ? json['name'].toString().trim() : 'Custom Theme',
      isBuiltIn: false,
      isDarkGroup: isDark,
      titleBarBackground: resolvedTitleBarBg,
      titleBarEndBackground: readColor('titleBarEndBackground', resolvedTitleBarBg),
      actionBarBackground: readColorWithLegacy('actionBarBackground', legacyPanel, fallback.actionBarBackground),
      windowBorderColor: readColorWithLegacy('windowBorderColor', json['outlineColor'], fallback.windowBorderColor),
      bevelHighlightColor: readColor('bevelHighlightColor', isDark ? 0xFF5A6270 : 0xFFFFFFFF),
      bevelShadowColor: readColor('bevelShadowColor', isDark ? 0xFF101318 : 0xFF808080),
      windowMinimizeBackground: readColorWithLegacy('windowMinimizeBackground', legacyBtnBg, fallback.windowMinimizeBackground),
      windowMinimizeIcon: readColorWithLegacy('windowMinimizeIcon', legacyBtnIcon, fallback.windowMinimizeIcon),
      windowMinimizeHover: readColorWithLegacy('windowMinimizeHover', legacyBtnHover, fallback.windowMinimizeHover),
      windowMaximizeBackground: readColorWithLegacy('windowMaximizeBackground', legacyBtnBg, fallback.windowMaximizeBackground),
      windowMaximizeIcon: readColorWithLegacy('windowMaximizeIcon', legacyBtnIcon, fallback.windowMaximizeIcon),
      windowMaximizeHover: readColorWithLegacy('windowMaximizeHover', legacyBtnHover, fallback.windowMaximizeHover),
      windowCloseBackground: readColorWithLegacy('windowCloseBackground', legacyBtnBg, fallback.windowCloseBackground),
      windowCloseIcon: readColorWithLegacy('windowCloseIcon', legacyBtnIcon, fallback.windowCloseIcon),
      windowCloseHover: readColor('windowCloseHover', fallback.windowCloseHover),
      pageBackground: readColor('pageBackground', fallback.pageBackground),
      cardBackground: readColor('cardBackground', fallback.cardBackground),
      fieldBackground: readColor('fieldBackground', fallback.fieldBackground),
      statusBarBackground: readColor('statusBarBackground', fallback.statusBarBackground),
      primaryText: readColor('primaryText', fallback.primaryText),
      secondaryText: readColor('secondaryText', fallback.secondaryText),
      titleBarText: readColor('titleBarText', readColor('primaryText', fallback.primaryText)),
      actionBarTitleText: readColor('actionBarTitleText', readColor('primaryText', fallback.primaryText)),
      actionBarSubtitleText: readColor('actionBarSubtitleText', readColor('secondaryText', fallback.secondaryText)),
      statusBarText: readColor('statusBarText', readColor('primaryText', fallback.primaryText)),
      itemTitleText: readColor('itemTitleText', readColor('primaryText', fallback.primaryText)),
      itemDescriptionText: readColor('itemDescriptionText', readColor('primaryText', fallback.primaryText)),
      itemMetaText: readColor('itemMetaText', readColor('secondaryText', fallback.secondaryText)),
      disabledText: readColor('disabledText', readColor('secondaryText', fallback.secondaryText)),
      outlineColor: readColor('outlineColor', fallback.outlineColor),
      accentColor: readColor('accentColor', fallback.accentColor),
      selectedItemBackground: readColor('selectedItemBackground', fallback.selectedItemBackground),
      selectedItemText: readColor('selectedItemText', fallback.selectedItemText),
      selectedItemSecondaryText: readColor(
        'selectedItemSecondaryText',
        readColor('selectedItemText', fallback.selectedItemText),
      ),
      installedItemTint: readColor('installedItemTint', fallback.installedItemTint),
      scrollbarThumb: readColor('scrollbarThumb', fallback.scrollbarThumb),
      buttonNormal: readColor('buttonNormal', fallback.buttonNormal),
      buttonHover: readColor('buttonHover', fallback.buttonHover),
      buttonPressed: readColor('buttonPressed', fallback.buttonPressed),
      buttonToggled: readColor('buttonToggled', fallback.buttonToggled),
      buttonText: readColor('buttonText', fallback.buttonText),
      actionExecuteColor: readColor('actionExecuteColor', fallback.actionExecuteColor),
      actionInfoColor: readColor('actionInfoColor', fallback.actionInfoColor),
      actionDangerColor: readColor('actionDangerColor', fallback.actionDangerColor),
      regionOverrides: parsedOverrides,
    );
  }

  /// Creates an editable snapshot from a resolved Material [ThemeData] (used when copying
  /// the built-in Default, Light Mode, or Dark Mode themes).
  factory AppColorTheme.fromThemeData({
    required String id,
    required String name,
    required ThemeData themeData,
    required Color executeColor,
    required Color infoColor,
    required Color dangerColor,
    required Color installedTint,
  }) {
    final cs = themeData.colorScheme;
    final isDark = themeData.brightness == Brightness.dark;
    return AppColorTheme(
      id: id,
      name: name,
      isBuiltIn: false,
      isDarkGroup: isDark,
      titleBarBackground: cs.inversePrimary.toARGB32(),
      titleBarEndBackground: cs.inversePrimary.toARGB32(),
      actionBarBackground: cs.inversePrimary.toARGB32(),
      windowBorderColor: cs.outline.toARGB32(),
      bevelHighlightColor: isDark ? 0xFF5A6270 : 0xFFFFFFFF,
      bevelShadowColor: isDark ? 0xFF101318 : 0xFF808080,
      windowMinimizeBackground: cs.inversePrimary.toARGB32(),
      windowMinimizeIcon: cs.onSurface.toARGB32(),
      windowMinimizeHover: cs.secondaryContainer.toARGB32(),
      windowMaximizeBackground: cs.inversePrimary.toARGB32(),
      windowMaximizeIcon: cs.onSurface.toARGB32(),
      windowMaximizeHover: cs.secondaryContainer.toARGB32(),
      windowCloseBackground: cs.inversePrimary.toARGB32(),
      windowCloseIcon: cs.onSurface.toARGB32(),
      windowCloseHover: 0xFFE53935,
      pageBackground: themeData.scaffoldBackgroundColor.toARGB32(),
      cardBackground: (themeData.cardTheme.color ?? cs.surfaceContainerLow).toARGB32(),
      fieldBackground: themeData.cardColor.toARGB32(),
      statusBarBackground: cs.surface.toARGB32(),
      primaryText: cs.onSurface.toARGB32(),
      secondaryText: cs.onSurfaceVariant.toARGB32(),
      titleBarText: cs.onSurface.toARGB32(),
      actionBarTitleText: cs.onSurface.toARGB32(),
      actionBarSubtitleText: cs.onSurfaceVariant.toARGB32(),
      statusBarText: cs.onSurface.toARGB32(),
      itemTitleText: cs.onSurface.toARGB32(),
      itemDescriptionText: cs.onSurface.toARGB32(),
      itemMetaText: cs.onSurfaceVariant.toARGB32(),
      disabledText: cs.onSurface.withValues(alpha: 0.45).toARGB32(),
      outlineColor: cs.outline.toARGB32(),
      accentColor: cs.primary.toARGB32(),
      selectedItemBackground: cs.primaryContainer.toARGB32(),
      selectedItemText: cs.onPrimaryContainer.toARGB32(),
      selectedItemSecondaryText: Color.alphaBlend(
        cs.onPrimaryContainer.withValues(alpha: 0.78),
        cs.primaryContainer,
      ).toARGB32(),
      installedItemTint: Color.alphaBlend(installedTint, themeData.cardTheme.color ?? cs.surfaceContainerLow).toARGB32(),
      scrollbarThumb: cs.primary.toARGB32(),
      buttonNormal: cs.surfaceContainerHighest.toARGB32(),
      buttonHover: cs.secondaryContainer.toARGB32(),
      buttonPressed: cs.primaryContainer.toARGB32(),
      buttonToggled: cs.secondaryContainer.toARGB32(),
      buttonText: cs.onSurface.toARGB32(),
      actionExecuteColor: executeColor.toARGB32(),
      actionInfoColor: infoColor.toARGB32(),
      actionDangerColor: dangerColor.toARGB32(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppColorTheme &&
        other.id == id &&
        other.name == name &&
        other.isBuiltIn == isBuiltIn &&
        other.isDarkGroup == isDarkGroup &&
        other.titleBarBackground == titleBarBackground &&
        other.titleBarEndBackground == titleBarEndBackground &&
        other.actionBarBackground == actionBarBackground &&
        other.windowBorderColor == windowBorderColor &&
        other.bevelHighlightColor == bevelHighlightColor &&
        other.bevelShadowColor == bevelShadowColor &&
        other.windowMinimizeBackground == windowMinimizeBackground &&
        other.windowMinimizeIcon == windowMinimizeIcon &&
        other.windowMinimizeHover == windowMinimizeHover &&
        other.windowMaximizeBackground == windowMaximizeBackground &&
        other.windowMaximizeIcon == windowMaximizeIcon &&
        other.windowMaximizeHover == windowMaximizeHover &&
        other.windowCloseBackground == windowCloseBackground &&
        other.windowCloseIcon == windowCloseIcon &&
        other.windowCloseHover == windowCloseHover &&
        other.pageBackground == pageBackground &&
        other.cardBackground == cardBackground &&
        other.fieldBackground == fieldBackground &&
        other.statusBarBackground == statusBarBackground &&
        other.primaryText == primaryText &&
        other.secondaryText == secondaryText &&
        other.titleBarText == titleBarText &&
        other.actionBarTitleText == actionBarTitleText &&
        other.actionBarSubtitleText == actionBarSubtitleText &&
        other.statusBarText == statusBarText &&
        other.itemTitleText == itemTitleText &&
        other.itemDescriptionText == itemDescriptionText &&
        other.itemMetaText == itemMetaText &&
        other.disabledText == disabledText &&
        other.outlineColor == outlineColor &&
        other.accentColor == accentColor &&
        other.selectedItemBackground == selectedItemBackground &&
        other.selectedItemText == selectedItemText &&
        other.selectedItemSecondaryText == selectedItemSecondaryText &&
        other.installedItemTint == installedItemTint &&
        other.scrollbarThumb == scrollbarThumb &&
        other.buttonNormal == buttonNormal &&
        other.buttonHover == buttonHover &&
        other.buttonPressed == buttonPressed &&
        other.buttonToggled == buttonToggled &&
        other.buttonText == buttonText &&
        other.actionExecuteColor == actionExecuteColor &&
        other.actionInfoColor == actionInfoColor &&
        other.actionDangerColor == actionDangerColor &&
        mapEquals(other.regionOverrides, regionOverrides);
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    isBuiltIn,
    isDarkGroup,
    titleBarBackground,
    titleBarEndBackground,
    actionBarBackground,
    windowBorderColor,
    bevelHighlightColor,
    bevelShadowColor,
    windowMinimizeBackground,
    windowMinimizeIcon,
    windowMinimizeHover,
    windowMaximizeBackground,
    windowMaximizeIcon,
    windowMaximizeHover,
    windowCloseBackground,
    windowCloseIcon,
    windowCloseHover,
    pageBackground,
    cardBackground,
    fieldBackground,
    statusBarBackground,
    primaryText,
    secondaryText,
    titleBarText,
    actionBarTitleText,
    actionBarSubtitleText,
    statusBarText,
    itemTitleText,
    itemDescriptionText,
    itemMetaText,
    disabledText,
    outlineColor,
    accentColor,
    selectedItemBackground,
    selectedItemText,
    selectedItemSecondaryText,
    installedItemTint,
    scrollbarThumb,
    buttonNormal,
    buttonHover,
    buttonPressed,
    buttonToggled,
    buttonText,
    actionExecuteColor,
    actionInfoColor,
    actionDangerColor,
    Object.hashAllUnordered(regionOverrides.entries.map((e) => Object.hash(e.key, e.value))),
  ]);
}

/// Built-in read-only color theme presets: 4 light themes and 4 dark themes.
/// Each preset can be selected directly or copied into a user-owned editable theme.
class BuiltInColorThemes {
  static const List<AppColorTheme> lightPresets = [
    AppColorTheme(
      id: 'preset_light_nord',
      name: 'Nord Light',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFFCFD8E6,
      actionBarBackground: 0xFFD8DEE9,
      windowBorderColor: 0xFF9AA8BC,
      windowMinimizeBackground: 0xFFCFD8E6,
      windowMinimizeIcon: 0xFF2E3440,
      windowMinimizeHover: 0xFFBAC7DA,
      windowMaximizeBackground: 0xFFCFD8E6,
      windowMaximizeIcon: 0xFF2E3440,
      windowMaximizeHover: 0xFFBAC7DA,
      windowCloseBackground: 0xFFCFD8E6,
      windowCloseIcon: 0xFF2E3440,
      windowCloseHover: 0xFFBF616A,
      pageBackground: 0xFFECEFF4,
      cardBackground: 0xFFF8FAFC,
      fieldBackground: 0xFFFFFFFF,
      statusBarBackground: 0xFFE5E9F0,
      primaryText: 0xFF2E3440,
      secondaryText: 0xFF4C566A,
      outlineColor: 0xFFBCC5D3,
      accentColor: 0xFF5E81AC,
      selectedItemBackground: 0xFFD0DFEE,
      selectedItemText: 0xFF1D2838,
      selectedItemSecondaryText: 0xFF33445A,
      installedItemTint: 0xFFE2EFE5,
      scrollbarThumb: 0xFF81A1C1,
      buttonNormal: 0xFFE2E7F0,
      buttonHover: 0xFFD3DCEB,
      buttonPressed: 0xFFC2D0E4,
      buttonToggled: 0xFFC9DBEE,
      buttonText: 0xFF2E3440,
      actionExecuteColor: 0xFFA3BE8C,
      actionInfoColor: 0xFF88C0D0,
      actionDangerColor: 0xFFDF8E8E,
    ),
    AppColorTheme(
      id: 'preset_light_solarized',
      name: 'Solarized Light',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFFE6DEC6,
      actionBarBackground: 0xFFEEE8D5,
      windowBorderColor: 0xFFB8AF96,
      windowMinimizeBackground: 0xFFE6DEC6,
      windowMinimizeIcon: 0xFF073642,
      windowMinimizeHover: 0xFFD6CCB1,
      windowMaximizeBackground: 0xFFE6DEC6,
      windowMaximizeIcon: 0xFF073642,
      windowMaximizeHover: 0xFFD6CCB1,
      windowCloseBackground: 0xFFE6DEC6,
      windowCloseIcon: 0xFF073642,
      windowCloseHover: 0xFFDC322F,
      pageBackground: 0xFFFDF6E3,
      cardBackground: 0xFFFFFBF0,
      fieldBackground: 0xFFFFFFFF,
      statusBarBackground: 0xFFEEE8D5,
      primaryText: 0xFF073642,
      secondaryText: 0xFF586E75,
      outlineColor: 0xFFD3CBB8,
      accentColor: 0xFF268BD2,
      selectedItemBackground: 0xFFD9E9F2,
      selectedItemText: 0xFF073642,
      selectedItemSecondaryText: 0xFF2B525D,
      installedItemTint: 0xFFE7F0DC,
      scrollbarThumb: 0xFF93A1A1,
      buttonNormal: 0xFFEEE8D5,
      buttonHover: 0xFFE4DCC4,
      buttonPressed: 0xFFD8CEB2,
      buttonToggled: 0xFFD2E5F0,
      buttonText: 0xFF073642,
      actionExecuteColor: 0xFF9EC26E,
      actionInfoColor: 0xFF7CB9E8,
      actionDangerColor: 0xFFE68A73,
    ),
    AppColorTheme(
      id: 'preset_light_paper_mint',
      name: 'Paper Mint',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFFCDE6D8,
      actionBarBackground: 0xFFDCEEE4,
      windowBorderColor: 0xFF97BDA8,
      windowMinimizeBackground: 0xFFCDE6D8,
      windowMinimizeIcon: 0xFF1B2E26,
      windowMinimizeHover: 0xFFB7DAC6,
      windowMaximizeBackground: 0xFFCDE6D8,
      windowMaximizeIcon: 0xFF1B2E26,
      windowMaximizeHover: 0xFFB7DAC6,
      windowCloseBackground: 0xFFCDE6D8,
      windowCloseIcon: 0xFF1B2E26,
      windowCloseHover: 0xFFD9534F,
      pageBackground: 0xFFF4F9F6,
      cardBackground: 0xFFFFFFFF,
      fieldBackground: 0xFFFFFFFF,
      statusBarBackground: 0xFFE6F3EC,
      primaryText: 0xFF1B2E26,
      secondaryText: 0xFF4F6B5F,
      outlineColor: 0xFFB8D4C5,
      accentColor: 0xFF2A8A65,
      selectedItemBackground: 0xFFCBEAD9,
      selectedItemText: 0xFF102A1F,
      selectedItemSecondaryText: 0xFF284B3C,
      installedItemTint: 0xFFDAF2E4,
      scrollbarThumb: 0xFF55A986,
      buttonNormal: 0xFFE3F2EA,
      buttonHover: 0xFFD1E9DC,
      buttonPressed: 0xFFBCE0CD,
      buttonToggled: 0xFFC3E6D4,
      buttonText: 0xFF1B2E26,
      actionExecuteColor: 0xFF7ED9A4,
      actionInfoColor: 0xFF7CC4E8,
      actionDangerColor: 0xFFF29A86,
    ),
    AppColorTheme(
      id: 'preset_light_rose_quartz',
      name: 'Rose Quartz',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFFE8D1DA,
      actionBarBackground: 0xFFF0DEE5,
      windowBorderColor: 0xFFC4A0B0,
      windowMinimizeBackground: 0xFFE8D1DA,
      windowMinimizeIcon: 0xFF332229,
      windowMinimizeHover: 0xFFDABCC8,
      windowMaximizeBackground: 0xFFE8D1DA,
      windowMaximizeIcon: 0xFF332229,
      windowMaximizeHover: 0xFFDABCC8,
      windowCloseBackground: 0xFFE8D1DA,
      windowCloseIcon: 0xFF332229,
      windowCloseHover: 0xFFD94A5A,
      pageBackground: 0xFFFAF4F6,
      cardBackground: 0xFFFFFFFF,
      fieldBackground: 0xFFFFFFFF,
      statusBarBackground: 0xFFF4E6EB,
      primaryText: 0xFF332229,
      secondaryText: 0xFF6E535F,
      outlineColor: 0xFFD8BDC8,
      accentColor: 0xFFB44C73,
      selectedItemBackground: 0xFFF2D2DF,
      selectedItemText: 0xFF3A1624,
      selectedItemSecondaryText: 0xFF5D2F40,
      installedItemTint: 0xFFE4F2E8,
      scrollbarThumb: 0xFFC87594,
      buttonNormal: 0xFFF2E2E8,
      buttonHover: 0xFFE8D1DA,
      buttonPressed: 0xFFDFBECC,
      buttonToggled: 0xFFEDC9D8,
      buttonText: 0xFF332229,
      actionExecuteColor: 0xFF8CD6A8,
      actionInfoColor: 0xFF9EB7F2,
      actionDangerColor: 0xFFEE8E9A,
    ),
  ];

  static const List<AppColorTheme> darkPresets = [
    AppColorTheme(
      id: 'preset_dark_nord',
      name: 'Nord Dark',
      isBuiltIn: true,
      isDarkGroup: true,
      titleBarBackground: 0xFF1E222B,
      actionBarBackground: 0xFF242933,
      windowBorderColor: 0xFF4C566A,
      windowMinimizeBackground: 0xFF1E222B,
      windowMinimizeIcon: 0xFFECEFF4,
      windowMinimizeHover: 0xFF3B4252,
      windowMaximizeBackground: 0xFF1E222B,
      windowMaximizeIcon: 0xFFECEFF4,
      windowMaximizeHover: 0xFF3B4252,
      windowCloseBackground: 0xFF1E222B,
      windowCloseIcon: 0xFFECEFF4,
      windowCloseHover: 0xFFBF616A,
      pageBackground: 0xFF2E3440,
      cardBackground: 0xFF3B4252,
      fieldBackground: 0xFF272C36,
      statusBarBackground: 0xFF242933,
      primaryText: 0xFFECEFF4,
      secondaryText: 0xFFB8C2D1,
      outlineColor: 0xFF4C566A,
      accentColor: 0xFF88C0D0,
      selectedItemBackground: 0xFF3C556E,
      selectedItemText: 0xFFECEFF4,
      selectedItemSecondaryText: 0xFFD0DCEB,
      installedItemTint: 0xFF354A44,
      scrollbarThumb: 0xFF81A1C1,
      buttonNormal: 0xFF434C5E,
      buttonHover: 0xFF4F596E,
      buttonPressed: 0xFF5B677F,
      buttonToggled: 0xFF4B6A88,
      buttonText: 0xFFECEFF4,
      actionExecuteColor: 0xFF7CA672,
      actionInfoColor: 0xFF6B9EC0,
      actionDangerColor: 0xFFC26D73,
    ),
    AppColorTheme(
      id: 'preset_dark_dracula',
      name: 'Dracula',
      isBuiltIn: true,
      isDarkGroup: true,
      titleBarBackground: 0xFF191A21,
      actionBarBackground: 0xFF21222C,
      windowBorderColor: 0xFF44475A,
      windowMinimizeBackground: 0xFF191A21,
      windowMinimizeIcon: 0xFFF8F8F2,
      windowMinimizeHover: 0xFF343746,
      windowMaximizeBackground: 0xFF191A21,
      windowMaximizeIcon: 0xFFF8F8F2,
      windowMaximizeHover: 0xFF343746,
      windowCloseBackground: 0xFF191A21,
      windowCloseIcon: 0xFFF8F8F2,
      windowCloseHover: 0xFFFF5555,
      pageBackground: 0xFF282A36,
      cardBackground: 0xFF313444,
      fieldBackground: 0xFF1E1F29,
      statusBarBackground: 0xFF21222C,
      primaryText: 0xFFF8F8F2,
      secondaryText: 0xFFB8BFE0,
      outlineColor: 0xFF44475A,
      accentColor: 0xFFBD93F9,
      selectedItemBackground: 0xFF463A63,
      selectedItemText: 0xFFF8F8F2,
      selectedItemSecondaryText: 0xFFD6CEEB,
      installedItemTint: 0xFF2C423B,
      scrollbarThumb: 0xFF9B72DF,
      buttonNormal: 0xFF3B3E52,
      buttonHover: 0xFF494D66,
      buttonPressed: 0xFF585D7A,
      buttonToggled: 0xFF534375,
      buttonText: 0xFFF8F8F2,
      actionExecuteColor: 0xFF50C878,
      actionInfoColor: 0xFF7FB4E8,
      actionDangerColor: 0xFFE06C75,
    ),
    AppColorTheme(
      id: 'preset_dark_gruvbox',
      name: 'Gruvbox Dark',
      isBuiltIn: true,
      isDarkGroup: true,
      titleBarBackground: 0xFF17191A,
      actionBarBackground: 0xFF1D2021,
      windowBorderColor: 0xFF504945,
      windowMinimizeBackground: 0xFF17191A,
      windowMinimizeIcon: 0xFFEBDBB2,
      windowMinimizeHover: 0xFF3C3836,
      windowMaximizeBackground: 0xFF17191A,
      windowMaximizeIcon: 0xFFEBDBB2,
      windowMaximizeHover: 0xFF3C3836,
      windowCloseBackground: 0xFF17191A,
      windowCloseIcon: 0xFFEBDBB2,
      windowCloseHover: 0xFFCC241D,
      pageBackground: 0xFF282828,
      cardBackground: 0xFF32302F,
      fieldBackground: 0xFF1F1E1E,
      statusBarBackground: 0xFF1D2021,
      primaryText: 0xFFEBDBB2,
      secondaryText: 0xFFBDAE93,
      outlineColor: 0xFF504945,
      accentColor: 0xFFFABD2F,
      selectedItemBackground: 0xFF564728,
      selectedItemText: 0xFFFBF1C7,
      selectedItemSecondaryText: 0xFFE5D4A6,
      installedItemTint: 0xFF39422C,
      scrollbarThumb: 0xFFD79921,
      buttonNormal: 0xFF3C3836,
      buttonHover: 0xFF4B4542,
      buttonPressed: 0xFF5A524C,
      buttonToggled: 0xFF66532A,
      buttonText: 0xFFEBDBB2,
      actionExecuteColor: 0xFF98971A,
      actionInfoColor: 0xFF689D6A,
      actionDangerColor: 0xFFCC5A43,
    ),
    AppColorTheme(
      id: 'preset_dark_midnight_ocean',
      name: 'Midnight Ocean',
      isBuiltIn: true,
      isDarkGroup: true,
      titleBarBackground: 0xFF070C17,
      actionBarBackground: 0xFF0B1120,
      windowBorderColor: 0xFF334155,
      windowMinimizeBackground: 0xFF070C17,
      windowMinimizeIcon: 0xFFF1F5F9,
      windowMinimizeHover: 0xFF1E293B,
      windowMaximizeBackground: 0xFF070C17,
      windowMaximizeIcon: 0xFFF1F5F9,
      windowMaximizeHover: 0xFF1E293B,
      windowCloseBackground: 0xFF070C17,
      windowCloseIcon: 0xFFF1F5F9,
      windowCloseHover: 0xFFE11D48,
      pageBackground: 0xFF0F172A,
      cardBackground: 0xFF1E293B,
      fieldBackground: 0xFF111B30,
      statusBarBackground: 0xFF0B1120,
      primaryText: 0xFFF1F5F9,
      secondaryText: 0xFF94A3B8,
      outlineColor: 0xFF334155,
      accentColor: 0xFF38BDF8,
      selectedItemBackground: 0xFF16415E,
      selectedItemText: 0xFFF0F9FF,
      selectedItemSecondaryText: 0xFFC5E3F6,
      installedItemTint: 0xFF163A36,
      scrollbarThumb: 0xFF0EA5E9,
      buttonNormal: 0xFF243247,
      buttonHover: 0xFF2E405B,
      buttonPressed: 0xFF3A5070,
      buttonToggled: 0xFF1B4F72,
      buttonText: 0xFFF1F5F9,
      actionExecuteColor: 0xFF34A876,
      actionInfoColor: 0xFF3B82C4,
      actionDangerColor: 0xFFD66060,
    ),
  ];

  static const List<AppColorTheme> classicPresets = [
    AppColorTheme(
      id: 'preset_classic_win95',
      name: 'Windows Classic',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFF0A246A,
      titleBarEndBackground: 0xFFA6CAF0,
      actionBarBackground: 0xFFD4D0C8,
      windowBorderColor: 0xFF404040,
      bevelHighlightColor: 0xFFFFFFFF,
      bevelShadowColor: 0xFF404040,
      windowMinimizeBackground: 0xFFD4D0C8,
      windowMinimizeIcon: 0xFF000000,
      windowMinimizeHover: 0xFFE4E0D8,
      windowMaximizeBackground: 0xFFD4D0C8,
      windowMaximizeIcon: 0xFF000000,
      windowMaximizeHover: 0xFFE4E0D8,
      windowCloseBackground: 0xFFD4D0C8,
      windowCloseIcon: 0xFF000000,
      windowCloseHover: 0xFFE4E0D8,
      pageBackground: 0xFFD4D0C8,
      cardBackground: 0xFFDAD6CE,
      fieldBackground: 0xFFFFFFFF,
      statusBarBackground: 0xFFD4D0C8,
      primaryText: 0xFF000000,
      secondaryText: 0xFF404040,
      titleBarText: 0xFFFFFFFF,
      outlineColor: 0xFF808080,
      accentColor: 0xFF0A246A,
      selectedItemBackground: 0xFF0A246A,
      selectedItemText: 0xFFFFFFFF,
      selectedItemSecondaryText: 0xFFD6E4FF,
      installedItemTint: 0xFFC6DFC6,
      scrollbarThumb: 0xFFB8B4AC,
      buttonNormal: 0xFFD4D0C8,
      buttonHover: 0xFFDFDBD3,
      buttonPressed: 0xFFC0BCB4,
      buttonToggled: 0xFFBFCEF0,
      buttonText: 0xFF000000,
      actionExecuteColor: 0xFF5FA85F,
      actionInfoColor: 0xFF6B9FD4,
      actionDangerColor: 0xFFD66A6A,
    ),
    AppColorTheme(
      id: 'preset_classic_winxp',
      name: 'Windows XP Luna',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFF0054E3,
      titleBarEndBackground: 0xFF3D95FF,
      actionBarBackground: 0xFFECE9D8,
      windowBorderColor: 0xFF003C9E,
      bevelHighlightColor: 0xFFFFFFFF,
      bevelShadowColor: 0xFFACA899,
      windowMinimizeBackground: 0xFF3B77E8,
      windowMinimizeIcon: 0xFFFFFFFF,
      windowMinimizeHover: 0xFF5792FF,
      windowMaximizeBackground: 0xFF3B77E8,
      windowMaximizeIcon: 0xFFFFFFFF,
      windowMaximizeHover: 0xFF5792FF,
      windowCloseBackground: 0xFFD84B2A,
      windowCloseIcon: 0xFFFFFFFF,
      windowCloseHover: 0xFFF26342,
      pageBackground: 0xFFECE9D8,
      cardBackground: 0xFFF5F4EA,
      fieldBackground: 0xFFFFFFFF,
      statusBarBackground: 0xFFE3DFCC,
      primaryText: 0xFF000000,
      secondaryText: 0xFF525049,
      titleBarText: 0xFFFFFFFF,
      outlineColor: 0xFF7F9DB9,
      accentColor: 0xFF316AC5,
      selectedItemBackground: 0xFF285DB3,
      selectedItemText: 0xFFFFFFFF,
      selectedItemSecondaryText: 0xFFE6F0FF,
      installedItemTint: 0xFFDCEFD7,
      scrollbarThumb: 0xFFA9C3F0,
      buttonNormal: 0xFFF3F3EE,
      buttonHover: 0xFFFFF4D6,
      buttonPressed: 0xFFE0DFD5,
      buttonToggled: 0xFFD6E6FA,
      buttonText: 0xFF000000,
      actionExecuteColor: 0xFF53A638,
      actionInfoColor: 0xFF4B8EE2,
      actionDangerColor: 0xFFE06652,
      regionOverrides: {
        ThemeRegionId.header: RegionColorPalette(
          surface1: 0xFF0058EE,
          surface2: 0xFF3A93FF,
          surface3: 0xFF0045C4,
          auxiliary: 0xFF003C9E,
        ),
        ThemeRegionId.logsPage: RegionColorPalette(
          surface1: 0xFF0D1B2A,
          text: 0xFF8BE9FD,
          subText: 0xFF94A3B8,
        ),
      },
    ),
    AppColorTheme(
      id: 'preset_classic_win10',
      name: 'Windows 10 Light',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFFFFFFFF,
      titleBarEndBackground: 0xFFFFFFFF,
      actionBarBackground: 0xFFF3F3F3,
      windowBorderColor: 0xFF0078D7,
      bevelHighlightColor: 0xFFFFFFFF,
      bevelShadowColor: 0xFFCCCCCC,
      windowMinimizeBackground: 0xFFFFFFFF,
      windowMinimizeIcon: 0xFF1A1A1A,
      windowMinimizeHover: 0xFFE5E5E5,
      windowMaximizeBackground: 0xFFFFFFFF,
      windowMaximizeIcon: 0xFF1A1A1A,
      windowMaximizeHover: 0xFFE5E5E5,
      windowCloseBackground: 0xFFFFFFFF,
      windowCloseIcon: 0xFF1A1A1A,
      windowCloseHover: 0xFFE81123,
      pageBackground: 0xFFF3F3F3,
      cardBackground: 0xFFFFFFFF,
      fieldBackground: 0xFFFFFFFF,
      statusBarBackground: 0xFFEEEEEE,
      primaryText: 0xFF1A1A1A,
      secondaryText: 0xFF5C5C5C,
      titleBarText: 0xFF1A1A1A,
      outlineColor: 0xFFCCCCCC,
      accentColor: 0xFF0078D7,
      selectedItemBackground: 0xFFCCE4F7,
      selectedItemText: 0xFF000000,
      selectedItemSecondaryText: 0xFF253F54,
      installedItemTint: 0xFFE0F2E4,
      scrollbarThumb: 0xFF9E9E9E,
      buttonNormal: 0xFFE1E1E1,
      buttonHover: 0xFFE5F1FB,
      buttonPressed: 0xFFCCE4F7,
      buttonToggled: 0xFFCCE4F7,
      buttonText: 0xFF1A1A1A,
      actionExecuteColor: 0xFF4CA662,
      actionInfoColor: 0xFF3E92D6,
      actionDangerColor: 0xFFE05A66,
    ),
    AppColorTheme(
      id: 'preset_classic_macos',
      name: 'macOS Light',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFFE8E8EC,
      titleBarEndBackground: 0xFFDCDCE0,
      actionBarBackground: 0xFFF2F2F5,
      windowBorderColor: 0xFFB8B8C0,
      bevelHighlightColor: 0xFFFFFFFF,
      bevelShadowColor: 0xFFB8B8C0,
      windowMinimizeBackground: 0xFFFFBD2E,
      windowMinimizeIcon: 0xFF7A4F00,
      windowMinimizeHover: 0xFFE5A41C,
      windowMaximizeBackground: 0xFF28C840,
      windowMaximizeIcon: 0xFF0B5A16,
      windowMaximizeHover: 0xFF1FB336,
      windowCloseBackground: 0xFFFF5F57,
      windowCloseIcon: 0xFF7A120E,
      windowCloseHover: 0xFFE64840,
      pageBackground: 0xFFF5F5F7,
      cardBackground: 0xFFFFFFFF,
      fieldBackground: 0xFFFFFFFF,
      statusBarBackground: 0xFFECECF0,
      primaryText: 0xFF1D1D1F,
      secondaryText: 0xFF58585E,
      titleBarText: 0xFF1D1D1F,
      outlineColor: 0xFFD2D2D7,
      accentColor: 0xFF006AE6,
      selectedItemBackground: 0xFF006AE6,
      selectedItemText: 0xFFFFFFFF,
      selectedItemSecondaryText: 0xFFE6F1FF,
      installedItemTint: 0xFFE3F6E8,
      scrollbarThumb: 0xFFA8A8AE,
      buttonNormal: 0xFFFFFFFF,
      buttonHover: 0xFFF0F0F5,
      buttonPressed: 0xFFE2E2EA,
      buttonToggled: 0xFFD6E9FF,
      buttonText: 0xFF1D1D1F,
      actionExecuteColor: 0xFF34C759,
      actionInfoColor: 0xFF5AC8FA,
      actionDangerColor: 0xFFFF6961,
    ),
    AppColorTheme(
      id: 'preset_classic_beos',
      name: 'BeOS Classic',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFFFFCB00,
      titleBarEndBackground: 0xFFFFD83D,
      actionBarBackground: 0xFFD8D8D8,
      windowBorderColor: 0xFF444444,
      bevelHighlightColor: 0xFFFFFFFF,
      bevelShadowColor: 0xFF707070,
      windowMinimizeBackground: 0xFFFFCB00,
      windowMinimizeIcon: 0xFF222222,
      windowMinimizeHover: 0xFFFFE066,
      windowMaximizeBackground: 0xFFFFCB00,
      windowMaximizeIcon: 0xFF222222,
      windowMaximizeHover: 0xFFFFE066,
      windowCloseBackground: 0xFFFFCB00,
      windowCloseIcon: 0xFF222222,
      windowCloseHover: 0xFFE8B000,
      pageBackground: 0xFFE0E0E0,
      cardBackground: 0xFFECECEC,
      fieldBackground: 0xFFFFFFFF,
      statusBarBackground: 0xFFD4D4D4,
      primaryText: 0xFF111111,
      secondaryText: 0xFF4F4F4F,
      titleBarText: 0xFF111111,
      outlineColor: 0xFF888888,
      accentColor: 0xFF336699,
      selectedItemBackground: 0xFF2B5B8A,
      selectedItemText: 0xFFFFFFFF,
      selectedItemSecondaryText: 0xFFE0EEFF,
      installedItemTint: 0xFFD7EAD7,
      scrollbarThumb: 0xFFB0B0B0,
      buttonNormal: 0xFFE6E6E6,
      buttonHover: 0xFFF2F2F2,
      buttonPressed: 0xFFC8C8C8,
      buttonToggled: 0xFFFFE580,
      buttonText: 0xFF111111,
      actionExecuteColor: 0xFF66B366,
      actionInfoColor: 0xFF5C93C4,
      actionDangerColor: 0xFFD96C6C,
      regionOverrides: {
        ThemeRegionId.header: RegionColorPalette(
          surface1: 0xFFFFD84D,
          surface2: 0xFFFFCB00,
          surface3: 0xFFE6B400,
          borderTop: 0xFFFFF0A6,
          borderLeft: 0xFFFFF0A6,
          borderRight: 0xFF8C6D00,
          auxiliary: 0xFF444444,
        ),
        ThemeRegionId.logsPage: RegionColorPalette(
          surface1: 0xFFFFFFFF,
          text: 0xFF111111,
          subText: 0xFF4F4F4F,
        ),
      },
    ),
    AppColorTheme(
      id: 'preset_classic_gtk2',
      name: 'GTK2 Clearlooks',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFF4E749E,
      titleBarEndBackground: 0xFF42658C,
      actionBarBackground: 0xFFEDEBE7,
      windowBorderColor: 0xFF7D7B76,
      bevelHighlightColor: 0xFFFBFBF9,
      bevelShadowColor: 0xFFA29E96,
      windowMinimizeBackground: 0xFF4E749E,
      windowMinimizeIcon: 0xFFFFFFFF,
      windowMinimizeHover: 0xFF668BB5,
      windowMaximizeBackground: 0xFF4E749E,
      windowMaximizeIcon: 0xFFFFFFFF,
      windowMaximizeHover: 0xFF668BB5,
      windowCloseBackground: 0xFF4E749E,
      windowCloseIcon: 0xFFFFFFFF,
      windowCloseHover: 0xFFD05B5B,
      pageBackground: 0xFFEDEBE7,
      cardBackground: 0xFFF7F6F4,
      fieldBackground: 0xFFFFFFFF,
      statusBarBackground: 0xFFE3E0DA,
      primaryText: 0xFF1F1F1F,
      secondaryText: 0xFF54524D,
      titleBarText: 0xFFFFFFFF,
      outlineColor: 0xFFB0ACA4,
      accentColor: 0xFF4B6983,
      selectedItemBackground: 0xFF48709E,
      selectedItemText: 0xFFFFFFFF,
      selectedItemSecondaryText: 0xFFE6EFFA,
      installedItemTint: 0xFFDFEFE0,
      scrollbarThumb: 0xFF86ABD9,
      buttonNormal: 0xFFF2F0EC,
      buttonHover: 0xFFFAF9F7,
      buttonPressed: 0xFFDCD9D2,
      buttonToggled: 0xFFC5D8EE,
      buttonText: 0xFF1F1F1F,
      actionExecuteColor: 0xFF73B06B,
      actionInfoColor: 0xFF739FD0,
      actionDangerColor: 0xFFD9726B,
    ),
    AppColorTheme(
      id: 'preset_classic_qt3',
      name: 'Qt3 Plastik',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFF3E6A9E,
      titleBarEndBackground: 0xFF759EC9,
      actionBarBackground: 0xFFE5EAF0,
      windowBorderColor: 0xFF5E748C,
      bevelHighlightColor: 0xFFFFFFFF,
      bevelShadowColor: 0xFF93A2B3,
      windowMinimizeBackground: 0xFF4A76AA,
      windowMinimizeIcon: 0xFFFFFFFF,
      windowMinimizeHover: 0xFF6591C4,
      windowMaximizeBackground: 0xFF4A76AA,
      windowMaximizeIcon: 0xFFFFFFFF,
      windowMaximizeHover: 0xFF6591C4,
      windowCloseBackground: 0xFF4A76AA,
      windowCloseIcon: 0xFFFFFFFF,
      windowCloseHover: 0xFFD45555,
      pageBackground: 0xFFEAEFF4,
      cardBackground: 0xFFF5F8FB,
      fieldBackground: 0xFFFFFFFF,
      statusBarBackground: 0xFFDDE4EC,
      primaryText: 0xFF1A2029,
      secondaryText: 0xFF4B5766,
      titleBarText: 0xFFFFFFFF,
      outlineColor: 0xFFA4B3C4,
      accentColor: 0xFF3E6A9E,
      selectedItemBackground: 0xFF416FA5,
      selectedItemText: 0xFFFFFFFF,
      selectedItemSecondaryText: 0xFFE4EFFB,
      installedItemTint: 0xFFDCEEE2,
      scrollbarThumb: 0xFF83A7CF,
      buttonNormal: 0xFFEEF2F7,
      buttonHover: 0xFFF8FAFD,
      buttonPressed: 0xFFD0DCE8,
      buttonToggled: 0xFFC3D7EC,
      buttonText: 0xFF1A2029,
      actionExecuteColor: 0xFF68B07C,
      actionInfoColor: 0xFF669CD4,
      actionDangerColor: 0xFFD96D6D,
      regionOverrides: {
        ThemeRegionId.header: RegionColorPalette(
          surface1: 0xFF608CC0,
          surface2: 0xFF3E6A9E,
          surface3: 0xFF2D5687,
        ),
      },
    ),
    AppColorTheme(
      id: 'preset_classic_macos_dark',
      name: 'macOS Dark',
      isBuiltIn: true,
      isDarkGroup: true,
      titleBarBackground: 0xFF38383C,
      titleBarEndBackground: 0xFF2D2D31,
      actionBarBackground: 0xFF2A2A2E,
      windowBorderColor: 0xFF525258,
      bevelHighlightColor: 0xFF4F4F55,
      bevelShadowColor: 0xFF101012,
      windowMinimizeBackground: 0xFFFFBD2E,
      windowMinimizeIcon: 0xFF5E3A00,
      windowMinimizeHover: 0xFFE5A41C,
      windowMaximizeBackground: 0xFF28C840,
      windowMaximizeIcon: 0xFF0A4D14,
      windowMaximizeHover: 0xFF1FB336,
      windowCloseBackground: 0xFFFF5F57,
      windowCloseIcon: 0xFF630E0A,
      windowCloseHover: 0xFFE64840,
      pageBackground: 0xFF1E1E20,
      cardBackground: 0xFF28282C,
      fieldBackground: 0xFF161618,
      statusBarBackground: 0xFF262629,
      primaryText: 0xFFF2F2F7,
      secondaryText: 0xFFA1A1AA,
      titleBarText: 0xFFEBEBF0,
      outlineColor: 0xFF434349,
      accentColor: 0xFF0A84FF,
      selectedItemBackground: 0xFF0A60C2,
      selectedItemText: 0xFFFFFFFF,
      selectedItemSecondaryText: 0xFFDBEAFE,
      installedItemTint: 0xFF1F3827,
      scrollbarThumb: 0xFF686870,
      buttonNormal: 0xFF3A3A3F,
      buttonHover: 0xFF48484F,
      buttonPressed: 0xFF2E2E33,
      buttonToggled: 0xFF1D4ED8,
      buttonText: 0xFFF2F2F7,
      actionExecuteColor: 0xFF30D158,
      actionInfoColor: 0xFF0A84FF,
      actionDangerColor: 0xFFFF453A,
    ),
    AppColorTheme(
      id: 'preset_classic_gtk3',
      name: 'GTK3 Adwaita',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFFEBEBEB,
      titleBarEndBackground: 0xFFDCDCDC,
      actionBarBackground: 0xFFF6F5F4,
      windowBorderColor: 0xFFC0BFBC,
      bevelHighlightColor: 0xFFFFFFFF,
      bevelShadowColor: 0xFFC0BFBC,
      windowMinimizeBackground: 0xFFDCDAD6,
      windowMinimizeIcon: 0xFF2E3436,
      windowMinimizeHover: 0xFFCDCBC7,
      windowMaximizeBackground: 0xFFDCDAD6,
      windowMaximizeIcon: 0xFF2E3436,
      windowMaximizeHover: 0xFFCDCBC7,
      windowCloseBackground: 0xFFDCDAD6,
      windowCloseIcon: 0xFF2E3436,
      windowCloseHover: 0xFFD5CCC8,
      pageBackground: 0xFFF6F5F4,
      cardBackground: 0xFFFFFFFF,
      fieldBackground: 0xFFFFFFFF,
      statusBarBackground: 0xFFEBEAE8,
      primaryText: 0xFF2E3436,
      secondaryText: 0xFF5E5C64,
      titleBarText: 0xFF2E3436,
      outlineColor: 0xFFCDC7C2,
      accentColor: 0xFF1C71D8,
      selectedItemBackground: 0xFF1C71D8,
      selectedItemText: 0xFFFFFFFF,
      selectedItemSecondaryText: 0xFFEAF3FF,
      installedItemTint: 0xFFE3F2E8,
      scrollbarThumb: 0xFFA5A19C,
      buttonNormal: 0xFFF0EFED,
      buttonHover: 0xFFF9F9F8,
      buttonPressed: 0xFFDEDCD8,
      buttonToggled: 0xFFCFE2FA,
      buttonText: 0xFF2E3436,
      actionExecuteColor: 0xFF2EC27E,
      actionInfoColor: 0xFF3584E4,
      actionDangerColor: 0xFFE01B24,
    ),
    AppColorTheme(
      id: 'preset_skeuo_ceramic',
      name: 'Skeuomorphic Ceramic',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFFF5F3EE,
      titleBarEndBackground: 0xFFECE8E0,
      actionBarBackground: 0xFFF2EFE9,
      windowBorderColor: 0xFFD5CFC4,
      bevelHighlightColor: 0xFFFFFFFF,
      bevelShadowColor: 0xFFC8C1B4,
      windowMinimizeBackground: 0xFFECE8E0,
      windowMinimizeIcon: 0xFF2B2D2A,
      windowMinimizeHover: 0xFFDFD9CE,
      windowMaximizeBackground: 0xFFECE8E0,
      windowMaximizeIcon: 0xFF2B2D2A,
      windowMaximizeHover: 0xFFDFD9CE,
      windowCloseBackground: 0xFFECE8E0,
      windowCloseIcon: 0xFF2B2D2A,
      windowCloseHover: 0xFFE0B4B4,
      pageBackground: 0xFFF2EFE9,
      cardBackground: 0xFFFAF9F6,
      fieldBackground: 0xFFE9E4DA,
      statusBarBackground: 0xFFEDE9E1,
      primaryText: 0xFF1F2421,
      secondaryText: 0xFF5D615C,
      titleBarText: 0xFF1F2421,
      outlineColor: 0xFFD8D2C6,
      accentColor: 0xFF1A7A47,
      selectedItemBackground: 0xFF1A7A47,
      selectedItemText: 0xFFFFFFFF,
      selectedItemSecondaryText: 0xFFE6F6EC,
      installedItemTint: 0xFFE3F1E8,
      scrollbarThumb: 0xFFC4BDB0,
      buttonNormal: 0xFFFAF9F6,
      buttonHover: 0xFFFFFFFF,
      buttonPressed: 0xFFE6E1D7,
      buttonToggled: 0xFF1A7A47,
      buttonText: 0xFF1F2421,
      actionExecuteColor: 0xFF1A7A47,
      actionInfoColor: 0xFF3E78A6,
      actionDangerColor: 0xFFC94A4A,
      regionOverrides: {
        ThemeRegionId.input: RegionColorPalette(
          surface1: 0xFFE9E4DA,
          borderTop: 0xFFC8C1B4,
          borderRight: 0xFFFFFFFF,
          borderBottom: 0xFFFFFFFF,
          borderLeft: 0xFFC8C1B4,
          text: 0xFF1F2421,
          subText: 0xFF6B6A62,
        ),
        ThemeRegionId.actionButton: RegionColorPalette(
          surface1: 0xFF269B5E,
          surface2: 0xFF1B7A48,
          surface3: 0xFF15633A,
          text: 0xFFFFFFFF,
          subText: 0xFFE6F6EC,
        ),
      },
    ),
    AppColorTheme(
      id: 'preset_skeuo_leather',
      name: 'Skeuomorphic Leather',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFF7B4A2E,
      titleBarEndBackground: 0xFF5C351E,
      actionBarBackground: 0xFFECE7DF,
      windowBorderColor: 0xFF4A2B18,
      bevelHighlightColor: 0xFFFFFFFF,
      bevelShadowColor: 0xFFBEB6AA,
      windowMinimizeBackground: 0xFF6C3F26,
      windowMinimizeIcon: 0xFFF5E6D3,
      windowMinimizeHover: 0xFF855033,
      windowMaximizeBackground: 0xFF6C3F26,
      windowMaximizeIcon: 0xFFF5E6D3,
      windowMaximizeHover: 0xFF855033,
      windowCloseBackground: 0xFF6C3F26,
      windowCloseIcon: 0xFFF5E6D3,
      windowCloseHover: 0xFFB84438,
      pageBackground: 0xFFF2EFEA,
      cardBackground: 0xFFFAF8F4,
      fieldBackground: 0xFFEAE4DA,
      statusBarBackground: 0xFFE8E2D8,
      primaryText: 0xFF1F1C18,
      secondaryText: 0xFF5F584F,
      titleBarText: 0xFFF7EBDD,
      outlineColor: 0xFFD4CCC0,
      accentColor: 0xFF1A7A47,
      selectedItemBackground: 0xFF1A7A47,
      selectedItemText: 0xFFFFFFFF,
      selectedItemSecondaryText: 0xFFE6F5EC,
      installedItemTint: 0xFFE2F0E6,
      scrollbarThumb: 0xFFA69888,
      buttonNormal: 0xFFFAF8F4,
      buttonHover: 0xFFFFFFFF,
      buttonPressed: 0xFFE3DDD3,
      buttonToggled: 0xFF1A7A47,
      buttonText: 0xFF1F1C18,
      actionExecuteColor: 0xFF1A7A47,
      actionInfoColor: 0xFF4D6B88,
      actionDangerColor: 0xFFB84438,
      regionOverrides: {
        ThemeRegionId.header: RegionColorPalette(
          surface1: 0xFF855234,
          surface2: 0xFF693E25,
          surface3: 0xFF54301B,
          auxiliary: 0xFFE6D0B3,
          text: 0xFFF7EBDD,
        ),
      },
    ),
    AppColorTheme(
      id: 'preset_softui_ice',
      name: 'Soft UI Ice',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFFE6EEF8,
      titleBarEndBackground: 0xFFE6EEF8,
      actionBarBackground: 0xFFE6EEF8,
      windowBorderColor: 0xFFD0DBEA,
      bevelHighlightColor: 0xFFFFFFFF,
      bevelShadowColor: 0xFFC2CFE0,
      windowMinimizeBackground: 0xFFE6EEF8,
      windowMinimizeIcon: 0xFF607491,
      windowMinimizeHover: 0xFFDAE5F3,
      windowMaximizeBackground: 0xFFE6EEF8,
      windowMaximizeIcon: 0xFF607491,
      windowMaximizeHover: 0xFFDAE5F3,
      windowCloseBackground: 0xFFE6EEF8,
      windowCloseIcon: 0xFF607491,
      windowCloseHover: 0xFFE8C5C8,
      pageBackground: 0xFFE6EEF8,
      cardBackground: 0xFFEBF2FB,
      fieldBackground: 0xFFDFE8F4,
      statusBarBackground: 0xFFE2EAF6,
      primaryText: 0xFF28384E,
      secondaryText: 0xFF647894,
      titleBarText: 0xFF28384E,
      outlineColor: 0xFFD4DFEE,
      accentColor: 0xFF4A78C2,
      selectedItemBackground: 0xFFD4E2F6,
      selectedItemText: 0xFF1A2B45,
      selectedItemSecondaryText: 0xFF3E5678,
      installedItemTint: 0xFFD7EAE8,
      scrollbarThumb: 0xFFB0C2DA,
      buttonNormal: 0xFFEBF2FB,
      buttonHover: 0xFFF4F8FE,
      buttonPressed: 0xFFD8E3F2,
      buttonToggled: 0xFFD4E2F6,
      buttonText: 0xFF334763,
      actionExecuteColor: 0xFF4B9E8E,
      actionInfoColor: 0xFF5580C4,
      actionDangerColor: 0xFFC96873,
    ),
    AppColorTheme(
      id: 'preset_softui_amber',
      name: 'Soft UI Amber',
      isBuiltIn: true,
      isDarkGroup: false,
      titleBarBackground: 0xFFF0F2F5,
      titleBarEndBackground: 0xFFF0F2F5,
      actionBarBackground: 0xFFF0F2F5,
      windowBorderColor: 0xFFD9DEE5,
      bevelHighlightColor: 0xFFFFFFFF,
      bevelShadowColor: 0xFFC8CFD9,
      windowMinimizeBackground: 0xFFF0F2F5,
      windowMinimizeIcon: 0xFF5A626E,
      windowMinimizeHover: 0xFFE3E7EC,
      windowMaximizeBackground: 0xFFF0F2F5,
      windowMaximizeIcon: 0xFF5A626E,
      windowMaximizeHover: 0xFFE3E7EC,
      windowCloseBackground: 0xFFF0F2F5,
      windowCloseIcon: 0xFF5A626E,
      windowCloseHover: 0xFFF5D0CB,
      pageBackground: 0xFFF0F2F5,
      cardBackground: 0xFFF5F7FA,
      fieldBackground: 0xFFE8ECF1,
      statusBarBackground: 0xFFEBEEF2,
      primaryText: 0xFF2B313B,
      secondaryText: 0xFF697280,
      titleBarText: 0xFF2B313B,
      outlineColor: 0xFFDDE2E8,
      accentColor: 0xFFF59E0B,
      selectedItemBackground: 0xFFFFF3DC,
      selectedItemText: 0xFF33260A,
      selectedItemSecondaryText: 0xFF6E531A,
      installedItemTint: 0xFFE4F2EA,
      scrollbarThumb: 0xFFC0C7D1,
      buttonNormal: 0xFFF5F7FA,
      buttonHover: 0xFFFFFFFF,
      buttonPressed: 0xFFE3E7EC,
      buttonToggled: 0xFFF59E0B,
      buttonText: 0xFF3B424D,
      actionExecuteColor: 0xFFF59E0B,
      actionInfoColor: 0xFF5B8BC4,
      actionDangerColor: 0xFFD95D53,
    ),
  ];

  static List<AppColorTheme> get all => [...lightPresets, ...darkPresets, ...classicPresets];

  static AppColorTheme? findById(String id) {
    for (final preset in all) {
      if (preset.id == id) return preset;
    }
    return null;
  }
}

/// ThemeExtension carrying the exact, unmodified colors of an active preset or user custom theme.
/// When absent (`Theme.of(context).extension<AppCustomThemeColors>() == null`), widgets fall back
/// to the standard Material 3 system/light/dark theme styling.
class AppCustomThemeColors extends ThemeExtension<AppCustomThemeColors> {
  final Color titleBarBackground;
  final Color titleBarEndBackground;
  final Color actionBarBackground;
  final Color windowBorderColor;
  final Color bevelHighlightColor;
  final Color bevelShadowColor;
  final Color windowMinimizeBackground;
  final Color windowMinimizeIcon;
  final Color windowMinimizeHover;
  final Color windowMaximizeBackground;
  final Color windowMaximizeIcon;
  final Color windowMaximizeHover;
  final Color windowCloseBackground;
  final Color windowCloseIcon;
  final Color windowCloseHover;
  final Color pageBackground;
  final Color cardBackground;
  final Color fieldBackground;
  final Color statusBarBackground;
  final Color primaryText;
  final Color secondaryText;
  final Color titleBarText;
  final Color actionBarTitleText;
  final Color actionBarSubtitleText;
  final Color statusBarText;
  final Color itemTitleText;
  final Color itemDescriptionText;
  final Color itemMetaText;
  final Color disabledText;
  final Color outlineColor;
  final Color accentColor;
  final Color selectedItemBackground;
  final Color selectedItemText;
  final Color selectedItemSecondaryText;
  final Color installedItemTint;
  final Color scrollbarThumb;
  final Color buttonNormal;
  final Color buttonHover;
  final Color buttonPressed;
  final Color buttonToggled;
  final Color buttonText;
  final Color actionExecuteColor;
  final Color actionInfoColor;
  final Color actionDangerColor;
  final Map<ThemeRegionId, RegionColorPalette> regionOverrides;

  const AppCustomThemeColors({
    required this.titleBarBackground,
    required this.titleBarEndBackground,
    required this.actionBarBackground,
    required this.windowBorderColor,
    required this.bevelHighlightColor,
    required this.bevelShadowColor,
    required this.windowMinimizeBackground,
    required this.windowMinimizeIcon,
    required this.windowMinimizeHover,
    required this.windowMaximizeBackground,
    required this.windowMaximizeIcon,
    required this.windowMaximizeHover,
    required this.windowCloseBackground,
    required this.windowCloseIcon,
    required this.windowCloseHover,
    required this.pageBackground,
    required this.cardBackground,
    required this.fieldBackground,
    required this.statusBarBackground,
    required this.primaryText,
    required this.secondaryText,
    required this.titleBarText,
    required this.actionBarTitleText,
    required this.actionBarSubtitleText,
    required this.statusBarText,
    required this.itemTitleText,
    required this.itemDescriptionText,
    required this.itemMetaText,
    required this.disabledText,
    required this.outlineColor,
    required this.accentColor,
    required this.selectedItemBackground,
    required this.selectedItemText,
    required this.selectedItemSecondaryText,
    required this.installedItemTint,
    required this.scrollbarThumb,
    required this.buttonNormal,
    required this.buttonHover,
    required this.buttonPressed,
    required this.buttonToggled,
    required this.buttonText,
    required this.actionExecuteColor,
    required this.actionInfoColor,
    required this.actionDangerColor,
    this.regionOverrides = const {},
  });

  factory AppCustomThemeColors.fromTheme(AppColorTheme theme) {
    return AppCustomThemeColors(
      titleBarBackground: Color(theme.titleBarBackground),
      titleBarEndBackground: Color(theme.titleBarEndBackground),
      actionBarBackground: Color(theme.actionBarBackground),
      windowBorderColor: Color(theme.windowBorderColor),
      bevelHighlightColor: Color(theme.bevelHighlightColor),
      bevelShadowColor: Color(theme.bevelShadowColor),
      windowMinimizeBackground: Color(theme.windowMinimizeBackground),
      windowMinimizeIcon: Color(theme.windowMinimizeIcon),
      windowMinimizeHover: Color(theme.windowMinimizeHover),
      windowMaximizeBackground: Color(theme.windowMaximizeBackground),
      windowMaximizeIcon: Color(theme.windowMaximizeIcon),
      windowMaximizeHover: Color(theme.windowMaximizeHover),
      windowCloseBackground: Color(theme.windowCloseBackground),
      windowCloseIcon: Color(theme.windowCloseIcon),
      windowCloseHover: Color(theme.windowCloseHover),
      pageBackground: Color(theme.pageBackground),
      cardBackground: Color(theme.cardBackground),
      fieldBackground: Color(theme.fieldBackground),
      statusBarBackground: Color(theme.statusBarBackground),
      primaryText: Color(theme.primaryText),
      secondaryText: Color(theme.secondaryText),
      titleBarText: Color(theme.titleBarText),
      actionBarTitleText: Color(theme.actionBarTitleText),
      actionBarSubtitleText: Color(theme.actionBarSubtitleText),
      statusBarText: Color(theme.statusBarText),
      itemTitleText: Color(theme.itemTitleText),
      itemDescriptionText: Color(theme.itemDescriptionText),
      itemMetaText: Color(theme.itemMetaText),
      disabledText: Color(theme.disabledText),
      outlineColor: Color(theme.outlineColor),
      accentColor: Color(theme.accentColor),
      selectedItemBackground: Color(theme.selectedItemBackground),
      selectedItemText: Color(theme.selectedItemText),
      selectedItemSecondaryText: Color(theme.selectedItemSecondaryText),
      installedItemTint: Color(theme.installedItemTint),
      scrollbarThumb: Color(theme.scrollbarThumb),
      buttonNormal: Color(theme.buttonNormal),
      buttonHover: Color(theme.buttonHover),
      buttonPressed: Color(theme.buttonPressed),
      buttonToggled: Color(theme.buttonToggled),
      buttonText: Color(theme.buttonText),
      actionExecuteColor: Color(theme.actionExecuteColor),
      actionInfoColor: Color(theme.actionInfoColor),
      actionDangerColor: Color(theme.actionDangerColor),
      regionOverrides: theme.regionOverrides,
    );
  }

  @override
  ThemeExtension<AppCustomThemeColors> copyWith({
    Color? titleBarBackground,
    Color? titleBarEndBackground,
    Color? actionBarBackground,
    Color? windowBorderColor,
    Color? bevelHighlightColor,
    Color? bevelShadowColor,
    Color? windowMinimizeBackground,
    Color? windowMinimizeIcon,
    Color? windowMinimizeHover,
    Color? windowMaximizeBackground,
    Color? windowMaximizeIcon,
    Color? windowMaximizeHover,
    Color? windowCloseBackground,
    Color? windowCloseIcon,
    Color? windowCloseHover,
    Color? pageBackground,
    Color? cardBackground,
    Color? fieldBackground,
    Color? statusBarBackground,
    Color? primaryText,
    Color? secondaryText,
    Color? titleBarText,
    Color? actionBarTitleText,
    Color? actionBarSubtitleText,
    Color? statusBarText,
    Color? itemTitleText,
    Color? itemDescriptionText,
    Color? itemMetaText,
    Color? disabledText,
    Color? outlineColor,
    Color? accentColor,
    Color? selectedItemBackground,
    Color? selectedItemText,
    Color? selectedItemSecondaryText,
    Color? installedItemTint,
    Color? scrollbarThumb,
    Color? buttonNormal,
    Color? buttonHover,
    Color? buttonPressed,
    Color? buttonToggled,
    Color? buttonText,
    Color? actionExecuteColor,
    Color? actionInfoColor,
    Color? actionDangerColor,
    Map<ThemeRegionId, RegionColorPalette>? regionOverrides,
  }) {
    return AppCustomThemeColors(
      titleBarBackground: titleBarBackground ?? this.titleBarBackground,
      titleBarEndBackground: titleBarEndBackground ?? this.titleBarEndBackground,
      actionBarBackground: actionBarBackground ?? this.actionBarBackground,
      windowBorderColor: windowBorderColor ?? this.windowBorderColor,
      bevelHighlightColor: bevelHighlightColor ?? this.bevelHighlightColor,
      bevelShadowColor: bevelShadowColor ?? this.bevelShadowColor,
      windowMinimizeBackground: windowMinimizeBackground ?? this.windowMinimizeBackground,
      windowMinimizeIcon: windowMinimizeIcon ?? this.windowMinimizeIcon,
      windowMinimizeHover: windowMinimizeHover ?? this.windowMinimizeHover,
      windowMaximizeBackground: windowMaximizeBackground ?? this.windowMaximizeBackground,
      windowMaximizeIcon: windowMaximizeIcon ?? this.windowMaximizeIcon,
      windowMaximizeHover: windowMaximizeHover ?? this.windowMaximizeHover,
      windowCloseBackground: windowCloseBackground ?? this.windowCloseBackground,
      windowCloseIcon: windowCloseIcon ?? this.windowCloseIcon,
      windowCloseHover: windowCloseHover ?? this.windowCloseHover,
      pageBackground: pageBackground ?? this.pageBackground,
      cardBackground: cardBackground ?? this.cardBackground,
      fieldBackground: fieldBackground ?? this.fieldBackground,
      statusBarBackground: statusBarBackground ?? this.statusBarBackground,
      primaryText: primaryText ?? this.primaryText,
      secondaryText: secondaryText ?? this.secondaryText,
      titleBarText: titleBarText ?? this.titleBarText,
      actionBarTitleText: actionBarTitleText ?? this.actionBarTitleText,
      actionBarSubtitleText: actionBarSubtitleText ?? this.actionBarSubtitleText,
      statusBarText: statusBarText ?? this.statusBarText,
      itemTitleText: itemTitleText ?? this.itemTitleText,
      itemDescriptionText: itemDescriptionText ?? this.itemDescriptionText,
      itemMetaText: itemMetaText ?? this.itemMetaText,
      disabledText: disabledText ?? this.disabledText,
      outlineColor: outlineColor ?? this.outlineColor,
      accentColor: accentColor ?? this.accentColor,
      selectedItemBackground: selectedItemBackground ?? this.selectedItemBackground,
      selectedItemText: selectedItemText ?? this.selectedItemText,
      selectedItemSecondaryText: selectedItemSecondaryText ?? this.selectedItemSecondaryText,
      installedItemTint: installedItemTint ?? this.installedItemTint,
      scrollbarThumb: scrollbarThumb ?? this.scrollbarThumb,
      buttonNormal: buttonNormal ?? this.buttonNormal,
      buttonHover: buttonHover ?? this.buttonHover,
      buttonPressed: buttonPressed ?? this.buttonPressed,
      buttonToggled: buttonToggled ?? this.buttonToggled,
      buttonText: buttonText ?? this.buttonText,
      actionExecuteColor: actionExecuteColor ?? this.actionExecuteColor,
      actionInfoColor: actionInfoColor ?? this.actionInfoColor,
      actionDangerColor: actionDangerColor ?? this.actionDangerColor,
      regionOverrides: regionOverrides ?? this.regionOverrides,
    );
  }

  /// Resolves concrete colors for [region] by layering any sparse [regionOverrides]
  /// over this color theme's base palette.
  ResolvedRegionColors resolveRegion(ThemeRegionId region) {
    final ResolvedRegionColors base;
    switch (region) {
      case ThemeRegionId.windowFrame:
        base = ResolvedRegionColors(
          surface1: pageBackground,
          surface2: pageBackground,
          surface3: pageBackground,
          borderTop: windowBorderColor,
          borderRight: windowBorderColor,
          borderBottom: windowBorderColor,
          borderLeft: windowBorderColor,
          auxiliary: accentColor,
          text: primaryText,
          subText: secondaryText,
        );
        break;
      case ThemeRegionId.header:
        base = ResolvedRegionColors(
          surface1: titleBarBackground,
          surface2: titleBarEndBackground,
          surface3: Color.lerp(titleBarBackground, titleBarEndBackground, 0.5) ?? titleBarEndBackground,
          borderTop: bevelHighlightColor,
          borderRight: bevelShadowColor,
          borderBottom: outlineColor,
          borderLeft: bevelHighlightColor,
          auxiliary: outlineColor,
          text: titleBarText,
          subText: titleBarText.withValues(alpha: 0.8),
        );
        break;
      case ThemeRegionId.actionsBar:
        base = ResolvedRegionColors(
          surface1: actionBarBackground,
          surface2: Color.lerp(actionBarBackground, pageBackground, 0.25) ?? actionBarBackground,
          surface3: actionBarBackground,
          borderTop: outlineColor,
          borderRight: outlineColor,
          borderBottom: outlineColor,
          borderLeft: outlineColor,
          auxiliary: accentColor,
          text: actionBarTitleText,
          subText: actionBarSubtitleText,
        );
        break;
      case ThemeRegionId.subToolbar:
        base = ResolvedRegionColors(
          surface1: pageBackground,
          surface2: actionBarBackground,
          surface3: pageBackground,
          borderTop: outlineColor,
          borderRight: outlineColor,
          borderBottom: outlineColor,
          borderLeft: outlineColor,
          auxiliary: accentColor,
          text: primaryText,
          subText: secondaryText,
        );
        break;
      case ThemeRegionId.sidebar:
        base = ResolvedRegionColors(
          surface1: pageBackground,
          surface2: statusBarBackground,
          surface3: pageBackground,
          borderTop: outlineColor,
          borderRight: outlineColor,
          borderBottom: outlineColor,
          borderLeft: outlineColor,
          auxiliary: accentColor,
          text: primaryText,
          subText: secondaryText,
        );
        break;
      case ThemeRegionId.pageSelector:
        base = ResolvedRegionColors(
          surface1: selectedItemBackground,
          surface2: Color.lerp(selectedItemBackground, Colors.white, 0.14) ?? selectedItemBackground,
          surface3: selectedItemBackground,
          borderTop: outlineColor,
          borderRight: outlineColor,
          borderBottom: outlineColor,
          borderLeft: accentColor,
          auxiliary: accentColor,
          text: selectedItemText,
          subText: secondaryText,
        );
        break;
      case ThemeRegionId.statusBar:
        base = ResolvedRegionColors(
          surface1: statusBarBackground,
          surface2: Color.lerp(statusBarBackground, pageBackground, 0.2) ?? statusBarBackground,
          surface3: statusBarBackground,
          borderTop: outlineColor,
          borderRight: outlineColor,
          borderBottom: outlineColor,
          borderLeft: outlineColor,
          auxiliary: accentColor,
          text: statusBarText,
          subText: secondaryText,
        );
        break;
      case ThemeRegionId.popup:
        base = ResolvedRegionColors(
          surface1: cardBackground,
          surface2: pageBackground,
          surface3: cardBackground,
          borderTop: outlineColor,
          borderRight: outlineColor,
          borderBottom: outlineColor,
          borderLeft: outlineColor,
          auxiliary: accentColor,
          text: primaryText,
          subText: secondaryText,
        );
        break;
      case ThemeRegionId.popupHeader:
        base = ResolvedRegionColors(
          surface1: actionBarBackground,
          surface2: Color.lerp(actionBarBackground, pageBackground, 0.25) ?? actionBarBackground,
          surface3: actionBarBackground,
          borderTop: outlineColor,
          borderRight: outlineColor,
          borderBottom: outlineColor,
          borderLeft: outlineColor,
          auxiliary: accentColor,
          text: actionBarTitleText,
          subText: actionBarSubtitleText,
        );
        break;
      case ThemeRegionId.input:
        base = ResolvedRegionColors(
          surface1: fieldBackground,
          surface2: cardBackground,
          surface3: fieldBackground,
          borderTop: outlineColor,
          borderRight: outlineColor,
          borderBottom: outlineColor,
          borderLeft: outlineColor,
          auxiliary: accentColor,
          text: primaryText,
          subText: secondaryText,
        );
        break;
      case ThemeRegionId.button:
        base = ResolvedRegionColors(
          surface1: buttonNormal,
          surface2: buttonHover,
          surface3: buttonPressed,
          borderTop: outlineColor,
          borderRight: outlineColor,
          borderBottom: outlineColor,
          borderLeft: outlineColor,
          auxiliary: accentColor,
          text: buttonText,
          subText: disabledText,
        );
        break;
      case ThemeRegionId.actionButton:
        base = ResolvedRegionColors(
          surface1: buttonNormal,
          surface2: buttonHover,
          surface3: buttonPressed,
          borderTop: outlineColor,
          borderRight: outlineColor,
          borderBottom: outlineColor,
          borderLeft: outlineColor,
          auxiliary: accentColor,
          text: buttonText,
          subText: disabledText,
        );
        break;
      case ThemeRegionId.frameButton:
        base = ResolvedRegionColors(
          surface1: windowMinimizeBackground,
          surface2: windowMinimizeHover,
          surface3: windowCloseBackground,
          borderTop: bevelHighlightColor,
          borderRight: bevelShadowColor,
          borderBottom: bevelShadowColor,
          borderLeft: bevelHighlightColor,
          auxiliary: windowCloseHover,
          text: windowMinimizeIcon,
          subText: windowCloseIcon,
        );
        break;
      case ThemeRegionId.askWebButton:
        base = ResolvedRegionColors(
          surface1: actionInfoColor,
          surface2: Color.lerp(actionInfoColor, Colors.white, 0.16) ?? actionInfoColor,
          surface3: Color.lerp(actionInfoColor, Colors.black, 0.12) ?? actionInfoColor,
          borderTop: outlineColor,
          borderRight: outlineColor,
          borderBottom: outlineColor,
          borderLeft: outlineColor,
          auxiliary: accentColor,
          text: actionInfoColor.computeLuminance() > 0.5 ? Colors.black : Colors.white,
          subText: secondaryText,
        );
        break;
      case ThemeRegionId.logsPage:
        base = ResolvedRegionColors(
          surface1: fieldBackground,
          surface2: pageBackground,
          surface3: cardBackground,
          borderTop: outlineColor,
          borderRight: outlineColor,
          borderBottom: outlineColor,
          borderLeft: outlineColor,
          auxiliary: accentColor,
          text: primaryText,
          subText: secondaryText,
        );
        break;
      case ThemeRegionId.settingsPage:
        base = ResolvedRegionColors(
          surface1: pageBackground,
          surface2: cardBackground,
          surface3: actionBarBackground,
          borderTop: outlineColor,
          borderRight: outlineColor,
          borderBottom: outlineColor,
          borderLeft: outlineColor,
          auxiliary: accentColor,
          text: primaryText,
          subText: secondaryText,
        );
        break;
      case ThemeRegionId.listItem:
      case ThemeRegionId.gridItem:
        base = ResolvedRegionColors(
          surface1: cardBackground,
          surface2: pageBackground,
          surface3: cardBackground,
          borderTop: outlineColor,
          borderRight: outlineColor,
          borderBottom: outlineColor,
          borderLeft: outlineColor,
          auxiliary: accentColor,
          text: itemTitleText,
          subText: itemMetaText,
        );
        break;
      case ThemeRegionId.iconItem:
        base = ResolvedRegionColors(
          surface1: Colors.transparent,
          surface2: cardBackground,
          surface3: pageBackground,
          borderTop: outlineColor,
          borderRight: outlineColor,
          borderBottom: outlineColor,
          borderLeft: outlineColor,
          auxiliary: accentColor,
          text: itemTitleText,
          subText: itemMetaText,
        );
        break;
      case ThemeRegionId.listItemSelected:
      case ThemeRegionId.gridItemSelected:
      case ThemeRegionId.iconItemSelected:
        base = ResolvedRegionColors(
          surface1: selectedItemBackground,
          surface2: Color.lerp(selectedItemBackground, Colors.white, 0.14) ?? selectedItemBackground,
          surface3: Color.lerp(selectedItemBackground, Colors.black, 0.10) ?? selectedItemBackground,
          borderTop: accentColor,
          borderRight: accentColor,
          borderBottom: accentColor,
          borderLeft: accentColor,
          auxiliary: accentColor,
          text: selectedItemText,
          subText: selectedItemSecondaryText,
        );
        break;
    }
    return base.applyOverride(regionOverrides[region]);
  }

  /// Resolves concrete region colors for any [BuildContext], whether a custom color theme
  /// or a built-in Material 3 system/light/dark theme is active.
  static ResolvedRegionColors resolveForContext(BuildContext context, ThemeRegionId region) {
    final custom = Theme.of(context).extension<AppCustomThemeColors>();
    if (custom != null) {
      return custom.resolveRegion(region);
    }
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final hi = isDark ? const Color(0xFF5A6270) : Colors.white;
    final lo = isDark ? const Color(0xFF101318) : const Color(0xFF808080);

    switch (region) {
      case ThemeRegionId.windowFrame:
        return ResolvedRegionColors(
          surface1: theme.scaffoldBackgroundColor,
          surface2: theme.scaffoldBackgroundColor,
          surface3: theme.scaffoldBackgroundColor,
          borderTop: theme.dividerColor,
          borderRight: theme.dividerColor,
          borderBottom: theme.dividerColor,
          borderLeft: theme.dividerColor,
          auxiliary: cs.primary,
          text: cs.onSurface,
          subText: cs.onSurfaceVariant,
        );
      case ThemeRegionId.header:
        return ResolvedRegionColors(
          surface1: cs.inversePrimary,
          surface2: cs.inversePrimary,
          surface3: cs.inversePrimary,
          borderTop: hi,
          borderRight: lo,
          borderBottom: theme.dividerColor,
          borderLeft: hi,
          auxiliary: theme.dividerColor,
          text: cs.onSurface,
          subText: cs.onSurfaceVariant,
        );
      case ThemeRegionId.actionsBar:
        return ResolvedRegionColors(
          surface1: cs.inversePrimary,
          surface2: cs.inversePrimary,
          surface3: cs.inversePrimary,
          borderTop: theme.dividerColor,
          borderRight: theme.dividerColor,
          borderBottom: theme.dividerColor,
          borderLeft: theme.dividerColor,
          auxiliary: cs.primary,
          text: cs.onSurface,
          subText: cs.onSurfaceVariant,
        );
      case ThemeRegionId.subToolbar:
      case ThemeRegionId.sidebar:
      case ThemeRegionId.settingsPage:
        return ResolvedRegionColors(
          surface1: theme.scaffoldBackgroundColor,
          surface2: cs.surfaceContainerLow,
          surface3: cs.surfaceContainer,
          borderTop: theme.dividerColor,
          borderRight: theme.dividerColor,
          borderBottom: theme.dividerColor,
          borderLeft: theme.dividerColor,
          auxiliary: cs.primary,
          text: cs.onSurface,
          subText: cs.onSurfaceVariant,
        );
      case ThemeRegionId.pageSelector:
        return ResolvedRegionColors(
          surface1: cs.secondaryContainer,
          surface2: cs.primaryContainer,
          surface3: cs.secondaryContainer,
          borderTop: cs.outline,
          borderRight: cs.outline,
          borderBottom: cs.outline,
          borderLeft: cs.primary,
          auxiliary: cs.primary,
          text: cs.onSecondaryContainer,
          subText: cs.onSurfaceVariant,
        );
      case ThemeRegionId.statusBar:
        return ResolvedRegionColors(
          surface1: cs.surface,
          surface2: cs.surface,
          surface3: cs.surface,
          borderTop: theme.dividerColor,
          borderRight: theme.dividerColor,
          borderBottom: theme.dividerColor,
          borderLeft: theme.dividerColor,
          auxiliary: cs.primary,
          text: cs.onSurface,
          subText: cs.onSurfaceVariant,
        );
      case ThemeRegionId.popup:
        return ResolvedRegionColors(
          surface1: theme.dialogTheme.backgroundColor ?? cs.surface,
          surface2: cs.surfaceContainerLow,
          surface3: cs.surface,
          borderTop: theme.dividerColor,
          borderRight: theme.dividerColor,
          borderBottom: theme.dividerColor,
          borderLeft: theme.dividerColor,
          auxiliary: cs.primary,
          text: cs.onSurface,
          subText: cs.onSurfaceVariant,
        );
      case ThemeRegionId.popupHeader:
        return ResolvedRegionColors(
          surface1: cs.surfaceContainerHigh,
          surface2: cs.surfaceContainer,
          surface3: cs.surfaceContainerHigh,
          borderTop: theme.dividerColor,
          borderRight: theme.dividerColor,
          borderBottom: theme.dividerColor,
          borderLeft: theme.dividerColor,
          auxiliary: cs.primary,
          text: cs.onSurface,
          subText: cs.onSurfaceVariant,
        );
      case ThemeRegionId.input:
      case ThemeRegionId.logsPage:
        return ResolvedRegionColors(
          surface1: theme.cardColor,
          surface2: cs.surfaceContainerLow,
          surface3: theme.cardColor,
          borderTop: cs.outline,
          borderRight: cs.outline,
          borderBottom: cs.outline,
          borderLeft: cs.outline,
          auxiliary: cs.primary,
          text: cs.onSurface,
          subText: cs.onSurfaceVariant,
        );
      case ThemeRegionId.button:
      case ThemeRegionId.actionButton:
        return ResolvedRegionColors(
          surface1: cs.surfaceContainerHighest,
          surface2: cs.secondaryContainer,
          surface3: cs.primaryContainer,
          borderTop: cs.outline,
          borderRight: cs.outline,
          borderBottom: cs.outline,
          borderLeft: cs.outline,
          auxiliary: cs.primary,
          text: cs.onSurface,
          subText: cs.onSurface.withValues(alpha: 0.45),
        );
      case ThemeRegionId.frameButton:
        return ResolvedRegionColors(
          surface1: Colors.transparent,
          surface2: cs.onSurface.withValues(alpha: 0.12),
          surface3: const Color(0xFFE53935),
          borderTop: hi,
          borderRight: lo,
          borderBottom: lo,
          borderLeft: hi,
          auxiliary: const Color(0xFFE53935),
          text: cs.onSurface,
          subText: cs.onSurface,
        );
      case ThemeRegionId.askWebButton:
        return ResolvedRegionColors(
          surface1: cs.secondaryContainer,
          surface2: cs.primaryContainer,
          surface3: cs.secondaryContainer,
          borderTop: cs.outline,
          borderRight: cs.outline,
          borderBottom: cs.outline,
          borderLeft: cs.outline,
          auxiliary: cs.primary,
          text: cs.onSecondaryContainer,
          subText: cs.onSurfaceVariant,
        );
      case ThemeRegionId.listItem:
      case ThemeRegionId.gridItem:
        return ResolvedRegionColors(
          surface1: theme.cardTheme.color ?? cs.surfaceContainerLow,
          surface2: cs.surfaceContainer,
          surface3: theme.cardTheme.color ?? cs.surfaceContainerLow,
          borderTop: cs.outline,
          borderRight: cs.outline,
          borderBottom: cs.outline,
          borderLeft: cs.outline,
          auxiliary: cs.primary,
          text: cs.onSurface,
          subText: cs.onSurfaceVariant,
        );
      case ThemeRegionId.iconItem:
        return ResolvedRegionColors(
          surface1: Colors.transparent,
          surface2: theme.cardTheme.color ?? cs.surfaceContainerLow,
          surface3: cs.surfaceContainer,
          borderTop: cs.outline,
          borderRight: cs.outline,
          borderBottom: cs.outline,
          borderLeft: cs.outline,
          auxiliary: cs.primary,
          text: cs.onSurface,
          subText: cs.onSurfaceVariant,
        );
      case ThemeRegionId.listItemSelected:
      case ThemeRegionId.gridItemSelected:
      case ThemeRegionId.iconItemSelected:
        return ResolvedRegionColors(
          surface1: cs.primaryContainer,
          surface2: Color.lerp(cs.primaryContainer, Colors.white, 0.12) ?? cs.primaryContainer,
          surface3: Color.lerp(cs.primaryContainer, Colors.black, 0.08) ?? cs.primaryContainer,
          borderTop: cs.primary,
          borderRight: cs.primary,
          borderBottom: cs.primary,
          borderLeft: cs.primary,
          auxiliary: cs.primary,
          text: cs.onPrimaryContainer,
          subText: cs.onPrimaryContainer.withValues(alpha: 0.85),
        );
    }
  }

  @override
  ThemeExtension<AppCustomThemeColors> lerp(covariant ThemeExtension<AppCustomThemeColors>? other, double t) {
    if (other is! AppCustomThemeColors) return this;
    return AppCustomThemeColors(
      titleBarBackground: Color.lerp(titleBarBackground, other.titleBarBackground, t)!,
      titleBarEndBackground: Color.lerp(titleBarEndBackground, other.titleBarEndBackground, t)!,
      actionBarBackground: Color.lerp(actionBarBackground, other.actionBarBackground, t)!,
      windowBorderColor: Color.lerp(windowBorderColor, other.windowBorderColor, t)!,
      bevelHighlightColor: Color.lerp(bevelHighlightColor, other.bevelHighlightColor, t)!,
      bevelShadowColor: Color.lerp(bevelShadowColor, other.bevelShadowColor, t)!,
      windowMinimizeBackground: Color.lerp(windowMinimizeBackground, other.windowMinimizeBackground, t)!,
      windowMinimizeIcon: Color.lerp(windowMinimizeIcon, other.windowMinimizeIcon, t)!,
      windowMinimizeHover: Color.lerp(windowMinimizeHover, other.windowMinimizeHover, t)!,
      windowMaximizeBackground: Color.lerp(windowMaximizeBackground, other.windowMaximizeBackground, t)!,
      windowMaximizeIcon: Color.lerp(windowMaximizeIcon, other.windowMaximizeIcon, t)!,
      windowMaximizeHover: Color.lerp(windowMaximizeHover, other.windowMaximizeHover, t)!,
      windowCloseBackground: Color.lerp(windowCloseBackground, other.windowCloseBackground, t)!,
      windowCloseIcon: Color.lerp(windowCloseIcon, other.windowCloseIcon, t)!,
      windowCloseHover: Color.lerp(windowCloseHover, other.windowCloseHover, t)!,
      pageBackground: Color.lerp(pageBackground, other.pageBackground, t)!,
      cardBackground: Color.lerp(cardBackground, other.cardBackground, t)!,
      fieldBackground: Color.lerp(fieldBackground, other.fieldBackground, t)!,
      statusBarBackground: Color.lerp(statusBarBackground, other.statusBarBackground, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      titleBarText: Color.lerp(titleBarText, other.titleBarText, t)!,
      actionBarTitleText: Color.lerp(actionBarTitleText, other.actionBarTitleText, t)!,
      actionBarSubtitleText: Color.lerp(actionBarSubtitleText, other.actionBarSubtitleText, t)!,
      statusBarText: Color.lerp(statusBarText, other.statusBarText, t)!,
      itemTitleText: Color.lerp(itemTitleText, other.itemTitleText, t)!,
      itemDescriptionText: Color.lerp(itemDescriptionText, other.itemDescriptionText, t)!,
      itemMetaText: Color.lerp(itemMetaText, other.itemMetaText, t)!,
      disabledText: Color.lerp(disabledText, other.disabledText, t)!,
      outlineColor: Color.lerp(outlineColor, other.outlineColor, t)!,
      accentColor: Color.lerp(accentColor, other.accentColor, t)!,
      selectedItemBackground: Color.lerp(selectedItemBackground, other.selectedItemBackground, t)!,
      selectedItemText: Color.lerp(selectedItemText, other.selectedItemText, t)!,
      selectedItemSecondaryText: Color.lerp(selectedItemSecondaryText, other.selectedItemSecondaryText, t)!,
      installedItemTint: Color.lerp(installedItemTint, other.installedItemTint, t)!,
      scrollbarThumb: Color.lerp(scrollbarThumb, other.scrollbarThumb, t)!,
      buttonNormal: Color.lerp(buttonNormal, other.buttonNormal, t)!,
      buttonHover: Color.lerp(buttonHover, other.buttonHover, t)!,
      buttonPressed: Color.lerp(buttonPressed, other.buttonPressed, t)!,
      buttonToggled: Color.lerp(buttonToggled, other.buttonToggled, t)!,
      buttonText: Color.lerp(buttonText, other.buttonText, t)!,
      actionExecuteColor: Color.lerp(actionExecuteColor, other.actionExecuteColor, t)!,
      actionInfoColor: Color.lerp(actionInfoColor, other.actionInfoColor, t)!,
      actionDangerColor: Color.lerp(actionDangerColor, other.actionDangerColor, t)!,
      regionOverrides: t < 0.5 ? regionOverrides : other.regionOverrides,
    );
  }
}
