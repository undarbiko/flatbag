import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'theme_surface_spec.dart';

/// Base geometry shape for buttons, cards, and interactive surfaces.
enum StyleComponentShape {
  rectangle('Rectangle'),
  rounded('Rounded'),
  pill('Pill'),
  beveled('Beveled (Cut Corners)');

  final String label;
  const StyleComponentShape(this.label);

  static StyleComponentShape fromName(String? value, {StyleComponentShape fallback = StyleComponentShape.rounded}) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// 3D edge bevel treatment painted along component perimeters.
enum StyleBevelType {
  none('None'),
  raised('Raised'),
  sunken('Sunken'),
  etched('Etched'),
  soft('Soft');

  final String label;
  const StyleBevelType(this.label);

  static StyleBevelType fromName(String? value, {StyleBevelType fallback = StyleBevelType.none}) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Primary light source direction for bevel highlights and glossy sheen.
enum StyleLightDirection {
  topLeft('Top Left'),
  top('Top'),
  topRight('Top Right'),
  left('Left'),
  bottom('Bottom');

  final String label;
  const StyleLightDirection(this.label);

  static StyleLightDirection fromName(String? value, {StyleLightDirection fallback = StyleLightDirection.topLeft}) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Drop shadow casting direction for elevated surfaces.
enum StyleShadowDirection {
  topLeft('Top Left', -1.0, -1.0),
  top('Top', 0.0, -1.0),
  topRight('Top Right', 1.0, -1.0),
  left('Left', -1.0, 0.0),
  center('Center', 0.0, 0.0),
  right('Right', 1.0, 0.0),
  bottomLeft('Bottom Left', -1.0, 1.0),
  bottom('Bottom', 0.0, 1.0),
  bottomRight('Bottom Right', 1.0, 1.0);

  final String label;
  final double dx;
  final double dy;
  const StyleShadowDirection(this.label, this.dx, this.dy);

  static StyleShadowDirection fromName(
    String? value, {
    StyleShadowDirection fallback = StyleShadowDirection.bottom,
  }) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Visual rendering mode for the window title bar.
enum StyleTitleBarMode {
  standard('Standard Solid'),
  gradient('Horizontal Gradient'),
  glossy('Glossy Bar'),
  beosTab('BeOS Tab');

  final String label;
  const StyleTitleBarMode(this.label);

  static StyleTitleBarMode fromName(String? value, {StyleTitleBarMode fallback = StyleTitleBarMode.standard}) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Global font family choice applied across the application by [AppStyleTheme].
enum StyleFontFamily {
  system('System Default', null),
  sans('Sans-Serif', 'sans-serif'),
  serif('Serif', 'serif'),
  monospace('Monospace', 'monospace');

  final String label;
  final String? familyName;
  const StyleFontFamily(this.label, this.familyName);

  static StyleFontFamily fromName(String? value, {StyleFontFamily fallback = StyleFontFamily.system}) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Alignment of the title text inside the window title bar.
enum StyleTitleAlignment {
  left('Left'),
  center('Center');

  final String label;
  const StyleTitleAlignment(this.label);

  static StyleTitleAlignment fromName(String? value, {StyleTitleAlignment fallback = StyleTitleAlignment.left}) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Geometric shape of window frame buttons (minimize, maximize, close).
enum StyleFrameButtonShape {
  circle('Circle'),
  square('Square'),
  roundedSquare('Rounded Square'),
  rectangle('Rectangle');

  final String label;
  const StyleFrameButtonShape(this.label);

  static StyleFrameButtonShape fromName(
    String? value, {
    StyleFrameButtonShape fallback = StyleFrameButtonShape.roundedSquare,
  }) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Placement of window frame buttons along the title bar.
enum StyleFrameButtonPlacement {
  right('Right'),
  left('Left'),
  split('Split (BeOS)');

  final String label;
  const StyleFrameButtonPlacement(this.label);

  static StyleFrameButtonPlacement fromName(
    String? value, {
    StyleFrameButtonPlacement fallback = StyleFrameButtonPlacement.right,
  }) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Ordering of window frame buttons inside their group.
enum StyleFrameButtonOrder {
  minMaxClose('Minimize - Maximize - Close'),
  closeMinMax('Close - Minimize - Maximize'),
  closeMaxMin('Close - Maximize - Minimize'),
  maxMinClose('Maximize - Minimize - Close');

  final String label;
  const StyleFrameButtonOrder(this.label);

  static StyleFrameButtonOrder fromName(
    String? value, {
    StyleFrameButtonOrder fallback = StyleFrameButtonOrder.minMaxClose,
  }) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Vertical positioning of window frame buttons within the title bar.
enum StyleFrameButtonVAlign {
  top('Top'),
  center('Center'),
  bottom('Bottom');

  final String label;
  const StyleFrameButtonVAlign(this.label);

  CrossAxisAlignment get crossAxisAlignment {
    switch (this) {
      case StyleFrameButtonVAlign.top:
        return CrossAxisAlignment.start;
      case StyleFrameButtonVAlign.center:
        return CrossAxisAlignment.center;
      case StyleFrameButtonVAlign.bottom:
        return CrossAxisAlignment.end;
    }
  }

  static StyleFrameButtonVAlign fromName(
    String? value, {
    StyleFrameButtonVAlign fallback = StyleFrameButtonVAlign.center,
  }) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Complete geometry, lighting, spacing, and window chrome definition for a FlatBag interface style.
class AppStyleTheme {
  final String id;
  final String name;
  final bool isBuiltIn;
  final String? linkedColorThemeId;

  // Component geometry & borders
  final StyleComponentShape componentShape;
  final double buttonCornerRadius;
  final double cardCornerRadius;
  final double fieldCornerRadius;
  final double dialogCornerRadius;
  final double borderThickness;
  final double windowBorderThickness;

  // Surface opacity, shadows, lighting, bevel & dithering
  final double surfaceOpacity;
  final double shadowAmount;
  final double shadowBlur;
  final StyleShadowDirection shadowDirection;
  final bool neumorphicDualShadows;
  final double glossiness;
  final StyleLightDirection lightDirection;
  final StyleBevelType bevelStyle;
  final double bevelDepth;
  final double dithering;

  // Spacing
  final double internalPadding;
  final double elementMargin;

  // Window title bar & frame buttons
  final double titleBarHeight;
  final StyleTitleBarMode titleBarStyle;
  final double windowCornerRadius;
  final StyleTitleAlignment titleAlignment;
  final StyleFrameButtonShape frameButtonShape;
  final StyleFrameButtonPlacement frameButtonPlacement;
  final StyleFrameButtonOrder frameButtonOrder;
  final double frameButtonSize;
  final double frameButtonSpacing;
  final double frameButtonGapBeforeClose;
  final StyleFrameButtonVAlign frameButtonVerticalAlign;
  final bool frameButtonIconOnHoverOnly;

  // Extended window & dedicated control styles
  final bool enableBeosCutout;
  final bool headerShowBottomSeparator;
  final double headerSeparatorWidth;
  final RegionBorderType headerSeparatorType;
  final PopupTabStyle popupTabStyle;
  final InputLabelPlacement inputLabelPlacement;
  final InputSizeFactor inputSizeFactor;
  final PageSelectorStyle pageSelectorStyle;
  final StyleFontFamily fontFamily;
  final bool highContrastMode;
  final Map<ThemeRegionId, RegionStyleSpec> regionStyles;

  const AppStyleTheme({
    required this.id,
    required this.name,
    this.isBuiltIn = false,
    this.linkedColorThemeId,
    this.componentShape = StyleComponentShape.rounded,
    this.buttonCornerRadius = 8.0,
    this.cardCornerRadius = 10.0,
    this.fieldCornerRadius = 8.0,
    this.dialogCornerRadius = 14.0,
    this.borderThickness = 1.0,
    this.windowBorderThickness = 1.0,
    this.surfaceOpacity = 1.0,
    this.shadowAmount = 0.08,
    this.shadowBlur = 4.0,
    this.shadowDirection = StyleShadowDirection.bottom,
    this.neumorphicDualShadows = false,
    this.glossiness = 0.0,
    this.lightDirection = StyleLightDirection.topLeft,
    this.bevelStyle = StyleBevelType.none,
    this.bevelDepth = 0.0,
    this.dithering = 0.0,
    this.internalPadding = 10.0,
    this.elementMargin = 8.0,
    this.titleBarHeight = 40.0,
    this.titleBarStyle = StyleTitleBarMode.standard,
    this.windowCornerRadius = 0.0,
    this.titleAlignment = StyleTitleAlignment.left,
    this.frameButtonShape = StyleFrameButtonShape.roundedSquare,
    this.frameButtonPlacement = StyleFrameButtonPlacement.right,
    this.frameButtonOrder = StyleFrameButtonOrder.minMaxClose,
    this.frameButtonSize = 30.0,
    this.frameButtonSpacing = 2.0,
    this.frameButtonGapBeforeClose = 0.0,
    this.frameButtonVerticalAlign = StyleFrameButtonVAlign.center,
    this.frameButtonIconOnHoverOnly = false,
    this.enableBeosCutout = false,
    this.headerShowBottomSeparator = true,
    this.headerSeparatorWidth = 1.0,
    this.headerSeparatorType = RegionBorderType.solid,
    this.popupTabStyle = PopupTabStyle.underline,
    this.inputLabelPlacement = InputLabelPlacement.onOutline,
    this.inputSizeFactor = InputSizeFactor.normal,
    this.pageSelectorStyle = PageSelectorStyle.pill,
    this.fontFamily = StyleFontFamily.system,
    this.highContrastMode = false,
    this.regionStyles = const {},
  });

  bool get isDefault => id == BuiltInStyleThemes.defaultId;

