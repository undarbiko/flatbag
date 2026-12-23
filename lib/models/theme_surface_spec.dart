import 'package:flutter/material.dart';

/// Identifies every independently stylable UI region in FlatBag.
enum ThemeRegionId {
  windowFrame('Window Frame'),
  header('Title Bar / Header'),
  actionsBar('Actions Bar'),
  subToolbar('Controls / Filter Toolbar'),
  sidebar('Sidebar / Page Switcher'),
  pageSelector('Page Selector Control'),
  statusBar('Status Bar'),
  popup('Popups & Dialogs'),
  popupHeader('Popup Header'),
  input('Input Controls'),
  button('Standard Buttons'),
  actionButton('Action Buttons'),
  frameButton('Window Frame Buttons'),
  askWebButton('Ask Web Button'),
  logsPage('Logs Page'),
  settingsPage('Settings Page'),
  listItem('List View Items'),
  listItemSelected('List View Items (Selected)'),
  gridItem('Grid Card Items'),
  gridItemSelected('Grid Card Items (Selected)'),
  iconItem('Icon View Items'),
  iconItemSelected('Icon View Items (Selected)');

  final String label;
  const ThemeRegionId(this.label);

  static ThemeRegionId? fromName(String? value) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return null;
  }
}

/// Surface fill rendering modes supported by [StyledSurface] across all regions.
enum SurfaceFillType {
  solid('Solid'),
  linearGradient('Linear Gradient'),
  radialGradient('Radial Gradient'),
  sweepGradient('Sweep Gradient'),
  glossy('Glossy'),
  glass('Frosted Glass'),
  stripedPattern('Striped Pattern'),
  dotsPattern('Dots Pattern'),
  gridPattern('Grid Pattern'),
  brushedMetal('Brushed Metal'),
  grainTexture('Grain / Leather Texture');

  final String label;
  const SurfaceFillType(this.label);

  static SurfaceFillType fromName(String? value, {SurfaceFillType fallback = SurfaceFillType.solid}) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Direction or focal anchor for gradient and glossy surface fills.
enum SurfaceGradientDirection {
  topToBottom('Top to Bottom'),
  leftToRight('Left to Right'),
  topLeftToBottomRight('Top-Left to Bottom-Right'),
  topRightToBottomLeft('Top-Right to Bottom-Left'),
  radialCenter('Radial (Center)'),
  radialTopLeft('Radial (Top-Left)');

  final String label;
  const SurfaceGradientDirection(this.label);

  static SurfaceGradientDirection fromName(
    String? value, {
    SurfaceGradientDirection fallback = SurfaceGradientDirection.topToBottom,
  }) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Border rendering styles supporting per-side visibility, 4 distinct side colors, and arbitrary corner radii.
enum RegionBorderType {
  none('None'),
  solid('Solid'),
  dashed('Dashed'),
  dotted('Dotted'),
  doubleLine('Double Line'),
  bevelRaised('Bevel Raised'),
  bevelSunken('Bevel Sunken'),
  etched('Etched Groove');

  final String label;
  const RegionBorderType(this.label);

  static RegionBorderType fromName(String? value, {RegionBorderType fallback = RegionBorderType.solid}) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Tab bar visual presentation inside popups and dialogs.
enum PopupTabStyle {
  underline('Underline (Modern)'),
  boxed('Boxed Tabs'),
  pill('Segmented Pill'),
  classicFolder('Classic Folder Tabs');

  final String label;
  const PopupTabStyle(this.label);

  static PopupTabStyle fromName(String? value, {PopupTabStyle fallback = PopupTabStyle.underline}) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Label position for toolbar and form input controls.
enum InputLabelPlacement {
  onOutline('Above on Outline'),
  above('Above Field'),
  inline('Same Line (Inline)');

  final String label;
  const InputLabelPlacement(this.label);

  static InputLabelPlacement fromName(String? value, {InputLabelPlacement fallback = InputLabelPlacement.onOutline}) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Compactness / height factor for input controls and toolbar dropdowns.
enum InputSizeFactor {
  veryCompact('Very Compact', 28.0, 11.5, 6.0),
  compact('Compact', 32.0, 12.5, 8.0),
  normal('Normal', 36.0, 13.0, 10.0),
  wide('Wide', 42.0, 14.0, 12.0);

  final String label;
  final double baseBoxHeight;
  final double fontSize;
  final double horizontalPadding;

