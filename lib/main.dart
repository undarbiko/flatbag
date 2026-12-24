import 'dart:io';
import 'package:window_manager/window_manager.dart';
import 'package:flutter/material.dart';
import 'l10n/generated/app_localizations.dart';
import 'screens/home_page.dart';
import 'models/app_color_theme.dart';
import 'models/app_settings.dart';
import 'models/app_style_theme.dart';
import 'models/theme_surface_spec.dart';
import 'services/style_theme_storage_service.dart';
import 'services/theme_storage_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();

  final results = await Future.wait([
    AppSettings.load(),
    ThemeStorageService().loadCustomThemes(),
    StyleThemeStorageService().loadCustomStyleThemes(),
  ]);
  final AppSettings settings = results[0] as AppSettings;
  final List<AppColorTheme> customThemes = results[1] as List<AppColorTheme>;
  final List<AppStyleTheme> customStyleThemes = results[2] as List<AppStyleTheme>;

  AppTheme.seedColor.value = Color(settings.accentColor);
  AppTheme.locale.value = AppTheme.parseLocale(settings.language);
  AppTheme.applyThemeSelection(themeId: settings.themeMode, customThemes: customThemes);
  AppTheme.applyStyleSelection(styleId: settings.styleTheme, customStyleThemes: customStyleThemes);
  AppTheme.textScale.value = settings.textScale;
  AppTheme.scrollbarConfig.value = AppScrollbarConfig.fromSettings(settings);
  Size initialSize = const Size(1000, 700);
  if (settings.persistWindowSize && settings.windowWidth != null && settings.windowHeight != null) {
    initialSize = Size(settings.windowWidth!, settings.windowHeight!);
  }

  WindowOptions windowOptions = WindowOptions(
    size: initialSize,
    center: true,
    backgroundColor: Colors.transparent,
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.hidden, // Ensures native OS window controls remain visible while hiding the default title bar.
  );

  windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
    final iconPath = resolveWindowIconPath();
    if (iconPath != null) {
      try {
        await windowManager.setIcon(iconPath);
      } catch (_) {}
    }
    await windowManager.setMinimumSize(Size(900 + (settings.textScale - 1.0) * 300, 650 + (settings.textScale - 1.0) * 300));
  });

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale?>(
      valueListenable: AppTheme.locale,
      builder: (context, locale, _) {
        return ValueListenableBuilder<Color>(
          valueListenable: AppTheme.seedColor,
          builder: (context, seedColor, _) {
            return ValueListenableBuilder<ThemeMode>(
              valueListenable: AppTheme.themeMode,
              builder: (context, themeMode, _) {
                return ValueListenableBuilder<AppColorTheme?>(
                  valueListenable: AppTheme.customTheme,
                  builder: (context, customTheme, _) {
                    return ValueListenableBuilder<AppStyleTheme>(
                      valueListenable: AppTheme.styleTheme,
                      builder: (context, styleTheme, _) {
                        return ValueListenableBuilder<double>(
                          valueListenable: AppTheme.textScale,
                          builder: (context, textScale, _) {
                            final (:light, :dark) = buildAppThemes(
                              seedColor: seedColor,
                              themeMode: themeMode,
                              customTheme: customTheme,
                              styleTheme: styleTheme,
                            );

                            return MaterialApp(
                              title: 'FlatBag',
                              debugShowCheckedModeBanner: false,
                              locale: locale,
                              localizationsDelegates: AppLocalizations.localizationsDelegates,
                              supportedLocales: AppLocalizations.supportedLocales,
                              themeMode: themeMode,
                              theme: light,
                              darkTheme: dark,
                              builder: (context, child) {
                                return Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: MediaQuery(
                                    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
                                    child: child!,
                                  ),
                                );
                              },
                              home: const MyHomePage(title: 'FlatBag'),
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

/// Resolves the window icon path relative to [Platform.resolvedExecutable] rather than the working directory.
///
/// Checks the bundled Flutter assets next to the executable, installed/Flatpak hicolor share paths,
/// and finally falls back to the working-directory relative path for local development runs.
String? resolveWindowIconPath({
  String? resolvedExecutable,
  bool Function(String path)? fileExists,
}) {
  final checkExists = fileExists ?? ((path) => File(path).existsSync());
  final exePath = resolvedExecutable ?? Platform.resolvedExecutable;
  final exeDir = File(exePath).parent.path;
  final parentDir = Directory(exeDir).parent.path;

  final candidates = <String>[
    '$exeDir/data/flutter_assets/icons/flat_bag_128.png',
    '$parentDir/share/icons/hicolor/128x128/apps/io.github.undarbiko.flatbag.png',
    '$exeDir/share/icons/hicolor/128x128/apps/io.github.undarbiko.flatbag.png',
    'icons/flat_bag_128.png',
  ];

  for (final candidate in candidates) {
    try {
      if (checkExists(candidate)) return candidate;
    } catch (_) {}
  }
  return null;
}

/// Builds the light and dark [ThemeData] for the application with unified divider colors.
/// When [customTheme] is non-null, both slots receive the exact unmodified custom theme so
/// Material 3 seed derivation and system brightness never alter user-defined colors.
({ThemeData light, ThemeData dark}) buildAppThemes({
  required Color seedColor,
  required ThemeMode themeMode,
  AppColorTheme? customTheme,
  AppStyleTheme styleTheme = BuiltInStyleThemes.defaultStyle,
}) {
  if (customTheme != null) {
    final exact = _applyStyleToTheme(buildExactCustomTheme(customTheme), styleTheme);
    return (light: exact, dark: exact);
  }
  ThemeData defaultLight = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: seedColor, brightness: Brightness.light),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8.0),
        side: BorderSide(color: Colors.black.withValues(alpha: 0.1), width: 1.0),
      ),
    ),
    extensions: const [
      SemanticColors(
        successButton: Color(0xFF7AE190),
        infoButton: Color(0xFF86B0FF),
        warningButton: Color(0xFFFF994A),
        installedItemTint: Color(0x1F4CAF50),
      ),
    ],
  );
  defaultLight = defaultLight.copyWith(dividerTheme: DividerThemeData(color: defaultLight.dividerColor));

  ThemeData defaultDark = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: seedColor, brightness: Brightness.dark),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8.0),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.15), width: 1.0),
      ),
    ),
    extensions: const [
      SemanticColors(
        // Using slightly muted/darker pastel colors for dark mode to reduce eye strain
        // while maintaining the same hue as the light theme.
        successButton: Color(0xFF5BAA6C),
        infoButton: Color(0xFF6586C2),
        warningButton: Color(0xFFCC7B3A),
        installedItemTint: Color(0x245BAA6C),
      ),
    ],
  );
  defaultDark = defaultDark.copyWith(dividerTheme: DividerThemeData(color: defaultDark.dividerColor));

  ThemeData activeLight = defaultLight;
  ThemeData activeDark = defaultDark;

  if (themeMode == ThemeMode.light) {
    // Brighten the accent color slightly for the pure Light theme
    Color lighterSeed = Color.lerp(seedColor, Colors.white, 0.2) ?? seedColor;
    activeLight = defaultLight.copyWith(
      colorScheme: ColorScheme.fromSeed(seedColor: lighterSeed, brightness: Brightness.light).copyWith(
        surface: Colors.white,
        surfaceTint: Colors.transparent, // Removes the Material 3 color wash
      ),
      scaffoldBackgroundColor: Colors.white,
      cardTheme: const CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 2, // Slight shadow to separate from white background
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.0),
          side: BorderSide(color: Colors.black.withValues(alpha: 0.1), width: 1.0),
        ),
      ),
    );
  } else if (themeMode == ThemeMode.dark) {
    activeDark = defaultDark.copyWith(
      colorScheme: defaultDark.colorScheme.copyWith(surface: const Color(0xFF1E1E1E)),
      scaffoldBackgroundColor: const Color(0xFF121212),
    );
  }

  return (
    light: _applyStyleToTheme(activeLight, styleTheme),
    dark: _applyStyleToTheme(activeDark, styleTheme),
  );
}