  /// Resolves the component shape for [region], honoring any region-specific shape override.
  StyleComponentShape resolveRegionShape(ThemeRegionId region) {
    final overrideName = regionStyles[region]?.shapeOverrideName;
    if (overrideName != null && overrideName.isNotEmpty) {
      return StyleComponentShape.fromName(overrideName, fallback: componentShape);
    }
    return componentShape;
  }

  /// Resolves the concrete [RegionStyleSpec] for [region], falling back to sensible
  /// theme-wide defaults derived from global style settings when not explicitly overridden.
  RegionStyleSpec resolveRegion(ThemeRegionId region) {
    final override = regionStyles[region];
    if (override != null) return override;

    final RegionBorderType defaultBorderType = switch (bevelStyle) {
      StyleBevelType.raised => RegionBorderType.bevelRaised,
      StyleBevelType.sunken => RegionBorderType.bevelSunken,
      StyleBevelType.etched => RegionBorderType.etched,
      StyleBevelType.none || StyleBevelType.soft =>
        borderThickness <= 0.01 ? RegionBorderType.none : RegionBorderType.solid,
    };

    switch (region) {
      case ThemeRegionId.windowFrame:
        return RegionStyleSpec(
          surface: const SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            showTop: windowBorderThickness > 0.01,
            showRight: windowBorderThickness > 0.01,
            showBottom: windowBorderThickness > 0.01,
            showLeft: windowBorderThickness > 0.01,
            type: windowBorderThickness <= 0.01 ? RegionBorderType.none : RegionBorderType.solid,
            width: windowBorderThickness,
            cornerRadius: windowCornerRadius,
          ),
        );
      case ThemeRegionId.header:
        final SurfaceFillType headerFill = switch (titleBarStyle) {
          StyleTitleBarMode.standard => SurfaceFillType.solid,
          StyleTitleBarMode.gradient => SurfaceFillType.linearGradient,
          StyleTitleBarMode.glossy => SurfaceFillType.glossy,
          StyleTitleBarMode.beosTab => SurfaceFillType.linearGradient,
        };
        return RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: headerFill,
            direction: SurfaceGradientDirection.leftToRight,
            stop1: 0.0,
            stop2: 100.0,
            useColor2: titleBarStyle != StyleTitleBarMode.standard,
            useColor3: false,
          ),
          border: BorderStyleSpec(
            showTop: !isDefault && bevelStyle != StyleBevelType.none,
            showRight: false,
            showBottom: false,
            showLeft: false,
            type: bevelStyle != StyleBevelType.none ? RegionBorderType.bevelRaised : RegionBorderType.none,
            width: bevelStyle != StyleBevelType.none ? 1.0 : 0.0,
            cornerRadius: windowCornerRadius,
          ),
        );
      case ThemeRegionId.actionsBar:
        return RegionStyleSpec(
          surface: const SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            showTop: false,
            showRight: false,
            showBottom: !isDefault,
            showLeft: false,
            type: isDefault ? RegionBorderType.none : RegionBorderType.solid,
            width: isDefault ? 0.0 : borderThickness.clamp(0.5, 3.0),
            cornerRadius: 0.0,
          ),
        );
      case ThemeRegionId.subToolbar:
        return RegionStyleSpec(
          surface: const SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            showTop: false,
            showRight: false,
            showBottom: true,
            showLeft: false,
            type: RegionBorderType.solid,
            width: isDefault ? 1.0 : borderThickness.clamp(0.5, 3.0),
            cornerRadius: 0.0,
          ),
        );
      case ThemeRegionId.sidebar:
        return RegionStyleSpec(
          surface: const SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            showTop: false,
            showRight: true,
            showBottom: false,
            showLeft: false,
            type: RegionBorderType.solid,
            width: isDefault ? 1.0 : borderThickness.clamp(0.5, 3.0),
            cornerRadius: 0.0,
          ),
        );
      case ThemeRegionId.pageSelector:
        return RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: !isDefault && glossiness >= 0.35 ? SurfaceFillType.glossy : SurfaceFillType.solid,
          ),
          border: BorderStyleSpec(
            showTop: !isDefault,
            showRight: !isDefault,
            showBottom: !isDefault,
            showLeft: !isDefault,
            type: isDefault ? RegionBorderType.none : defaultBorderType,
            width: isDefault ? 0.0 : borderThickness,
            cornerRadius: buttonCornerRadius,
          ),
        );
      case ThemeRegionId.statusBar:
        return RegionStyleSpec(
          surface: const SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            showTop: true,
            showRight: false,
            showBottom: false,
            showLeft: false,
            type: RegionBorderType.solid,
            width: isDefault ? 1.0 : borderThickness.clamp(0.5, 3.0),
            cornerRadius: 0.0,
          ),
        );
      case ThemeRegionId.popup:
        return RegionStyleSpec(
          surface: const SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            showTop: true,
            showRight: true,
            showBottom: true,
            showLeft: true,
            type: isDefault ? RegionBorderType.solid : defaultBorderType,
            width: isDefault ? 1.0 : borderThickness,
            cornerRadius: dialogCornerRadius,
          ),
        );
      case ThemeRegionId.popupHeader:
        return RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: !isDefault && titleBarStyle == StyleTitleBarMode.glossy
                ? SurfaceFillType.glossy
                : (!isDefault && titleBarStyle == StyleTitleBarMode.gradient
                    ? SurfaceFillType.linearGradient
                    : SurfaceFillType.solid),
            direction: SurfaceGradientDirection.leftToRight,
            useColor2: !isDefault && titleBarStyle != StyleTitleBarMode.standard,
          ),
          border: BorderStyleSpec(
            showTop: false,
            showRight: false,
            showBottom: true,
            showLeft: false,
            type: RegionBorderType.solid,
            width: isDefault ? 1.0 : borderThickness.clamp(0.5, 3.0),
            cornerRadius: 0.0,
          ),
        );
      case ThemeRegionId.input:
        final inputBorderType = !isDefault && bevelStyle == StyleBevelType.raised
            ? RegionBorderType.bevelSunken
            : (isDefault ? RegionBorderType.solid : defaultBorderType);
        return RegionStyleSpec(
          surface: const SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            showTop: true,
            showRight: true,
            showBottom: true,
            showLeft: true,
            type: inputBorderType,
            width: isDefault ? 1.0 : borderThickness,
            cornerRadius: fieldCornerRadius,
          ),
        );
      case ThemeRegionId.button:
      case ThemeRegionId.actionButton:
      case ThemeRegionId.askWebButton:
        return RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: !isDefault && glossiness >= 0.35 ? SurfaceFillType.glossy : SurfaceFillType.solid,
          ),
          border: BorderStyleSpec(
            showTop: true,
            showRight: true,
            showBottom: true,
            showLeft: true,
            type: isDefault ? RegionBorderType.solid : defaultBorderType,
            width: isDefault ? 1.0 : borderThickness,
            cornerRadius: buttonCornerRadius,
          ),
        );
      case ThemeRegionId.frameButton:
        return RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: !isDefault && glossiness >= 0.40 ? SurfaceFillType.glossy : SurfaceFillType.solid,
          ),
          border: BorderStyleSpec(
            showTop: !isDefault && bevelStyle != StyleBevelType.none,
            showRight: !isDefault && bevelStyle != StyleBevelType.none,
            showBottom: !isDefault && bevelStyle != StyleBevelType.none,
            showLeft: !isDefault && bevelStyle != StyleBevelType.none,
            type: !isDefault && bevelStyle != StyleBevelType.none ? defaultBorderType : RegionBorderType.none,
            width: !isDefault && bevelStyle != StyleBevelType.none ? 1.2 : 0.0,
            cornerRadius: frameButtonShape == StyleFrameButtonShape.roundedSquare ? 4.0 : 0.0,
          ),
        );
      case ThemeRegionId.logsPage:
        return RegionStyleSpec(
          surface: const SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            showTop: !isDefault,
            showRight: !isDefault,
            showBottom: !isDefault,
            showLeft: !isDefault,
            type: !isDefault && bevelStyle == StyleBevelType.raised
                ? RegionBorderType.bevelSunken
                : (isDefault ? RegionBorderType.none : RegionBorderType.solid),
            width: isDefault ? 0.0 : borderThickness,
            cornerRadius: fieldCornerRadius,
          ),
        );
      case ThemeRegionId.settingsPage:
        return RegionStyleSpec(
          surface: const SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            showTop: false,
            showRight: false,
            showBottom: true,
            showLeft: false,
            type: RegionBorderType.solid,
            width: isDefault ? 1.0 : borderThickness.clamp(0.5, 2.5),
            cornerRadius: cardCornerRadius,
          ),
        );
      case ThemeRegionId.listItem:
      case ThemeRegionId.listItemSelected:
      case ThemeRegionId.gridItem:
      case ThemeRegionId.gridItemSelected:
        return RegionStyleSpec(
          surface: const SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            showTop: true,
            showRight: true,
            showBottom: true,
            showLeft: true,
            type: isDefault ? RegionBorderType.solid : defaultBorderType,
            width: isDefault ? 1.0 : borderThickness,
            cornerRadius: isDefault ? 12.0 : cardCornerRadius,
          ),
        );
      case ThemeRegionId.iconItem:
        return RegionStyleSpec(
          surface: const SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            showTop: false,
            showRight: false,
            showBottom: false,
            showLeft: false,
            type: RegionBorderType.none,
            width: 0.0,
            cornerRadius: isDefault ? 8.0 : cardCornerRadius,
          ),
        );
      case ThemeRegionId.iconItemSelected:
        return RegionStyleSpec(
          surface: const SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            showTop: true,
            showRight: true,
            showBottom: true,
            showLeft: true,
            type: isDefault ? RegionBorderType.solid : defaultBorderType,
            width: isDefault ? 1.0 : borderThickness,
            cornerRadius: isDefault ? 8.0 : cardCornerRadius,
          ),
        );
    }
  }

  /// Resolves an effective corner radius taking [componentShape] into account.
  double resolveCornerRadius(double requestedRadius, {bool allowStadium = false}) {
    switch (componentShape) {
      case StyleComponentShape.rectangle:
        return 0.0;
      case StyleComponentShape.pill:
        if (allowStadium) {
          return requestedRadius <= 0 ? 16.0 : requestedRadius.clamp(12.0, 28.0);
        }
        return requestedRadius.clamp(6.0, 18.0);
      case StyleComponentShape.rounded:
      case StyleComponentShape.beveled:
        return requestedRadius.clamp(0.0, 24.0);
    }
  }

  /// Builds a Flutter [ShapeBorder] matching [componentShape] and [radius].
  /// When [componentShape] is [StyleComponentShape.pill], `StadiumBorder` is used only when
  /// [allowStadium] is `true` (single-line controls like buttons and compact triggers); taller
  /// containers (cards, dialogs, dropdown popups) use a rounded rectangle so content is not clipped into an oval.
  ShapeBorder buildShapeBorder({
    required double radius,
    BorderSide side = BorderSide.none,
    bool allowStadium = false,
  }) {
    final effectiveRadius = resolveCornerRadius(radius, allowStadium: allowStadium);
    switch (componentShape) {
      case StyleComponentShape.rectangle:
        return RoundedRectangleBorder(borderRadius: BorderRadius.zero, side: side);
      case StyleComponentShape.rounded:
        return RoundedRectangleBorder(borderRadius: BorderRadius.circular(effectiveRadius), side: side);
      case StyleComponentShape.pill:
        return allowStadium
            ? StadiumBorder(side: side)
            : RoundedRectangleBorder(borderRadius: BorderRadius.circular(effectiveRadius), side: side);
      case StyleComponentShape.beveled:
        return BeveledRectangleBorder(borderRadius: BorderRadius.circular(effectiveRadius), side: side);
    }
  }

  /// Computes directional shadow offset scaled by [shadowAmount].
  Offset get shadowOffset {
    if (shadowAmount <= 0.001) return Offset.zero;
    final distance = 1.5 + shadowAmount * 4.5;
    return Offset(shadowDirection.dx * distance, shadowDirection.dy * distance);
  }

  /// Builds drop shadows for elevated components when [shadowAmount] > 0.
  /// When [neumorphicDualShadows] is true, emits both an opposing light-side
  /// highlight shadow (using [highlightColor] or white) and a soft drop shadow
  /// (using [shadowColor] or black) for tactile ceramic/neumorphic depth.
  List<BoxShadow> buildShadows({
    double scale = 1.0,
    Color? highlightColor,
    Color? shadowColor,
  }) {
    final effectiveAmount = (shadowAmount * scale).clamp(0.0, 1.0);
    if (effectiveAmount <= 0.001) return const [];
    final offset = shadowOffset * scale;
    final blur = (shadowBlur * scale).clamp(0.0, 32.0);
    if (neumorphicDualShadows) {
      final baseShadow = shadowColor ?? Colors.black;
      final baseHighlight = highlightColor ?? Colors.white;
      final darkAlpha = (0.08 + effectiveAmount * 0.28).clamp(0.0, 0.42);
      final lightAlpha = (0.45 + effectiveAmount * 0.45).clamp(0.0, 0.92);
      final effectiveOffset = offset == Offset.zero ? const Offset(2.5, 2.5) * scale : offset;
      return [
        BoxShadow(
          color: baseShadow.withValues(alpha: darkAlpha),
          blurRadius: blur,
          offset: effectiveOffset,
        ),
        BoxShadow(
          color: baseHighlight.withValues(alpha: lightAlpha),
          blurRadius: blur,
          offset: -effectiveOffset,
        ),
      ];
    }
    return [
      BoxShadow(
        color: Colors.black.withValues(alpha: (0.08 + effectiveAmount * 0.34).clamp(0.0, 0.55)),
        blurRadius: blur,
        offset: offset,
      ),
    ];
  }

  AppStyleTheme copyWith({
    String? id,
    String? name,
    bool? isBuiltIn,
    String? linkedColorThemeId,
    bool clearLinkedColorTheme = false,
    StyleComponentShape? componentShape,
    double? buttonCornerRadius,
    double? cardCornerRadius,
    double? fieldCornerRadius,
    double? dialogCornerRadius,
    double? borderThickness,
    double? windowBorderThickness,
    double? surfaceOpacity,
    double? shadowAmount,
    double? shadowBlur,
    StyleShadowDirection? shadowDirection,
    bool? neumorphicDualShadows,
    double? glossiness,
    StyleLightDirection? lightDirection,
    StyleBevelType? bevelStyle,
    double? bevelDepth,
    double? dithering,
    double? internalPadding,
    double? elementMargin,
    double? titleBarHeight,
    StyleTitleBarMode? titleBarStyle,
    double? windowCornerRadius,
    StyleTitleAlignment? titleAlignment,
    StyleFrameButtonShape? frameButtonShape,
    StyleFrameButtonPlacement? frameButtonPlacement,
    StyleFrameButtonOrder? frameButtonOrder,
    double? frameButtonSize,
    double? frameButtonSpacing,
    double? frameButtonGapBeforeClose,
    StyleFrameButtonVAlign? frameButtonVerticalAlign,
    bool? frameButtonIconOnHoverOnly,
    bool? enableBeosCutout,
    bool? headerShowBottomSeparator,
    double? headerSeparatorWidth,
    RegionBorderType? headerSeparatorType,
    PopupTabStyle? popupTabStyle,
    InputLabelPlacement? inputLabelPlacement,
    InputSizeFactor? inputSizeFactor,
    PageSelectorStyle? pageSelectorStyle,
    StyleFontFamily? fontFamily,
    bool? highContrastMode,
    Map<ThemeRegionId, RegionStyleSpec>? regionStyles,
  }) {
    return AppStyleTheme(
      id: id ?? this.id,
      name: name ?? this.name,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      linkedColorThemeId: clearLinkedColorTheme ? null : (linkedColorThemeId ?? this.linkedColorThemeId),
      componentShape: componentShape ?? this.componentShape,
      buttonCornerRadius: buttonCornerRadius ?? this.buttonCornerRadius,
      cardCornerRadius: cardCornerRadius ?? this.cardCornerRadius,
      fieldCornerRadius: fieldCornerRadius ?? this.fieldCornerRadius,
      dialogCornerRadius: dialogCornerRadius ?? this.dialogCornerRadius,
      borderThickness: borderThickness ?? this.borderThickness,
      windowBorderThickness: windowBorderThickness ?? this.windowBorderThickness,
      surfaceOpacity: surfaceOpacity ?? this.surfaceOpacity,
      shadowAmount: shadowAmount ?? this.shadowAmount,
      shadowBlur: shadowBlur ?? this.shadowBlur,
      shadowDirection: shadowDirection ?? this.shadowDirection,
      neumorphicDualShadows: neumorphicDualShadows ?? this.neumorphicDualShadows,
      glossiness: glossiness ?? this.glossiness,
      lightDirection: lightDirection ?? this.lightDirection,
      bevelStyle: bevelStyle ?? this.bevelStyle,
      bevelDepth: bevelDepth ?? this.bevelDepth,
      dithering: dithering ?? this.dithering,
      internalPadding: internalPadding ?? this.internalPadding,
      elementMargin: elementMargin ?? this.elementMargin,
      titleBarHeight: titleBarHeight ?? this.titleBarHeight,
      titleBarStyle: titleBarStyle ?? this.titleBarStyle,
      windowCornerRadius: windowCornerRadius ?? this.windowCornerRadius,
      titleAlignment: titleAlignment ?? this.titleAlignment,
      frameButtonShape: frameButtonShape ?? this.frameButtonShape,
      frameButtonPlacement: frameButtonPlacement ?? this.frameButtonPlacement,
      frameButtonOrder: frameButtonOrder ?? this.frameButtonOrder,
      frameButtonSize: frameButtonSize ?? this.frameButtonSize,
      frameButtonSpacing: frameButtonSpacing ?? this.frameButtonSpacing,
      frameButtonGapBeforeClose: frameButtonGapBeforeClose ?? this.frameButtonGapBeforeClose,
      frameButtonVerticalAlign: frameButtonVerticalAlign ?? this.frameButtonVerticalAlign,
      frameButtonIconOnHoverOnly: frameButtonIconOnHoverOnly ?? this.frameButtonIconOnHoverOnly,
      enableBeosCutout: enableBeosCutout ?? this.enableBeosCutout,
      headerShowBottomSeparator: headerShowBottomSeparator ?? this.headerShowBottomSeparator,
      headerSeparatorWidth: headerSeparatorWidth ?? this.headerSeparatorWidth,
      headerSeparatorType: headerSeparatorType ?? this.headerSeparatorType,
      popupTabStyle: popupTabStyle ?? this.popupTabStyle,
      inputLabelPlacement: inputLabelPlacement ?? this.inputLabelPlacement,
      inputSizeFactor: inputSizeFactor ?? this.inputSizeFactor,
      pageSelectorStyle: pageSelectorStyle ?? this.pageSelectorStyle,
      fontFamily: fontFamily ?? this.fontFamily,
      highContrastMode: highContrastMode ?? this.highContrastMode,
      regionStyles: regionStyles ?? this.regionStyles,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'linkedColorThemeId': linkedColorThemeId,
    'componentShape': componentShape.name,
    'buttonCornerRadius': buttonCornerRadius,
    'cardCornerRadius': cardCornerRadius,
    'fieldCornerRadius': fieldCornerRadius,
    'dialogCornerRadius': dialogCornerRadius,
    'borderThickness': borderThickness,
    'windowBorderThickness': windowBorderThickness,
    'surfaceOpacity': surfaceOpacity,
    'shadowAmount': shadowAmount,
    'shadowBlur': shadowBlur,
    'shadowDirection': shadowDirection.name,
    'neumorphicDualShadows': neumorphicDualShadows,
    'glossiness': glossiness,
    'lightDirection': lightDirection.name,
    'bevelStyle': bevelStyle.name,
    'bevelDepth': bevelDepth,
    'dithering': dithering,
    'internalPadding': internalPadding,
    'elementMargin': elementMargin,
    'titleBarHeight': titleBarHeight,
    'titleBarStyle': titleBarStyle.name,
    'windowCornerRadius': windowCornerRadius,
    'titleAlignment': titleAlignment.name,
    'frameButtonShape': frameButtonShape.name,
    'frameButtonPlacement': frameButtonPlacement.name,
    'frameButtonOrder': frameButtonOrder.name,
    'frameButtonSize': frameButtonSize,
    'frameButtonSpacing': frameButtonSpacing,
    'frameButtonGapBeforeClose': frameButtonGapBeforeClose,
    'frameButtonVerticalAlign': frameButtonVerticalAlign.name,
    'frameButtonIconOnHoverOnly': frameButtonIconOnHoverOnly,
    'enableBeosCutout': enableBeosCutout,
    'headerShowBottomSeparator': headerShowBottomSeparator,
    'headerSeparatorWidth': headerSeparatorWidth,
    'headerSeparatorType': headerSeparatorType.name,
    'popupTabStyle': popupTabStyle.name,
    'inputLabelPlacement': inputLabelPlacement.name,
    'inputSizeFactor': inputSizeFactor.name,
    'pageSelectorStyle': pageSelectorStyle.name,
    'fontFamily': fontFamily.name,
    'highContrastMode': highContrastMode,
    if (regionStyles.isNotEmpty)
      'regionStyles': {
        for (final entry in regionStyles.entries) entry.key.name: entry.value.toJson(),
      },
  };

  factory AppStyleTheme.fromJson(Map<String, dynamic> json) {
    final fallback = BuiltInStyleThemes.defaultStyle;

    double readDouble(String key, double defaultValue, double min, double max) {
      final raw = json[key];
      if (raw is num) {
        return raw.toDouble().clamp(min, max);
      }
      return defaultValue;
    }

    final parsedRegionStyles = <ThemeRegionId, RegionStyleSpec>{};
    final rawRegions = json['regionStyles'];
    if (rawRegions is Map) {
      for (final entry in rawRegions.entries) {
        final regionId = ThemeRegionId.fromName(entry.key?.toString());
        if (regionId != null && entry.value is Map) {
          parsedRegionStyles[regionId] = RegionStyleSpec.fromJson(Map<String, dynamic>.from(entry.value as Map));
        }
      }
    }

    final rawLinked = json['linkedColorThemeId']?.toString().trim();
    return AppStyleTheme(
      id: (json['id']?.toString().trim().isNotEmpty ?? false)
          ? json['id'].toString().trim()
          : 'custom_style_${DateTime.now().microsecondsSinceEpoch}',
      name: (json['name']?.toString().trim().isNotEmpty ?? false) ? json['name'].toString().trim() : 'Custom Style',
      isBuiltIn: false,
      linkedColorThemeId: (rawLinked != null && rawLinked.isNotEmpty) ? rawLinked : null,
      componentShape: StyleComponentShape.fromName(json['componentShape']?.toString(), fallback: fallback.componentShape),
      buttonCornerRadius: readDouble('buttonCornerRadius', fallback.buttonCornerRadius, 0.0, 24.0),
      cardCornerRadius: readDouble('cardCornerRadius', fallback.cardCornerRadius, 0.0, 24.0),
      fieldCornerRadius: readDouble('fieldCornerRadius', fallback.fieldCornerRadius, 0.0, 24.0),
      dialogCornerRadius: readDouble('dialogCornerRadius', fallback.dialogCornerRadius, 0.0, 24.0),
      borderThickness: readDouble('borderThickness', fallback.borderThickness, 0.0, 4.0),
      windowBorderThickness: readDouble('windowBorderThickness', fallback.windowBorderThickness, 0.0, 6.0),
      surfaceOpacity: readDouble('surfaceOpacity', fallback.surfaceOpacity, 0.60, 1.0),
      shadowAmount: readDouble('shadowAmount', fallback.shadowAmount, 0.0, 1.0),
      shadowBlur: readDouble('shadowBlur', fallback.shadowBlur, 0.0, 24.0),
      shadowDirection: StyleShadowDirection.fromName(
        json['shadowDirection']?.toString(),
        fallback: fallback.shadowDirection,
      ),
      neumorphicDualShadows: json['neumorphicDualShadows'] == true,
      glossiness: readDouble('glossiness', fallback.glossiness, 0.0, 1.0),
      lightDirection: StyleLightDirection.fromName(
        json['lightDirection']?.toString(),
        fallback: fallback.lightDirection,
      ),
      bevelStyle: StyleBevelType.fromName(json['bevelStyle']?.toString(), fallback: fallback.bevelStyle),
      bevelDepth: readDouble('bevelDepth', fallback.bevelDepth, 0.0, 4.0),
      dithering: readDouble('dithering', fallback.dithering, 0.0, 1.0),
      internalPadding: readDouble('internalPadding', fallback.internalPadding, 4.0, 20.0),
      elementMargin: readDouble('elementMargin', fallback.elementMargin, 2.0, 16.0),
      titleBarHeight: readDouble('titleBarHeight', fallback.titleBarHeight, 32.0, 48.0),
      titleBarStyle: StyleTitleBarMode.fromName(json['titleBarStyle']?.toString(), fallback: fallback.titleBarStyle),
      windowCornerRadius: readDouble('windowCornerRadius', fallback.windowCornerRadius, 0.0, 18.0),
      titleAlignment: StyleTitleAlignment.fromName(
        json['titleAlignment']?.toString(),
        fallback: fallback.titleAlignment,
      ),
      frameButtonShape: StyleFrameButtonShape.fromName(
        json['frameButtonShape']?.toString(),
        fallback: fallback.frameButtonShape,
      ),
      frameButtonPlacement: StyleFrameButtonPlacement.fromName(
        json['frameButtonPlacement']?.toString(),
        fallback: fallback.frameButtonPlacement,
      ),
      frameButtonOrder: StyleFrameButtonOrder.fromName(
        json['frameButtonOrder']?.toString(),
        fallback: fallback.frameButtonOrder,
      ),
      frameButtonSize: readDouble('frameButtonSize', fallback.frameButtonSize, 14.0, 36.0),
      frameButtonSpacing: readDouble('frameButtonSpacing', fallback.frameButtonSpacing, 0.0, 12.0),
      frameButtonGapBeforeClose: readDouble('frameButtonGapBeforeClose', fallback.frameButtonGapBeforeClose, 0.0, 12.0),
      frameButtonVerticalAlign: StyleFrameButtonVAlign.fromName(
        json['frameButtonVerticalAlign']?.toString(),
        fallback: fallback.frameButtonVerticalAlign,
      ),
      frameButtonIconOnHoverOnly: json['frameButtonIconOnHoverOnly'] == true,
      enableBeosCutout: json['enableBeosCutout'] ?? fallback.enableBeosCutout,
      headerShowBottomSeparator: json['headerShowBottomSeparator'] ?? fallback.headerShowBottomSeparator,
      headerSeparatorWidth: readDouble('headerSeparatorWidth', fallback.headerSeparatorWidth, 0.0, 4.0),
      headerSeparatorType: RegionBorderType.fromName(
        json['headerSeparatorType']?.toString(),
        fallback: fallback.headerSeparatorType,
      ),
      popupTabStyle: PopupTabStyle.fromName(json['popupTabStyle']?.toString(), fallback: fallback.popupTabStyle),
      inputLabelPlacement: InputLabelPlacement.fromName(
        json['inputLabelPlacement']?.toString(),
        fallback: fallback.inputLabelPlacement,
      ),
      inputSizeFactor: InputSizeFactor.fromName(
        json['inputSizeFactor']?.toString(),
        fallback: fallback.inputSizeFactor,
      ),
      pageSelectorStyle: PageSelectorStyle.fromName(
        json['pageSelectorStyle']?.toString(),
        fallback: fallback.pageSelectorStyle,
      ),
      fontFamily: StyleFontFamily.fromName(
        json['fontFamily']?.toString(),
        fallback: fallback.fontFamily,
      ),
      highContrastMode: json['highContrastMode'] == true,
      regionStyles: parsedRegionStyles,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppStyleTheme &&
        other.id == id &&
        other.name == name &&
        other.isBuiltIn == isBuiltIn &&
        other.linkedColorThemeId == linkedColorThemeId &&
        other.componentShape == componentShape &&
        other.buttonCornerRadius == buttonCornerRadius &&
        other.cardCornerRadius == cardCornerRadius &&
        other.fieldCornerRadius == fieldCornerRadius &&
        other.dialogCornerRadius == dialogCornerRadius &&
        other.borderThickness == borderThickness &&
        other.windowBorderThickness == windowBorderThickness &&
        other.surfaceOpacity == surfaceOpacity &&
        other.shadowAmount == shadowAmount &&
        other.shadowBlur == shadowBlur &&
        other.shadowDirection == shadowDirection &&
        other.neumorphicDualShadows == neumorphicDualShadows &&
        other.glossiness == glossiness &&
        other.lightDirection == lightDirection &&
        other.bevelStyle == bevelStyle &&
        other.bevelDepth == bevelDepth &&
        other.dithering == dithering &&
        other.internalPadding == internalPadding &&
        other.elementMargin == elementMargin &&
        other.titleBarHeight == titleBarHeight &&
        other.titleBarStyle == titleBarStyle &&
        other.windowCornerRadius == windowCornerRadius &&
        other.titleAlignment == titleAlignment &&
        other.frameButtonShape == frameButtonShape &&
        other.frameButtonPlacement == frameButtonPlacement &&
        other.frameButtonOrder == frameButtonOrder &&
        other.frameButtonSize == frameButtonSize &&
        other.frameButtonSpacing == frameButtonSpacing &&
        other.frameButtonGapBeforeClose == frameButtonGapBeforeClose &&
        other.frameButtonVerticalAlign == frameButtonVerticalAlign &&
        other.frameButtonIconOnHoverOnly == frameButtonIconOnHoverOnly &&
        other.enableBeosCutout == enableBeosCutout &&
        other.headerShowBottomSeparator == headerShowBottomSeparator &&
        other.headerSeparatorWidth == headerSeparatorWidth &&
        other.headerSeparatorType == headerSeparatorType &&
        other.popupTabStyle == popupTabStyle &&
        other.inputLabelPlacement == inputLabelPlacement &&
        other.inputSizeFactor == inputSizeFactor &&
        other.pageSelectorStyle == pageSelectorStyle &&
        other.fontFamily == fontFamily &&
        other.highContrastMode == highContrastMode &&
        mapEquals(other.regionStyles, regionStyles);
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    isBuiltIn,
    linkedColorThemeId,
    componentShape,
    buttonCornerRadius,
    cardCornerRadius,
    fieldCornerRadius,
    dialogCornerRadius,
    borderThickness,
    windowBorderThickness,
    surfaceOpacity,
    shadowAmount,
    shadowBlur,
    shadowDirection,
    neumorphicDualShadows,
    glossiness,
    lightDirection,
    bevelStyle,
    bevelDepth,
    dithering,
    internalPadding,
    elementMargin,
    titleBarHeight,
    titleBarStyle,
    windowCornerRadius,
    titleAlignment,
    frameButtonShape,
    frameButtonPlacement,
    frameButtonOrder,
    frameButtonSize,
    frameButtonSpacing,
    frameButtonGapBeforeClose,
    frameButtonVerticalAlign,
    frameButtonIconOnHoverOnly,
    enableBeosCutout,
    headerShowBottomSeparator,
    headerSeparatorWidth,
    headerSeparatorType,
    popupTabStyle,
    inputLabelPlacement,
    inputSizeFactor,
    pageSelectorStyle,
    fontFamily,
    highContrastMode,
    Object.hashAllUnordered(regionStyles.entries.map((e) => Object.hash(e.key, e.value))),
  ]);
}