  const InputSizeFactor(this.label, this.baseBoxHeight, this.fontSize, this.horizontalPadding);

  static InputSizeFactor fromName(String? value, {InputSizeFactor fallback = InputSizeFactor.normal}) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Visual style for the active page indicator in the left navigation rail.
enum PageSelectorStyle {
  pill('Pill Indicator'),
  box('Rounded Box'),
  tab('Attached Side Tab'),
  classicButton('Classic Beveled Button'),
  underline('Accent Accent-Bar');

  final String label;
  const PageSelectorStyle(this.label);

  static PageSelectorStyle fromName(String? value, {PageSelectorStyle fallback = PageSelectorStyle.pill}) {
    for (final item in values) {
      if (item.name == value) return item;
    }
    return fallback;
  }
}

/// Composable surface fill specification (up to 3 color stops by percentage; spare colors ignored when disabled).
class SurfaceStyleSpec {
  final SurfaceFillType type;
  final SurfaceGradientDirection direction;
  final double stop1; // 0..100 %
  final double stop2; // 0..100 %
  final double stop3; // 0..100 %
  final bool useColor2;
  final bool useColor3;
  final double patternScale; // 2..32 px
  final double patternOpacity; // 0.0..1.0

  const SurfaceStyleSpec({
    this.type = SurfaceFillType.solid,
    this.direction = SurfaceGradientDirection.topToBottom,
    this.stop1 = 0.0,
    this.stop2 = 50.0,
    this.stop3 = 100.0,
    this.useColor2 = true,
    this.useColor3 = false,
    this.patternScale = 8.0,
    this.patternOpacity = 0.16,
  });

  /// Builds ordered `(color, stop01)` pairs from the 3 region colors, ignoring unused spare colors.
  ({List<Color> colors, List<double> stops}) resolveStops(Color c1, Color c2, Color c3) {
    final entries = <({Color color, double stop})>[
      (color: c1, stop: (stop1 / 100.0).clamp(0.0, 1.0)),
      if (useColor2) (color: c2, stop: (stop2 / 100.0).clamp(0.0, 1.0)),
      if (useColor3) (color: c3, stop: (stop3 / 100.0).clamp(0.0, 1.0)),
    ];
    if (entries.length == 1) {
      return (colors: [c1, c1], stops: const [0.0, 1.0]);
    }
    entries.sort((a, b) => a.stop.compareTo(b.stop));
    return (
      colors: [for (final e in entries) e.color],
      stops: [for (final e in entries) e.stop],
    );
  }