/// Attaches [AppStyleThemeData] to [base] and applies component radii, shapes, and border widths
/// when a non-default [AppStyleTheme] is active.
ThemeData _applyStyleToTheme(ThemeData base, AppStyleTheme style) {
  final nextExtensions = base.extensions.values
      .where((ext) => ext is! AppStyleThemeData)
      .followedBy([AppStyleThemeData(style)]);

  if (style.isDefault) {
    return base.copyWith(extensions: nextExtensions);
  }

  final buttonRegion = style.resolveRegion(ThemeRegionId.button);
  final popupRegion = style.resolveRegion(ThemeRegionId.popup);
  final inputRegion = style.resolveRegion(ThemeRegionId.input);

  final customColors = base.extension<AppCustomThemeColors>();
  final isDark = base.brightness == Brightness.dark;
  final highContrastOutline = isDark ? Colors.white : Colors.black;
  final outlineColor = style.highContrastMode
      ? highContrastOutline
      : (customColors?.outlineColor ?? base.colorScheme.outline);
  final accentColor = customColors?.accentColor ?? base.colorScheme.primary;
  final effectiveBorderWidth = style.highContrastMode
      ? (style.borderThickness < 1.5 ? 1.5 : style.borderThickness)
      : style.borderThickness;
  final borderSide = effectiveBorderWidth <= 0.01
      ? BorderSide.none
      : BorderSide(color: outlineColor, width: effectiveBorderWidth);
  final buttonBorderSide = (!buttonRegion.border.hasVisibleBorder && !style.highContrastMode)
      ? BorderSide.none
      : BorderSide(
          color: style.highContrastMode
              ? highContrastOutline
              : (customColors?.resolveRegion(ThemeRegionId.button).borderTop ?? outlineColor),
          width: style.highContrastMode
              ? (buttonRegion.border.width < 1.5 ? 1.5 : buttonRegion.border.width)
              : buttonRegion.border.width,
        );
  final popupBorderSide = (!popupRegion.border.hasVisibleBorder && !style.highContrastMode)
      ? BorderSide.none
      : BorderSide(
          color: style.highContrastMode
              ? highContrastOutline
              : (customColors?.resolveRegion(ThemeRegionId.popup).borderTop ?? outlineColor),
          width: style.highContrastMode
              ? (popupRegion.border.width < 1.5 ? 1.5 : popupRegion.border.width)
              : popupRegion.border.width,
        );
  final focusedSide = BorderSide(color: accentColor, width: (inputRegion.border.width + 0.5).clamp(1.0, 4.5));

  final buttonShapeStyle = style.copyWith(componentShape: style.resolveRegionShape(ThemeRegionId.button));
  final cardShape = style.buildShapeBorder(radius: style.cardCornerRadius, side: borderSide);
  final dialogShape = style.buildShapeBorder(radius: popupRegion.border.cornerRadius, side: popupBorderSide);
  final buttonShape = buttonShapeStyle.buildShapeBorder(
    radius: buttonRegion.border.cornerRadius,
    side: buttonBorderSide,
    allowStadium: true,
  ) as OutlinedBorder;
  final fieldRadius = BorderRadius.circular(style.resolveCornerRadius(inputRegion.border.cornerRadius));

  final baseElevated = base.elevatedButtonTheme.style ?? const ButtonStyle();
  final baseOutlined = base.outlinedButtonTheme.style ?? const ButtonStyle();
  final baseText = base.textButtonTheme.style ?? const ButtonStyle();
  final familyName = style.fontFamily.familyName;

  return base.copyWith(
    extensions: nextExtensions,
    dividerColor: style.highContrastMode ? highContrastOutline : base.dividerColor,
    dividerTheme: style.highContrastMode
        ? DividerThemeData(color: highContrastOutline, thickness: 1.5)
        : base.dividerTheme,
    textTheme: familyName != null ? base.textTheme.apply(fontFamily: familyName) : base.textTheme,
    primaryTextTheme: familyName != null ? base.primaryTextTheme.apply(fontFamily: familyName) : base.primaryTextTheme,
    cardTheme: base.cardTheme.copyWith(
      shape: cardShape,
      elevation: style.shadowAmount <= 0.01 ? 0 : (1 + style.shadowAmount * 5).clamp(0, 6),
    ),
    dialogTheme: base.dialogTheme.copyWith(
      shape: dialogShape,
    ),
    popupMenuTheme: base.popupMenuTheme.copyWith(
      shape: style.buildShapeBorder(radius: style.fieldCornerRadius, side: borderSide),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: baseElevated.copyWith(
        shape: WidgetStateProperty.all(buttonShape),
        elevation: WidgetStateProperty.all(style.shadowAmount <= 0.01 ? 0 : (style.shadowAmount * 4).clamp(0, 4)),
        padding: WidgetStateProperty.all(
          EdgeInsets.symmetric(
            horizontal: (style.internalPadding * 1.4).clamp(8.0, 24.0),
            vertical: (style.internalPadding * 0.75).clamp(4.0, 14.0),
          ),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: baseOutlined.copyWith(
        shape: WidgetStateProperty.all(buttonShape),
        side: WidgetStateProperty.all(buttonBorderSide),
        padding: WidgetStateProperty.all(
          EdgeInsets.symmetric(
            horizontal: (style.internalPadding * 1.4).clamp(8.0, 24.0),
            vertical: (style.internalPadding * 0.75).clamp(4.0, 14.0),
          ),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: baseText.copyWith(
        shape: WidgetStateProperty.all(
          buttonShapeStyle.buildShapeBorder(radius: buttonRegion.border.cornerRadius, allowStadium: true) as OutlinedBorder,
        ),
      ),
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      enabledBorder: OutlineInputBorder(borderRadius: fieldRadius, borderSide: borderSide),
      focusedBorder: OutlineInputBorder(borderRadius: fieldRadius, borderSide: focusedSide),
      disabledBorder: OutlineInputBorder(
        borderRadius: fieldRadius,
        borderSide: style.borderThickness <= 0.01
            ? BorderSide.none
            : BorderSide(color: outlineColor.withValues(alpha: 0.45), width: style.borderThickness),
      ),
    ),
  );
}

/// Constructs a [ThemeData] directly from [theme]'s exact color values without `ColorScheme.fromSeed`
/// tonal shifting or Material 3 surface tint overlays.
ThemeData buildExactCustomTheme(AppColorTheme theme) {
  final exact = AppCustomThemeColors.fromTheme(theme);
  final brightness = theme.effectiveBrightness;
  final onAccent = exact.accentColor.computeLuminance() > 0.5 ? Colors.black : Colors.white;
  final onDanger = exact.actionDangerColor.computeLuminance() > 0.5 ? Colors.black : Colors.white;

  final colorScheme = ColorScheme(
    brightness: brightness,
    primary: exact.accentColor,
    onPrimary: onAccent,
    primaryContainer: exact.selectedItemBackground,
    onPrimaryContainer: exact.selectedItemText,
    secondary: exact.accentColor,
    onSecondary: onAccent,
    secondaryContainer: exact.buttonToggled,
    onSecondaryContainer: exact.selectedItemText,
    tertiary: exact.actionInfoColor,
    onTertiary: exact.buttonText,
    tertiaryContainer: exact.buttonNormal,
    onTertiaryContainer: exact.buttonText,
    error: exact.actionDangerColor,
    onError: onDanger,
    errorContainer: exact.actionDangerColor,
    onErrorContainer: onDanger,
    surface: exact.pageBackground,
    onSurface: exact.primaryText,
    onSurfaceVariant: exact.secondaryText,
    surfaceContainerLowest: exact.fieldBackground,
    surfaceContainerLow: exact.cardBackground,
    surfaceContainer: exact.cardBackground,
    surfaceContainerHigh: exact.cardBackground,
    surfaceContainerHighest: exact.actionBarBackground,
    outline: exact.outlineColor,
    outlineVariant: exact.outlineColor,
    shadow: Colors.black,
    scrim: Colors.black54,
    inverseSurface: exact.primaryText,
    onInverseSurface: exact.pageBackground,
    inversePrimary: exact.actionBarBackground,
    surfaceTint: Colors.transparent,
  );

  final buttonBg = WidgetStateProperty.resolveWith<Color?>((states) {
    if (states.contains(WidgetState.disabled)) {
      return exact.buttonNormal.withValues(alpha: 0.45);
    }
    if (states.contains(WidgetState.pressed)) return exact.buttonPressed;
    if (states.contains(WidgetState.selected)) return exact.buttonToggled;
    if (states.contains(WidgetState.hovered)) return exact.buttonHover;
    return exact.buttonNormal;
  });

  final buttonFg = WidgetStateProperty.resolveWith<Color?>((states) {
    if (states.contains(WidgetState.disabled)) {
      return exact.buttonText.withValues(alpha: 0.45);
    }
    return exact.buttonText;
  });

  final buttonBorder = WidgetStateProperty.resolveWith<BorderSide?>((states) {
    if (states.contains(WidgetState.disabled)) {
      return BorderSide(color: exact.outlineColor.withValues(alpha: 0.45), width: 1.0);
    }
    if (states.contains(WidgetState.focused)) {
      return BorderSide(color: exact.accentColor, width: 1.5);
    }
    return BorderSide(color: exact.outlineColor, width: 1.0);
  });

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: colorScheme,
    primaryColor: exact.accentColor,
    scaffoldBackgroundColor: exact.pageBackground,
    canvasColor: exact.cardBackground,
    cardColor: exact.fieldBackground,
    dividerColor: exact.outlineColor,
    dividerTheme: DividerThemeData(color: exact.outlineColor),
    appBarTheme: AppBarTheme(
      backgroundColor: exact.titleBarBackground,
      foregroundColor: exact.primaryText,
      surfaceTintColor: Colors.transparent,
      iconTheme: IconThemeData(color: exact.primaryText),
    ),
    cardTheme: CardThemeData(
      color: exact.cardBackground,
      surfaceTintColor: Colors.transparent,
      elevation: 1,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: exact.cardBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8.0),
        side: BorderSide(color: exact.outlineColor, width: 1.0),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: exact.cardBackground,
      surfaceTintColor: Colors.transparent,
      textStyle: TextStyle(color: exact.primaryText),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6.0),
        side: BorderSide(color: exact.outlineColor, width: 1.0),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: buttonBg,
        foregroundColor: buttonFg,
        side: buttonBorder,
        surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
        overlayColor: WidgetStateProperty.all(Colors.transparent),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.pressed)) return exact.buttonPressed;
          if (states.contains(WidgetState.selected)) return exact.buttonToggled;
          if (states.contains(WidgetState.hovered)) return exact.buttonHover;
          return Colors.transparent;
        }),
        foregroundColor: buttonFg,
        side: buttonBorder,
        surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
        overlayColor: WidgetStateProperty.all(Colors.transparent),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.pressed)) return exact.buttonPressed;
          if (states.contains(WidgetState.hovered)) return exact.buttonHover;
          return Colors.transparent;
        }),
        foregroundColor: buttonFg,
        overlayColor: WidgetStateProperty.all(Colors.transparent),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        foregroundColor: buttonFg,
        backgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.pressed)) return exact.buttonPressed;
          if (states.contains(WidgetState.selected)) return exact.buttonToggled;
          if (states.contains(WidgetState.hovered)) return exact.buttonHover;
          return Colors.transparent;
        }),
        overlayColor: WidgetStateProperty.all(Colors.transparent),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.selected)) return exact.buttonToggled;
        return Colors.transparent;
      }),
      checkColor: WidgetStateProperty.all(exact.selectedItemText),
      side: BorderSide(color: exact.outlineColor, width: 1.5),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.selected)) return exact.accentColor;
        return exact.secondaryText;
      }),
      trackColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.selected)) return exact.buttonToggled;
        return exact.buttonNormal;
      }),
      trackOutlineColor: WidgetStateProperty.all(exact.outlineColor),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: exact.fieldBackground,
      hintStyle: TextStyle(color: exact.secondaryText),
      labelStyle: TextStyle(color: exact.secondaryText),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6.0),
        borderSide: BorderSide(color: exact.outlineColor, width: 1.0),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6.0),
        borderSide: BorderSide(color: exact.accentColor, width: 1.5),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6.0),
        borderSide: BorderSide(color: exact.outlineColor.withValues(alpha: 0.45), width: 1.0),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: exact.primaryText,
      unselectedLabelColor: exact.secondaryText,
      indicatorColor: exact.accentColor,
      dividerColor: exact.outlineColor,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: exact.buttonNormal,
      selectedColor: exact.buttonToggled,
      labelStyle: TextStyle(color: exact.buttonText),
      side: BorderSide(color: exact.outlineColor),
    ),
    listTileTheme: ListTileThemeData(
      textColor: exact.primaryText,
      iconColor: exact.secondaryText,
      selectedColor: exact.selectedItemText,
    ),
    extensions: [
      SemanticColors(
        successButton: exact.actionExecuteColor,
        infoButton: exact.actionInfoColor,
        warningButton: exact.actionDangerColor,
        installedItemTint: exact.installedItemTint,
      ),
      exact,
    ],
  );
}