/// Built-in read-only interface style presets (Default + 10 desktop/design styles).
class BuiltInStyleThemes {
  static const String defaultId = 'style_default';

  static const AppStyleTheme defaultStyle = AppStyleTheme(
    id: defaultId,
    name: 'Default',
    isBuiltIn: true,
    linkedColorThemeId: null,
    componentShape: StyleComponentShape.rounded,
    buttonCornerRadius: 8.0,
    cardCornerRadius: 10.0,
    fieldCornerRadius: 8.0,
    dialogCornerRadius: 14.0,
    borderThickness: 1.0,
    windowBorderThickness: 1.0,
    surfaceOpacity: 1.0,
    shadowAmount: 0.08,
    shadowBlur: 4.0,
    shadowDirection: StyleShadowDirection.bottom,
    glossiness: 0.0,
    lightDirection: StyleLightDirection.topLeft,
    bevelStyle: StyleBevelType.none,
    bevelDepth: 0.0,
    dithering: 0.0,
    internalPadding: 10.0,
    elementMargin: 8.0,
    titleBarHeight: 40.0,
    titleBarStyle: StyleTitleBarMode.standard,
    windowCornerRadius: 0.0,
    titleAlignment: StyleTitleAlignment.left,
    frameButtonShape: StyleFrameButtonShape.roundedSquare,
    frameButtonPlacement: StyleFrameButtonPlacement.right,
    frameButtonOrder: StyleFrameButtonOrder.minMaxClose,
    frameButtonSize: 30.0,
    frameButtonSpacing: 2.0,
    frameButtonGapBeforeClose: 0.0,
    frameButtonVerticalAlign: StyleFrameButtonVAlign.center,
  );