  SurfaceStyleSpec copyWith({
    SurfaceFillType? type,
    SurfaceGradientDirection? direction,
    double? stop1,
    double? stop2,
    double? stop3,
    bool? useColor2,
    bool? useColor3,
    double? patternScale,
    double? patternOpacity,
  }) {
    return SurfaceStyleSpec(
      type: type ?? this.type,
      direction: direction ?? this.direction,
      stop1: stop1 ?? this.stop1,
      stop2: stop2 ?? this.stop2,
      stop3: stop3 ?? this.stop3,
      useColor2: useColor2 ?? this.useColor2,
      useColor3: useColor3 ?? this.useColor3,
      patternScale: patternScale ?? this.patternScale,
      patternOpacity: patternOpacity ?? this.patternOpacity,
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'direction': direction.name,
    'stop1': stop1,
    'stop2': stop2,
    'stop3': stop3,
    'useColor2': useColor2,
    'useColor3': useColor3,
    'patternScale': patternScale,
    'patternOpacity': patternOpacity,
  };

  factory SurfaceStyleSpec.fromJson(Map<String, dynamic> json) {
    double readD(String key, double def, double min, double max) {
      final v = json[key];
      return v is num ? v.toDouble().clamp(min, max) : def;
    }

    return SurfaceStyleSpec(
      type: SurfaceFillType.fromName(json['type']?.toString()),
      direction: SurfaceGradientDirection.fromName(json['direction']?.toString()),
      stop1: readD('stop1', 0.0, 0.0, 100.0),
      stop2: readD('stop2', 50.0, 0.0, 100.0),
      stop3: readD('stop3', 100.0, 0.0, 100.0),
      useColor2: json['useColor2'] ?? true,
      useColor3: json['useColor3'] ?? false,
      patternScale: readD('patternScale', 8.0, 2.0, 32.0),
      patternOpacity: readD('patternOpacity', 0.16, 0.0, 1.0),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SurfaceStyleSpec &&
        other.type == type &&
        other.direction == direction &&
        other.stop1 == stop1 &&
        other.stop2 == stop2 &&
        other.stop3 == stop3 &&
        other.useColor2 == useColor2 &&
        other.useColor3 == useColor3 &&
        other.patternScale == patternScale &&
        other.patternOpacity == patternOpacity;
  }

  @override
  int get hashCode => Object.hash(
    type,
    direction,
    stop1,
    stop2,
    stop3,
    useColor2,
    useColor3,
    patternScale,
    patternOpacity,
  );
}

/// Composable per-side border specification supporting independent side visibility, line style, width, and corner radius.
class BorderStyleSpec {
  final bool showTop;
  final bool showRight;
  final bool showBottom;
  final bool showLeft;
  final RegionBorderType type;
  final double width; // 0..6 px
  final double cornerRadius; // 0..24 px

  const BorderStyleSpec({
    this.showTop = true,
    this.showRight = true,
    this.showBottom = true,
    this.showLeft = true,
    this.type = RegionBorderType.solid,
    this.width = 1.0,
    this.cornerRadius = 0.0,
  });

  static const BorderStyleSpec none = BorderStyleSpec(
    showTop: false,
    showRight: false,
    showBottom: false,
    showLeft: false,
    type: RegionBorderType.none,
    width: 0.0,
    cornerRadius: 0.0,
  );

  bool get hasVisibleBorder =>
      type != RegionBorderType.none && width > 0.01 && (showTop || showRight || showBottom || showLeft);

  BorderStyleSpec copyWith({
    bool? showTop,
    bool? showRight,
    bool? showBottom,
    bool? showLeft,
    RegionBorderType? type,
    double? width,
    double? cornerRadius,
  }) {
    return BorderStyleSpec(
      showTop: showTop ?? this.showTop,
      showRight: showRight ?? this.showRight,
      showBottom: showBottom ?? this.showBottom,
      showLeft: showLeft ?? this.showLeft,
      type: type ?? this.type,
      width: width ?? this.width,
      cornerRadius: cornerRadius ?? this.cornerRadius,
    );
  }

  Map<String, dynamic> toJson() => {
    'showTop': showTop,
    'showRight': showRight,
    'showBottom': showBottom,
    'showLeft': showLeft,
    'type': type.name,
    'width': width,
    'cornerRadius': cornerRadius,
  };

  factory BorderStyleSpec.fromJson(Map<String, dynamic> json) {
    double readD(String key, double def, double min, double max) {
      final v = json[key];
      return v is num ? v.toDouble().clamp(min, max) : def;
    }

    return BorderStyleSpec(
      showTop: json['showTop'] ?? true,
      showRight: json['showRight'] ?? true,
      showBottom: json['showBottom'] ?? true,
      showLeft: json['showLeft'] ?? true,
      type: RegionBorderType.fromName(json['type']?.toString()),
      width: readD('width', 1.0, 0.0, 6.0),
      cornerRadius: readD('cornerRadius', 0.0, 0.0, 24.0),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BorderStyleSpec &&
        other.showTop == showTop &&
        other.showRight == showRight &&
        other.showBottom == showBottom &&
        other.showLeft == showLeft &&
        other.type == type &&
        other.width == width &&
        other.cornerRadius == cornerRadius;
  }

  @override
  int get hashCode => Object.hash(showTop, showRight, showBottom, showLeft, type, width, cornerRadius);
}

/// Complete style specification for a single UI region (surface fill + per-side border + optional shape override).
class RegionStyleSpec {
  final SurfaceStyleSpec surface;
  final BorderStyleSpec border;
  final String? shapeOverrideName; // Optional StyleComponentShape.name override

  const RegionStyleSpec({
    this.surface = const SurfaceStyleSpec(),
    this.border = const BorderStyleSpec(),
    this.shapeOverrideName,
  });

  RegionStyleSpec copyWith({
    SurfaceStyleSpec? surface,
    BorderStyleSpec? border,
    String? shapeOverrideName,
    bool clearShapeOverride = false,
  }) {
    return RegionStyleSpec(
      surface: surface ?? this.surface,
      border: border ?? this.border,
      shapeOverrideName: clearShapeOverride ? null : (shapeOverrideName ?? this.shapeOverrideName),
    );
  }

  Map<String, dynamic> toJson() => {
    'surface': surface.toJson(),
    'border': border.toJson(),
    if (shapeOverrideName != null) 'shapeOverrideName': shapeOverrideName,
  };

  factory RegionStyleSpec.fromJson(Map<String, dynamic> json) {
    return RegionStyleSpec(
      surface: json['surface'] is Map
          ? SurfaceStyleSpec.fromJson(Map<String, dynamic>.from(json['surface'] as Map))
          : const SurfaceStyleSpec(),
      border: json['border'] is Map
          ? BorderStyleSpec.fromJson(Map<String, dynamic>.from(json['border'] as Map))
          : const BorderStyleSpec(),
      shapeOverrideName: json['shapeOverrideName']?.toString(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RegionStyleSpec &&
        other.surface == surface &&
        other.border == border &&
        other.shapeOverrideName == shapeOverrideName;
  }

  @override
  int get hashCode => Object.hash(surface, border, shapeOverrideName);
}

/// Sparse per-region color overrides stored inside [AppColorTheme].
/// Null fields inherit seamlessly from the color theme's base palette.
class RegionColorPalette {
  final int? surface1;
  final int? surface2;
  final int? surface3;
  final int? borderTop;
  final int? borderRight;
  final int? borderBottom;
  final int? borderLeft;
  final int? auxiliary;
  final int? text;
  final int? subText;

  const RegionColorPalette({
    this.surface1,
    this.surface2,
    this.surface3,
    this.borderTop,
    this.borderRight,
    this.borderBottom,
    this.borderLeft,
    this.auxiliary,
    this.text,
    this.subText,
  });

  bool get isEmpty =>
      surface1 == null &&
      surface2 == null &&
      surface3 == null &&
      borderTop == null &&
      borderRight == null &&
      borderBottom == null &&
      borderLeft == null &&
      auxiliary == null &&
      text == null &&
      subText == null;

  RegionColorPalette copyWith({
    int? surface1,
    int? surface2,
    int? surface3,
    int? borderTop,
    int? borderRight,
    int? borderBottom,
    int? borderLeft,
    int? auxiliary,
    int? text,
    int? subText,
    bool clearSurface1 = false,
    bool clearSurface2 = false,
    bool clearSurface3 = false,
    bool clearBorderTop = false,
    bool clearBorderRight = false,
    bool clearBorderBottom = false,
    bool clearBorderLeft = false,
    bool clearAuxiliary = false,
    bool clearText = false,
    bool clearSubText = false,
  }) {
    return RegionColorPalette(
      surface1: clearSurface1 ? null : (surface1 ?? this.surface1),
      surface2: clearSurface2 ? null : (surface2 ?? this.surface2),
      surface3: clearSurface3 ? null : (surface3 ?? this.surface3),
      borderTop: clearBorderTop ? null : (borderTop ?? this.borderTop),
      borderRight: clearBorderRight ? null : (borderRight ?? this.borderRight),
      borderBottom: clearBorderBottom ? null : (borderBottom ?? this.borderBottom),
      borderLeft: clearBorderLeft ? null : (borderLeft ?? this.borderLeft),
      auxiliary: clearAuxiliary ? null : (auxiliary ?? this.auxiliary),
      text: clearText ? null : (text ?? this.text),
      subText: clearSubText ? null : (subText ?? this.subText),
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (surface1 != null) map['surface1'] = surface1;
    if (surface2 != null) map['surface2'] = surface2;
    if (surface3 != null) map['surface3'] = surface3;
    if (borderTop != null) map['borderTop'] = borderTop;
    if (borderRight != null) map['borderRight'] = borderRight;
    if (borderBottom != null) map['borderBottom'] = borderBottom;
    if (borderLeft != null) map['borderLeft'] = borderLeft;
    if (auxiliary != null) map['auxiliary'] = auxiliary;
    if (text != null) map['text'] = text;
    if (subText != null) map['subText'] = subText;
    return map;
  }

  factory RegionColorPalette.fromJson(Map<String, dynamic> json) {
    int? readInt(String key) {
      final v = json[key];
      if (v is int) return v;
      if (v is num) return v.toInt();
      return null;
    }

    return RegionColorPalette(
      surface1: readInt('surface1'),
      surface2: readInt('surface2'),
      surface3: readInt('surface3'),
      borderTop: readInt('borderTop'),
      borderRight: readInt('borderRight'),
      borderBottom: readInt('borderBottom'),
      borderLeft: readInt('borderLeft'),
      auxiliary: readInt('auxiliary'),
      text: readInt('text'),
      subText: readInt('subText'),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RegionColorPalette &&
        other.surface1 == surface1 &&
        other.surface2 == surface2 &&
        other.surface3 == surface3 &&
        other.borderTop == borderTop &&
        other.borderRight == borderRight &&
        other.borderBottom == borderBottom &&
        other.borderLeft == borderLeft &&
        other.auxiliary == auxiliary &&
        other.text == text &&
        other.subText == subText;
  }

  @override
  int get hashCode => Object.hash(
    surface1,
    surface2,
    surface3,
    borderTop,
    borderRight,
    borderBottom,
    borderLeft,
    auxiliary,
    text,
    subText,
  );
}

/// Concrete resolved colors for a single UI region ready for painting.
class ResolvedRegionColors {
  final Color surface1;
  final Color surface2;
  final Color surface3;
  final Color borderTop;
  final Color borderRight;
  final Color borderBottom;
  final Color borderLeft;
  final Color auxiliary;
  final Color text;
  final Color subText;

  const ResolvedRegionColors({
    required this.surface1,
    required this.surface2,
    required this.surface3,
    required this.borderTop,
    required this.borderRight,
    required this.borderBottom,
    required this.borderLeft,
    required this.auxiliary,
    required this.text,
    required this.subText,
  });

  ResolvedRegionColors copyWith({
    Color? surface1,
    Color? surface2,
    Color? surface3,
    Color? borderTop,
    Color? borderRight,
    Color? borderBottom,
    Color? borderLeft,
    Color? auxiliary,
    Color? text,
    Color? subText,
  }) {
    return ResolvedRegionColors(
      surface1: surface1 ?? this.surface1,
      surface2: surface2 ?? this.surface2,
      surface3: surface3 ?? this.surface3,
      borderTop: borderTop ?? this.borderTop,
      borderRight: borderRight ?? this.borderRight,
      borderBottom: borderBottom ?? this.borderBottom,
      borderLeft: borderLeft ?? this.borderLeft,
      auxiliary: auxiliary ?? this.auxiliary,
      text: text ?? this.text,
      subText: subText ?? this.subText,
    );
  }

  /// Applies sparse overrides from [override] on top of this resolved base palette.
  ResolvedRegionColors applyOverride(RegionColorPalette? override) {
    if (override == null || override.isEmpty) return this;
    final s1 = override.surface1 != null ? Color(override.surface1!) : surface1;
    final s2 = override.surface2 != null
        ? Color(override.surface2!)
        : (override.surface1 != null ? s1 : surface2);
    final s3 = override.surface3 != null
        ? Color(override.surface3!)
        : (override.surface2 != null ? s2 : (override.surface1 != null ? s1 : surface3));
    return ResolvedRegionColors(
      surface1: s1,
      surface2: s2,
      surface3: s3,
      borderTop: override.borderTop != null ? Color(override.borderTop!) : borderTop,
      borderRight: override.borderRight != null ? Color(override.borderRight!) : borderRight,
      borderBottom: override.borderBottom != null ? Color(override.borderBottom!) : borderBottom,
      borderLeft: override.borderLeft != null ? Color(override.borderLeft!) : borderLeft,
      auxiliary: override.auxiliary != null ? Color(override.auxiliary!) : auxiliary,
      text: override.text != null ? Color(override.text!) : text,
      subText: override.subText != null ? Color(override.subText!) : subText,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ResolvedRegionColors &&
        other.surface1 == surface1 &&
        other.surface2 == surface2 &&
        other.surface3 == surface3 &&
        other.borderTop == borderTop &&
        other.borderRight == borderRight &&
        other.borderBottom == borderBottom &&
        other.borderLeft == borderLeft &&
        other.auxiliary == auxiliary &&
        other.text == text &&
        other.subText == subText;
  }

  @override
  int get hashCode => Object.hash(
    surface1,
    surface2,
    surface3,
    borderTop,
    borderRight,
    borderBottom,
    borderLeft,
    auxiliary,
    text,
    subText,
  );
}