/// Custom semantic colors that are not part of the standard Material ColorScheme.
class SemanticColors extends ThemeExtension<SemanticColors> {
  final Color successButton;
  final Color infoButton;
  final Color warningButton;
  final Color installedItemTint;

  const SemanticColors({
    required this.successButton,
    required this.infoButton,
    required this.warningButton,
    required this.installedItemTint,
  });

  @override
  ThemeExtension<SemanticColors> copyWith({
    Color? successButton,
    Color? infoButton,
    Color? warningButton,
    Color? installedItemTint,
  }) {
    return SemanticColors(
      successButton: successButton ?? this.successButton,
      infoButton: infoButton ?? this.infoButton,
      warningButton: warningButton ?? this.warningButton,
      installedItemTint: installedItemTint ?? this.installedItemTint,
    );
  }

  @override
  ThemeExtension<SemanticColors> lerp(covariant ThemeExtension<SemanticColors>? other, double t) {
    if (other is! SemanticColors) return this;
    return SemanticColors(
      successButton: Color.lerp(successButton, other.successButton, t)!,
      infoButton: Color.lerp(infoButton, other.infoButton, t)!,
      warningButton: Color.lerp(warningButton, other.warningButton, t)!,
      installedItemTint: Color.lerp(installedItemTint, other.installedItemTint, t)!,
    );
  }
}