  static const List<AppStyleTheme> presets = [
    AppStyleTheme(
      id: 'style_windows_classic',
      name: 'Windows Classic',
      isBuiltIn: true,
      linkedColorThemeId: 'preset_classic_win95',
      componentShape: StyleComponentShape.rectangle,
      buttonCornerRadius: 0.0,
      cardCornerRadius: 0.0,
      fieldCornerRadius: 0.0,
      dialogCornerRadius: 0.0,
      borderThickness: 1.0,
      windowBorderThickness: 3.0,
      surfaceOpacity: 1.0,
      shadowAmount: 0.0,
      shadowBlur: 0.0,
      shadowDirection: StyleShadowDirection.bottomRight,
      glossiness: 0.0,
      lightDirection: StyleLightDirection.topLeft,
      bevelStyle: StyleBevelType.raised,
      bevelDepth: 2.0,
      dithering: 0.06,
      internalPadding: 7.0,
      elementMargin: 6.0,
      titleBarHeight: 34.0,
      titleBarStyle: StyleTitleBarMode.gradient,
      windowCornerRadius: 0.0,
      titleAlignment: StyleTitleAlignment.left,
      frameButtonShape: StyleFrameButtonShape.square,
      frameButtonPlacement: StyleFrameButtonPlacement.right,
      frameButtonOrder: StyleFrameButtonOrder.minMaxClose,
      frameButtonSize: 22.0,
      frameButtonSpacing: 2.0,
      frameButtonGapBeforeClose: 4.0,
      frameButtonVerticalAlign: StyleFrameButtonVAlign.center,
      headerShowBottomSeparator: true,
      headerSeparatorWidth: 1.5,
      headerSeparatorType: RegionBorderType.bevelRaised,
      popupTabStyle: PopupTabStyle.classicFolder,
      inputLabelPlacement: InputLabelPlacement.above,
      inputSizeFactor: InputSizeFactor.compact,
      pageSelectorStyle: PageSelectorStyle.classicButton,
      regionStyles: {
        ThemeRegionId.windowFrame: RegionStyleSpec(
          border: BorderStyleSpec(
            type: RegionBorderType.bevelRaised,
            width: 3.0,
            cornerRadius: 0.0,
          ),
        ),
        ThemeRegionId.header: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.linearGradient,
            direction: SurfaceGradientDirection.leftToRight,
            stop1: 0.0,
            stop2: 100.0,
            useColor2: true,
            useColor3: false,
          ),
          border: BorderStyleSpec.none,
        ),
        ThemeRegionId.actionsBar: RegionStyleSpec(
          border: BorderStyleSpec(
            showTop: false,
            showRight: false,
            showBottom: true,
            showLeft: false,
            type: RegionBorderType.etched,
            width: 1.5,
          ),
        ),
        ThemeRegionId.logsPage: RegionStyleSpec(
          border: BorderStyleSpec(
            type: RegionBorderType.bevelSunken,
            width: 2.0,
          ),
        ),
      },
    ),
    AppStyleTheme(
      id: 'style_windows_xp',
      name: 'Windows XP',
      isBuiltIn: true,
      linkedColorThemeId: 'preset_classic_winxp',
      componentShape: StyleComponentShape.rounded,
      buttonCornerRadius: 4.0,
      cardCornerRadius: 6.0,
      fieldCornerRadius: 2.0,
      dialogCornerRadius: 8.0,
      borderThickness: 1.0,
      windowBorderThickness: 3.0,
      surfaceOpacity: 1.0,
      shadowAmount: 0.14,
      shadowBlur: 5.0,
      shadowDirection: StyleShadowDirection.bottomRight,
      glossiness: 0.55,
      lightDirection: StyleLightDirection.top,
      bevelStyle: StyleBevelType.soft,
      bevelDepth: 1.5,
      dithering: 0.0,
      internalPadding: 9.0,
      elementMargin: 7.0,
      titleBarHeight: 38.0,
      titleBarStyle: StyleTitleBarMode.glossy,
      windowCornerRadius: 8.0,
      titleAlignment: StyleTitleAlignment.left,
      frameButtonShape: StyleFrameButtonShape.roundedSquare,
      frameButtonPlacement: StyleFrameButtonPlacement.right,
      frameButtonOrder: StyleFrameButtonOrder.minMaxClose,
      frameButtonSize: 24.0,
      frameButtonSpacing: 3.0,
      frameButtonGapBeforeClose: 2.0,
      frameButtonVerticalAlign: StyleFrameButtonVAlign.center,
      headerShowBottomSeparator: true,
      headerSeparatorWidth: 1.0,
      headerSeparatorType: RegionBorderType.solid,
      popupTabStyle: PopupTabStyle.classicFolder,
      inputLabelPlacement: InputLabelPlacement.onOutline,
      inputSizeFactor: InputSizeFactor.normal,
      pageSelectorStyle: PageSelectorStyle.box,
      regionStyles: {
        ThemeRegionId.header: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.glossy,
            direction: SurfaceGradientDirection.topToBottom,
            stop1: 0.0,
            stop2: 45.0,
            stop3: 100.0,
            useColor2: true,
            useColor3: true,
          ),
          border: BorderStyleSpec.none,
        ),
        ThemeRegionId.actionButton: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.glossy,
            direction: SurfaceGradientDirection.topToBottom,
          ),
          border: BorderStyleSpec(
            type: RegionBorderType.solid,
            width: 1.0,
            cornerRadius: 4.0,
          ),
        ),
        ThemeRegionId.askWebButton: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.glossy,
            direction: SurfaceGradientDirection.topToBottom,
          ),
          border: BorderStyleSpec(
            type: RegionBorderType.solid,
            width: 1.0,
            cornerRadius: 6.0,
          ),
        ),
      },
    ),
    AppStyleTheme(
      id: 'style_windows_10',
      name: 'Windows 10',
      isBuiltIn: true,
      linkedColorThemeId: 'preset_classic_win10',
      componentShape: StyleComponentShape.rectangle,
      buttonCornerRadius: 0.0,
      cardCornerRadius: 0.0,
      fieldCornerRadius: 0.0,
      dialogCornerRadius: 0.0,
      borderThickness: 1.0,
      windowBorderThickness: 1.0,
      surfaceOpacity: 1.0,
      shadowAmount: 0.0,
      shadowBlur: 0.0,
      shadowDirection: StyleShadowDirection.bottom,
      glossiness: 0.0,
      lightDirection: StyleLightDirection.top,
      bevelStyle: StyleBevelType.none,
      bevelDepth: 0.0,
      dithering: 0.0,
      internalPadding: 9.0,
      elementMargin: 6.0,
      titleBarHeight: 36.0,
      titleBarStyle: StyleTitleBarMode.standard,
      windowCornerRadius: 0.0,
      titleAlignment: StyleTitleAlignment.left,
      frameButtonShape: StyleFrameButtonShape.rectangle,
      frameButtonPlacement: StyleFrameButtonPlacement.right,
      frameButtonOrder: StyleFrameButtonOrder.minMaxClose,
      frameButtonSize: 34.0,
      frameButtonSpacing: 0.0,
      frameButtonGapBeforeClose: 0.0,
      frameButtonVerticalAlign: StyleFrameButtonVAlign.center,
      headerShowBottomSeparator: true,
      headerSeparatorWidth: 1.0,
      headerSeparatorType: RegionBorderType.solid,
      popupTabStyle: PopupTabStyle.underline,
      inputLabelPlacement: InputLabelPlacement.onOutline,
      inputSizeFactor: InputSizeFactor.normal,
      pageSelectorStyle: PageSelectorStyle.underline,
    ),
    AppStyleTheme(
      id: 'style_macos',
      name: 'macOS / iOS',
      isBuiltIn: true,
      linkedColorThemeId: 'preset_classic_macos',
      componentShape: StyleComponentShape.rounded,
      buttonCornerRadius: 10.0,
      cardCornerRadius: 12.0,
      fieldCornerRadius: 8.0,
      dialogCornerRadius: 14.0,
      borderThickness: 0.75,
      windowBorderThickness: 1.0,
      surfaceOpacity: 0.94,
      shadowAmount: 0.18,
      shadowBlur: 12.0,
      shadowDirection: StyleShadowDirection.bottom,
      glossiness: 0.18,
      lightDirection: StyleLightDirection.top,
      bevelStyle: StyleBevelType.soft,
      bevelDepth: 0.75,
      dithering: 0.0,
      internalPadding: 11.0,
      elementMargin: 10.0,
      titleBarHeight: 38.0,
      titleBarStyle: StyleTitleBarMode.gradient,
      windowCornerRadius: 12.0,
      titleAlignment: StyleTitleAlignment.center,
      frameButtonShape: StyleFrameButtonShape.circle,
      frameButtonPlacement: StyleFrameButtonPlacement.left,
      frameButtonOrder: StyleFrameButtonOrder.closeMinMax,
      frameButtonSize: 15.0,
      frameButtonSpacing: 8.0,
      frameButtonGapBeforeClose: 0.0,
      frameButtonVerticalAlign: StyleFrameButtonVAlign.center,
      frameButtonIconOnHoverOnly: true,
      headerShowBottomSeparator: true,
      headerSeparatorWidth: 1.0,
      headerSeparatorType: RegionBorderType.solid,
      popupTabStyle: PopupTabStyle.pill,
      inputLabelPlacement: InputLabelPlacement.onOutline,
      inputSizeFactor: InputSizeFactor.normal,
      pageSelectorStyle: PageSelectorStyle.box,
      regionStyles: {
        ThemeRegionId.header: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.linearGradient,
            direction: SurfaceGradientDirection.topToBottom,
            stop1: 0.0,
            stop2: 100.0,
            useColor2: true,
            useColor3: false,
          ),
          border: BorderStyleSpec.none,
        ),
        ThemeRegionId.sidebar: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.glass,
            direction: SurfaceGradientDirection.topToBottom,
          ),
          border: BorderStyleSpec.none,
        ),
        ThemeRegionId.popup: RegionStyleSpec(
          surface: SurfaceStyleSpec(type: SurfaceFillType.glass),
          border: BorderStyleSpec(
            type: RegionBorderType.solid,
            width: 0.75,
            cornerRadius: 14.0,
          ),
        ),
      },
    ),
    AppStyleTheme(
      id: 'style_beos',
      name: 'BeOS',
      isBuiltIn: true,
      linkedColorThemeId: 'preset_classic_beos',
      componentShape: StyleComponentShape.rectangle,
      buttonCornerRadius: 0.0,
      cardCornerRadius: 0.0,
      fieldCornerRadius: 0.0,
      dialogCornerRadius: 0.0,
      borderThickness: 1.0,
      windowBorderThickness: 2.0,
      surfaceOpacity: 1.0,
      shadowAmount: 0.06,
      shadowBlur: 2.0,
      shadowDirection: StyleShadowDirection.bottomRight,
      glossiness: 0.08,
      lightDirection: StyleLightDirection.topLeft,
      bevelStyle: StyleBevelType.raised,
      bevelDepth: 1.5,
      dithering: 0.04,
      internalPadding: 8.0,
      elementMargin: 6.0,
      titleBarHeight: 34.0,
      titleBarStyle: StyleTitleBarMode.beosTab,
      windowCornerRadius: 0.0,
      titleAlignment: StyleTitleAlignment.left,
      frameButtonShape: StyleFrameButtonShape.square,
      frameButtonPlacement: StyleFrameButtonPlacement.split,
      frameButtonOrder: StyleFrameButtonOrder.closeMinMax,
      frameButtonSize: 18.0,
      frameButtonSpacing: 3.0,
      frameButtonGapBeforeClose: 0.0,
      frameButtonVerticalAlign: StyleFrameButtonVAlign.center,
      enableBeosCutout: true,
      headerShowBottomSeparator: true,
      headerSeparatorWidth: 1.0,
      headerSeparatorType: RegionBorderType.solid,
      popupTabStyle: PopupTabStyle.classicFolder,
      inputLabelPlacement: InputLabelPlacement.inline,
      inputSizeFactor: InputSizeFactor.compact,
      pageSelectorStyle: PageSelectorStyle.tab,
      regionStyles: {
        ThemeRegionId.header: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.linearGradient,
            direction: SurfaceGradientDirection.topToBottom,
            stop1: 0.0,
            stop2: 100.0,
            useColor2: true,
            useColor3: false,
          ),
          border: BorderStyleSpec(
            showTop: true,
            showRight: true,
            showBottom: false,
            showLeft: true,
            type: RegionBorderType.bevelRaised,
            width: 1.5,
          ),
        ),
        ThemeRegionId.logsPage: RegionStyleSpec(
          border: BorderStyleSpec(type: RegionBorderType.bevelSunken, width: 1.5),
        ),
      },
    ),
    AppStyleTheme(
      id: 'style_gtk2',
      name: 'GTK2',
      isBuiltIn: true,
      linkedColorThemeId: 'preset_classic_gtk2',
      componentShape: StyleComponentShape.rounded,
      buttonCornerRadius: 4.0,
      cardCornerRadius: 4.0,
      fieldCornerRadius: 3.0,
      dialogCornerRadius: 6.0,
      borderThickness: 1.0,
      windowBorderThickness: 2.0,
      surfaceOpacity: 1.0,
      shadowAmount: 0.06,
      shadowBlur: 3.0,
      shadowDirection: StyleShadowDirection.bottom,
      glossiness: 0.25,
      lightDirection: StyleLightDirection.top,
      bevelStyle: StyleBevelType.etched,
      bevelDepth: 1.25,
      dithering: 0.0,
      internalPadding: 8.0,
      elementMargin: 7.0,
      titleBarHeight: 36.0,
      titleBarStyle: StyleTitleBarMode.gradient,
      windowCornerRadius: 5.0,
      titleAlignment: StyleTitleAlignment.left,
      frameButtonShape: StyleFrameButtonShape.roundedSquare,
      frameButtonPlacement: StyleFrameButtonPlacement.right,
      frameButtonOrder: StyleFrameButtonOrder.minMaxClose,
      frameButtonSize: 22.0,
      frameButtonSpacing: 3.0,
      frameButtonGapBeforeClose: 2.0,
      frameButtonVerticalAlign: StyleFrameButtonVAlign.center,
      headerShowBottomSeparator: true,
      headerSeparatorWidth: 1.0,
      headerSeparatorType: RegionBorderType.etched,
      popupTabStyle: PopupTabStyle.boxed,
      inputLabelPlacement: InputLabelPlacement.above,
      inputSizeFactor: InputSizeFactor.compact,
      pageSelectorStyle: PageSelectorStyle.box,
      regionStyles: {
        ThemeRegionId.header: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.linearGradient,
            direction: SurfaceGradientDirection.topToBottom,
          ),
          border: BorderStyleSpec.none,
        ),
        ThemeRegionId.actionsBar: RegionStyleSpec(
          border: BorderStyleSpec(
            showTop: false,
            showRight: false,
            showBottom: true,
            showLeft: false,
            type: RegionBorderType.etched,
            width: 1.0,
          ),
        ),
      },
    ),
    AppStyleTheme(
      id: 'style_qt3',
      name: 'Qt3',
      isBuiltIn: true,
      linkedColorThemeId: 'preset_classic_qt3',
      componentShape: StyleComponentShape.rounded,
      buttonCornerRadius: 4.0,
      cardCornerRadius: 5.0,
      fieldCornerRadius: 3.0,
      dialogCornerRadius: 6.0,
      borderThickness: 1.0,
      windowBorderThickness: 2.0,
      surfaceOpacity: 1.0,
      shadowAmount: 0.12,
      shadowBlur: 4.0,
      shadowDirection: StyleShadowDirection.bottomRight,
      glossiness: 0.40,
      lightDirection: StyleLightDirection.topLeft,
      bevelStyle: StyleBevelType.raised,
      bevelDepth: 1.5,
      dithering: 0.0,
      internalPadding: 8.0,
      elementMargin: 7.0,
      titleBarHeight: 36.0,
      titleBarStyle: StyleTitleBarMode.gradient,
      windowCornerRadius: 4.0,
      titleAlignment: StyleTitleAlignment.left,
      frameButtonShape: StyleFrameButtonShape.roundedSquare,
      frameButtonPlacement: StyleFrameButtonPlacement.right,
      frameButtonOrder: StyleFrameButtonOrder.minMaxClose,
      frameButtonSize: 23.0,
      frameButtonSpacing: 3.0,
      frameButtonGapBeforeClose: 2.0,
      frameButtonVerticalAlign: StyleFrameButtonVAlign.center,
      headerShowBottomSeparator: true,
      headerSeparatorWidth: 1.0,
      headerSeparatorType: RegionBorderType.bevelRaised,
      popupTabStyle: PopupTabStyle.boxed,
      inputLabelPlacement: InputLabelPlacement.onOutline,
      inputSizeFactor: InputSizeFactor.compact,
      pageSelectorStyle: PageSelectorStyle.box,
      regionStyles: {
        ThemeRegionId.header: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.linearGradient,
            direction: SurfaceGradientDirection.topToBottom,
            stop1: 0.0,
            stop2: 50.0,
            stop3: 100.0,
            useColor2: true,
            useColor3: true,
          ),
          border: BorderStyleSpec.none,
        ),
        ThemeRegionId.actionButton: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.linearGradient,
            direction: SurfaceGradientDirection.topToBottom,
          ),
          border: BorderStyleSpec(
            type: RegionBorderType.bevelRaised,
            width: 1.25,
            cornerRadius: 4.0,
          ),
        ),
      },
    ),
    AppStyleTheme(
      id: 'style_plastic',
      name: 'Plastic',
      isBuiltIn: true,
      linkedColorThemeId: 'preset_light_nord',
      componentShape: StyleComponentShape.pill,
      buttonCornerRadius: 16.0,
      cardCornerRadius: 12.0,
      fieldCornerRadius: 10.0,
      dialogCornerRadius: 14.0,
      borderThickness: 1.25,
      windowBorderThickness: 2.0,
      surfaceOpacity: 0.96,
      shadowAmount: 0.30,
      shadowBlur: 10.0,
      shadowDirection: StyleShadowDirection.bottom,
      glossiness: 0.78,
      lightDirection: StyleLightDirection.top,
      bevelStyle: StyleBevelType.soft,
      bevelDepth: 2.0,
      dithering: 0.0,
      internalPadding: 11.0,
      elementMargin: 9.0,
      titleBarHeight: 42.0,
      titleBarStyle: StyleTitleBarMode.glossy,
      windowCornerRadius: 14.0,
      titleAlignment: StyleTitleAlignment.center,
      frameButtonShape: StyleFrameButtonShape.circle,
      frameButtonPlacement: StyleFrameButtonPlacement.right,
      frameButtonOrder: StyleFrameButtonOrder.minMaxClose,
      frameButtonSize: 24.0,
      frameButtonSpacing: 5.0,
      frameButtonGapBeforeClose: 2.0,
      frameButtonVerticalAlign: StyleFrameButtonVAlign.center,
      headerShowBottomSeparator: true,
      headerSeparatorWidth: 1.0,
      headerSeparatorType: RegionBorderType.solid,
      popupTabStyle: PopupTabStyle.pill,
      inputLabelPlacement: InputLabelPlacement.onOutline,
      inputSizeFactor: InputSizeFactor.normal,
      pageSelectorStyle: PageSelectorStyle.pill,
      regionStyles: {
        ThemeRegionId.header: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.glossy,
            direction: SurfaceGradientDirection.topToBottom,
          ),
          border: BorderStyleSpec.none,
        ),
        ThemeRegionId.actionButton: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.glossy,
            direction: SurfaceGradientDirection.topToBottom,
          ),
          border: BorderStyleSpec(
            type: RegionBorderType.solid,
            width: 1.0,
            cornerRadius: 16.0,
          ),
          shapeOverrideName: 'pill',
        ),
        ThemeRegionId.askWebButton: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.glossy,
            direction: SurfaceGradientDirection.topToBottom,
          ),
          border: BorderStyleSpec(
            type: RegionBorderType.solid,
            width: 1.0,
            cornerRadius: 16.0,
          ),
          shapeOverrideName: 'pill',
        ),
      },
    ),
    AppStyleTheme(
      id: 'style_flat',
      name: 'Flat Design',
      isBuiltIn: true,
      linkedColorThemeId: 'preset_light_paper_mint',
      componentShape: StyleComponentShape.rounded,
      buttonCornerRadius: 6.0,
      cardCornerRadius: 8.0,
      fieldCornerRadius: 6.0,
      dialogCornerRadius: 10.0,
      borderThickness: 1.0,
      windowBorderThickness: 1.0,
      surfaceOpacity: 1.0,
      shadowAmount: 0.0,
      shadowBlur: 0.0,
      shadowDirection: StyleShadowDirection.center,
      glossiness: 0.0,
      lightDirection: StyleLightDirection.top,
      bevelStyle: StyleBevelType.none,
      bevelDepth: 0.0,
      dithering: 0.0,
      internalPadding: 12.0,
      elementMargin: 10.0,
      titleBarHeight: 40.0,
      titleBarStyle: StyleTitleBarMode.standard,
      windowCornerRadius: 6.0,
      titleAlignment: StyleTitleAlignment.left,
      frameButtonShape: StyleFrameButtonShape.roundedSquare,
      frameButtonPlacement: StyleFrameButtonPlacement.right,
      frameButtonOrder: StyleFrameButtonOrder.minMaxClose,
      frameButtonSize: 28.0,
      frameButtonSpacing: 4.0,
      frameButtonGapBeforeClose: 0.0,
      frameButtonVerticalAlign: StyleFrameButtonVAlign.center,
      headerShowBottomSeparator: false,
      popupTabStyle: PopupTabStyle.underline,
      inputLabelPlacement: InputLabelPlacement.above,
      inputSizeFactor: InputSizeFactor.wide,
      pageSelectorStyle: PageSelectorStyle.underline,
    ),
    AppStyleTheme(
      id: 'style_gtk3',
      name: 'GTK3 Adwaita',
      isBuiltIn: true,
      linkedColorThemeId: 'preset_classic_gtk3',
      componentShape: StyleComponentShape.rounded,
      buttonCornerRadius: 6.0,
      cardCornerRadius: 8.0,
      fieldCornerRadius: 6.0,
      dialogCornerRadius: 12.0,
      borderThickness: 1.0,
      windowBorderThickness: 1.0,
      surfaceOpacity: 1.0,
      shadowAmount: 0.10,
      shadowBlur: 6.0,
      shadowDirection: StyleShadowDirection.bottom,
      glossiness: 0.06,
      lightDirection: StyleLightDirection.top,
      bevelStyle: StyleBevelType.soft,
      bevelDepth: 0.5,
      dithering: 0.0,
      internalPadding: 10.0,
      elementMargin: 8.0,
      titleBarHeight: 40.0,
      titleBarStyle: StyleTitleBarMode.gradient,
      windowCornerRadius: 10.0,
      titleAlignment: StyleTitleAlignment.center,
      frameButtonShape: StyleFrameButtonShape.circle,
      frameButtonPlacement: StyleFrameButtonPlacement.right,
      frameButtonOrder: StyleFrameButtonOrder.minMaxClose,
      frameButtonSize: 22.0,
      frameButtonSpacing: 6.0,
      frameButtonGapBeforeClose: 0.0,
      frameButtonVerticalAlign: StyleFrameButtonVAlign.center,
      headerShowBottomSeparator: true,
      headerSeparatorWidth: 1.0,
      headerSeparatorType: RegionBorderType.solid,
      popupTabStyle: PopupTabStyle.boxed,
      inputLabelPlacement: InputLabelPlacement.onOutline,
      inputSizeFactor: InputSizeFactor.normal,
      pageSelectorStyle: PageSelectorStyle.box,
      regionStyles: {
        ThemeRegionId.header: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.linearGradient,
            direction: SurfaceGradientDirection.topToBottom,
          ),
          border: BorderStyleSpec.none,
        ),
      },
    ),
    AppStyleTheme(
      id: 'style_skeuomorphic',
      name: 'Skeuomorphic Ceramic',
      isBuiltIn: true,
      linkedColorThemeId: 'preset_skeuo_ceramic',
      componentShape: StyleComponentShape.rounded,
      buttonCornerRadius: 10.0,
      cardCornerRadius: 12.0,
      fieldCornerRadius: 10.0,
      dialogCornerRadius: 14.0,
      borderThickness: 0.75,
      windowBorderThickness: 1.5,
      surfaceOpacity: 1.0,
      shadowAmount: 0.34,
      shadowBlur: 12.0,
      shadowDirection: StyleShadowDirection.bottomRight,
      neumorphicDualShadows: true,
      glossiness: 0.14,
      lightDirection: StyleLightDirection.topLeft,
      bevelStyle: StyleBevelType.soft,
      bevelDepth: 1.5,
      dithering: 0.0,
      internalPadding: 12.0,
      elementMargin: 10.0,
      titleBarHeight: 40.0,
      titleBarStyle: StyleTitleBarMode.gradient,
      windowCornerRadius: 12.0,
      titleAlignment: StyleTitleAlignment.center,
      frameButtonShape: StyleFrameButtonShape.roundedSquare,
      frameButtonPlacement: StyleFrameButtonPlacement.right,
      frameButtonOrder: StyleFrameButtonOrder.minMaxClose,
      frameButtonSize: 24.0,
      frameButtonSpacing: 6.0,
      frameButtonGapBeforeClose: 2.0,
      frameButtonVerticalAlign: StyleFrameButtonVAlign.center,
      headerShowBottomSeparator: true,
      headerSeparatorWidth: 1.0,
      headerSeparatorType: RegionBorderType.solid,
      popupTabStyle: PopupTabStyle.pill,
      inputLabelPlacement: InputLabelPlacement.above,
      inputSizeFactor: InputSizeFactor.normal,
      pageSelectorStyle: PageSelectorStyle.box,
      regionStyles: {
        ThemeRegionId.header: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.grainTexture,
            direction: SurfaceGradientDirection.topToBottom,
            patternScale: 5.0,
            patternOpacity: 0.08,
          ),
          border: BorderStyleSpec.none,
        ),
        ThemeRegionId.input: RegionStyleSpec(
          surface: SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            type: RegionBorderType.bevelSunken,
            width: 1.0,
            cornerRadius: 10.0,
          ),
        ),
        ThemeRegionId.actionButton: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.linearGradient,
            direction: SurfaceGradientDirection.topToBottom,
          ),
          border: BorderStyleSpec(
            type: RegionBorderType.bevelRaised,
            width: 1.0,
            cornerRadius: 10.0,
          ),
        ),
      },
    ),
    AppStyleTheme(
      id: 'style_skeuo_leather',
      name: 'Skeuomorphic Leather',
      isBuiltIn: true,
      linkedColorThemeId: 'preset_skeuo_leather',
      componentShape: StyleComponentShape.rounded,
      buttonCornerRadius: 9.0,
      cardCornerRadius: 12.0,
      fieldCornerRadius: 8.0,
      dialogCornerRadius: 14.0,
      borderThickness: 0.75,
      windowBorderThickness: 1.5,
      surfaceOpacity: 1.0,
      shadowAmount: 0.36,
      shadowBlur: 12.0,
      shadowDirection: StyleShadowDirection.bottomRight,
      neumorphicDualShadows: true,
      glossiness: 0.12,
      lightDirection: StyleLightDirection.top,
      bevelStyle: StyleBevelType.soft,
      bevelDepth: 1.5,
      dithering: 0.0,
      internalPadding: 11.0,
      elementMargin: 10.0,
      titleBarHeight: 42.0,
      titleBarStyle: StyleTitleBarMode.gradient,
      windowCornerRadius: 12.0,
      titleAlignment: StyleTitleAlignment.center,
      frameButtonShape: StyleFrameButtonShape.roundedSquare,
      frameButtonPlacement: StyleFrameButtonPlacement.right,
      frameButtonOrder: StyleFrameButtonOrder.minMaxClose,
      frameButtonSize: 24.0,
      frameButtonSpacing: 6.0,
      frameButtonGapBeforeClose: 2.0,
      frameButtonVerticalAlign: StyleFrameButtonVAlign.center,
      headerShowBottomSeparator: true,
      headerSeparatorWidth: 1.5,
      headerSeparatorType: RegionBorderType.dashed,
      popupTabStyle: PopupTabStyle.pill,
      inputLabelPlacement: InputLabelPlacement.above,
      inputSizeFactor: InputSizeFactor.normal,
      pageSelectorStyle: PageSelectorStyle.box,
      regionStyles: {
        ThemeRegionId.header: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.grainTexture,
            direction: SurfaceGradientDirection.topToBottom,
            stop1: 0.0,
            stop2: 55.0,
            stop3: 100.0,
            useColor2: true,
            useColor3: true,
            patternScale: 6.0,
            patternOpacity: 0.24,
          ),
          border: BorderStyleSpec.none,
        ),
        ThemeRegionId.input: RegionStyleSpec(
          surface: SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            type: RegionBorderType.bevelSunken,
            width: 1.0,
            cornerRadius: 8.0,
          ),
        ),
        ThemeRegionId.actionButton: RegionStyleSpec(
          surface: SurfaceStyleSpec(
            type: SurfaceFillType.linearGradient,
            direction: SurfaceGradientDirection.topToBottom,
          ),
          border: BorderStyleSpec(
            type: RegionBorderType.bevelRaised,
            width: 1.0,
            cornerRadius: 9.0,
          ),
        ),
      },
    ),
    AppStyleTheme(
      id: 'style_neumorphism',
      name: 'Neumorphism (Soft UI)',
      isBuiltIn: true,
      linkedColorThemeId: 'preset_softui_ice',
      componentShape: StyleComponentShape.rounded,
      buttonCornerRadius: 12.0,
      cardCornerRadius: 14.0,
      fieldCornerRadius: 12.0,
      dialogCornerRadius: 16.0,
      borderThickness: 0.0,
      windowBorderThickness: 1.0,
      surfaceOpacity: 1.0,
      shadowAmount: 0.42,
      shadowBlur: 14.0,
      shadowDirection: StyleShadowDirection.bottomRight,
      neumorphicDualShadows: true,
      glossiness: 0.06,
      lightDirection: StyleLightDirection.topLeft,
      bevelStyle: StyleBevelType.none,
      bevelDepth: 0.0,
      dithering: 0.0,
      internalPadding: 12.0,
      elementMargin: 11.0,
      titleBarHeight: 40.0,
      titleBarStyle: StyleTitleBarMode.standard,
      windowCornerRadius: 14.0,
      titleAlignment: StyleTitleAlignment.center,
      frameButtonShape: StyleFrameButtonShape.roundedSquare,
      frameButtonPlacement: StyleFrameButtonPlacement.right,
      frameButtonOrder: StyleFrameButtonOrder.minMaxClose,
      frameButtonSize: 24.0,
      frameButtonSpacing: 8.0,
      frameButtonGapBeforeClose: 0.0,
      frameButtonVerticalAlign: StyleFrameButtonVAlign.center,
      headerShowBottomSeparator: false,
      popupTabStyle: PopupTabStyle.pill,
      inputLabelPlacement: InputLabelPlacement.above,
      inputSizeFactor: InputSizeFactor.normal,
      pageSelectorStyle: PageSelectorStyle.box,
      regionStyles: {
        ThemeRegionId.input: RegionStyleSpec(
          surface: SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            type: RegionBorderType.bevelSunken,
            width: 0.0,
            cornerRadius: 12.0,
          ),
        ),
        ThemeRegionId.logsPage: RegionStyleSpec(
          surface: SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec(
            type: RegionBorderType.bevelSunken,
            width: 0.0,
            cornerRadius: 12.0,
          ),
        ),
        ThemeRegionId.actionButton: RegionStyleSpec(
          surface: SurfaceStyleSpec(type: SurfaceFillType.solid),
          border: BorderStyleSpec.none,
        ),
      },
    ),
  ];

  static List<AppStyleTheme> get all => [defaultStyle, ...presets];

  static AppStyleTheme? findById(String id) {
    for (final item in all) {
      if (item.id == id) return item;
    }
    return null;
  }
}

/// ThemeExtension exposing the active [AppStyleTheme] to every widget in the tree.
class AppStyleThemeData extends ThemeExtension<AppStyleThemeData> {
  final AppStyleTheme style;

  const AppStyleThemeData(this.style);

  bool get isDefaultStyle => style.isDefault;

  static AppStyleTheme of(BuildContext context) {
    return Theme.of(context).extension<AppStyleThemeData>()?.style ?? BuiltInStyleThemes.defaultStyle;
  }

  @override
  ThemeExtension<AppStyleThemeData> copyWith({AppStyleTheme? style}) {
    return AppStyleThemeData(style ?? this.style);
  }

  @override
  ThemeExtension<AppStyleThemeData> lerp(covariant ThemeExtension<AppStyleThemeData>? other, double t) {
    if (other is! AppStyleThemeData) return this;
    if (t < 0.001) return this;
    if (t > 0.999) return other;
    return AppStyleThemeData(
      other.style.copyWith(
        buttonCornerRadius: lerpDouble(style.buttonCornerRadius, other.style.buttonCornerRadius, t),
        cardCornerRadius: lerpDouble(style.cardCornerRadius, other.style.cardCornerRadius, t),
        fieldCornerRadius: lerpDouble(style.fieldCornerRadius, other.style.fieldCornerRadius, t),
        dialogCornerRadius: lerpDouble(style.dialogCornerRadius, other.style.dialogCornerRadius, t),
        borderThickness: lerpDouble(style.borderThickness, other.style.borderThickness, t),
        windowBorderThickness: lerpDouble(style.windowBorderThickness, other.style.windowBorderThickness, t),
        surfaceOpacity: lerpDouble(style.surfaceOpacity, other.style.surfaceOpacity, t),
        shadowAmount: lerpDouble(style.shadowAmount, other.style.shadowAmount, t),
        shadowBlur: lerpDouble(style.shadowBlur, other.style.shadowBlur, t),
        glossiness: lerpDouble(style.glossiness, other.style.glossiness, t),
        bevelDepth: lerpDouble(style.bevelDepth, other.style.bevelDepth, t),
        dithering: lerpDouble(style.dithering, other.style.dithering, t),
        internalPadding: lerpDouble(style.internalPadding, other.style.internalPadding, t),
        elementMargin: lerpDouble(style.elementMargin, other.style.elementMargin, t),
        titleBarHeight: lerpDouble(style.titleBarHeight, other.style.titleBarHeight, t),
        windowCornerRadius: lerpDouble(style.windowCornerRadius, other.style.windowCornerRadius, t),
        frameButtonSize: lerpDouble(style.frameButtonSize, other.style.frameButtonSize, t),
        frameButtonSpacing: lerpDouble(style.frameButtonSpacing, other.style.frameButtonSpacing, t),
        frameButtonGapBeforeClose: lerpDouble(style.frameButtonGapBeforeClose, other.style.frameButtonGapBeforeClose, t),
      ),
    );
  }
}
