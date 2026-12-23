import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';
import 'styled_surface.dart';

enum _FrameButtonKind { minimize, maximize, close }

/// Configurable custom window title bar that obeys the active [AppStyleTheme]
/// and [AppCustomThemeColors] (`header` and `frameButton` region specs, optional bottom separator,
/// BeOS transparent cutout tab mode, button placement/order/shape/alignment).
class StyledWindowTitleBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? leadingIcon;
  final AppStyleTheme? styleOverride;
  final AppCustomThemeColors? customColorsOverride;
  final VoidCallback? onMinimize;
  final VoidCallback? onMaximize;
  final VoidCallback? onClose;
  final bool enableWindowDrag;
  final bool isBeosCutoutActive;
  final double? heightOverride;

  const StyledWindowTitleBar({
    super.key,
    required this.title,
    this.leadingIcon,
    this.styleOverride,
    this.customColorsOverride,
    this.onMinimize,
    this.onMaximize,
    this.onClose,
    this.enableWindowDrag = true,
    this.isBeosCutoutActive = false,
    this.heightOverride,
  });

  /// Canonical width of the BeOS title tab so layout and native click-through mask match exactly.
  static double beosTabWidthFor(AppStyleTheme style) =>
      style.titleAlignment == StyleTitleAlignment.center ? 320.0 : 280.0;

  double get _resolvedHeight {
    final base = heightOverride ?? (styleOverride?.titleBarHeight ?? BuiltInStyleThemes.defaultStyle.titleBarHeight);
    final style = styleOverride ?? BuiltInStyleThemes.defaultStyle;
    final sepExtra = (!style.isDefault &&
            style.titleBarStyle != StyleTitleBarMode.beosTab &&
            style.headerShowBottomSeparator &&
            style.headerSeparatorType != RegionBorderType.none &&
            style.headerSeparatorWidth > 0.01)
        ? (style.headerSeparatorType == RegionBorderType.doubleLine ||
                style.headerSeparatorType == RegionBorderType.etched
            ? (style.headerSeparatorWidth * 2.0 + 1.0).clamp(3.0, 10.0)
            : style.headerSeparatorWidth)
        : 0.0;
    return base + sepExtra;
  }

  @override
  Size get preferredSize => Size.fromHeight(_resolvedHeight);

  /// Computes a contrast-safe title text color against [background], preserving [preferred]
  /// whenever contrast is legible (>= 3.2:1).
  static Color resolveTitleTextColor(Color preferred, Color background) {
    final l1 = preferred.computeLuminance();
    final l2 = background.computeLuminance();
    final lighter = l1 > l2 ? l1 : l2;
    final darker = l1 > l2 ? l2 : l1;
    final ratio = (lighter + 0.05) / (darker + 0.05);
    if (ratio >= 3.2) return preferred;
    return l2 < 0.45 ? Colors.white : const Color(0xFF111111);
  }

  List<_FrameButtonKind> _orderedButtons(StyleFrameButtonOrder order) {
    switch (order) {
      case StyleFrameButtonOrder.minMaxClose:
        return const [_FrameButtonKind.minimize, _FrameButtonKind.maximize, _FrameButtonKind.close];
      case StyleFrameButtonOrder.closeMinMax:
        return const [_FrameButtonKind.close, _FrameButtonKind.minimize, _FrameButtonKind.maximize];
      case StyleFrameButtonOrder.closeMaxMin:
        return const [_FrameButtonKind.close, _FrameButtonKind.maximize, _FrameButtonKind.minimize];
      case StyleFrameButtonOrder.maxMinClose:
        return const [_FrameButtonKind.maximize, _FrameButtonKind.minimize, _FrameButtonKind.close];
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = styleOverride ?? AppStyleThemeData.of(context);
    final customColors = customColorsOverride ?? theme.extension<AppCustomThemeColors>();
    final height = heightOverride ?? style.titleBarHeight;

    final headerSpec = style.resolveRegion(ThemeRegionId.header);
    final headerColors = customColors?.resolveRegion(ThemeRegionId.header) ??
        AppCustomThemeColors.resolveForContext(context, ThemeRegionId.header);
    final frameBtnSpec = style.resolveRegion(ThemeRegionId.frameButton);

    final titleColor = customColors != null
        ? headerColors.text
        : resolveTitleTextColor(theme.colorScheme.onSurface, headerColors.surface1);
    final bevelHighlight = customColors?.bevelHighlightColor ??
        (theme.brightness == Brightness.dark ? const Color(0xFF5A6270) : Colors.white);
    final bevelShadow = customColors?.bevelShadowColor ??
        (theme.brightness == Brightness.dark ? const Color(0xFF101318) : const Color(0xFF808080));

    final isDefault = style.isDefault;

    if (style.titleBarStyle == StyleTitleBarMode.beosTab) {
      return _buildBeosTabTitleBar(
        context: context,
        style: style,
        headerSpec: headerSpec,
        headerColors: headerColors,
        frameBtnSpec: frameBtnSpec,
        customColors: customColors,
        height: height,
        titleColor: titleColor,
        bevelHighlight: bevelHighlight,
        bevelShadow: bevelShadow,
      );
    }

    final buttons = _orderedButtons(style.frameButtonOrder);
    final leftButtons = style.frameButtonPlacement == StyleFrameButtonPlacement.left
        ? buttons
        : (style.frameButtonPlacement == StyleFrameButtonPlacement.split
            ? const [_FrameButtonKind.close]
            : const <_FrameButtonKind>[]);
    final rightButtons = style.frameButtonPlacement == StyleFrameButtonPlacement.right
        ? buttons
        : (style.frameButtonPlacement == StyleFrameButtonPlacement.split
            ? const [_FrameButtonKind.minimize, _FrameButtonKind.maximize]
            : const <_FrameButtonKind>[]);

    Widget buildTitleContent() {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leadingIcon != null) ...[
            leadingIcon!,
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: (height * 0.37).clamp(12.0, 16.0),
                fontWeight: isDefault ? FontWeight.w500 : FontWeight.w600,
                color: titleColor,
              ),
            ),
          ),
        ],
      );
    }

    final dragTitle = _maybeWrapDrag(
      Container(
        height: height,
        alignment: style.titleAlignment == StyleTitleAlignment.center ? Alignment.center : Alignment.centerLeft,
        padding: EdgeInsets.symmetric(horizontal: leftButtons.isEmpty ? 14.0 : 8.0),
        child: buildTitleContent(),
      ),
    );

    Widget barBody;
    if (style.titleAlignment == StyleTitleAlignment.center) {
      barBody = Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(child: dragTitle),
          if (leftButtons.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.only(left: style.frameButtonSpacing > 0 ? 8.0 : 4.0),
                child: _buildButtonGroup(
                  context: context,
                  buttons: leftButtons,
                  style: style,
                  frameBtnSpec: frameBtnSpec,
                  customColors: customColors,
                  barHeight: height,
                  titleColor: titleColor,
                  bevelHighlight: bevelHighlight,
                  bevelShadow: bevelShadow,
                ),
              ),
            ),
          if (rightButtons.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: EdgeInsets.only(
                  right: style.frameButtonShape == StyleFrameButtonShape.rectangle && style.frameButtonSpacing == 0
                      ? 0.0
                      : 8.0,
                ),
                child: _buildButtonGroup(
                  context: context,
                  buttons: rightButtons,
                  style: style,
                  frameBtnSpec: frameBtnSpec,
                  customColors: customColors,
                  barHeight: height,
                  titleColor: titleColor,
                  bevelHighlight: bevelHighlight,
                  bevelShadow: bevelShadow,
                ),
              ),
            ),
        ],
      );
    } else {
      barBody = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (leftButtons.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(left: style.frameButtonSpacing > 0 ? 8.0 : 4.0),
              child: _buildButtonGroup(
                context: context,
                buttons: leftButtons,
                style: style,
                frameBtnSpec: frameBtnSpec,
                customColors: customColors,
                barHeight: height,
                titleColor: titleColor,
                bevelHighlight: bevelHighlight,
                bevelShadow: bevelShadow,
              ),
            ),
          Expanded(child: dragTitle),
          if (rightButtons.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(
                right: style.frameButtonShape == StyleFrameButtonShape.rectangle && style.frameButtonSpacing == 0
                    ? 0.0
                    : 8.0,
              ),
              child: _buildButtonGroup(
                context: context,
                buttons: rightButtons,
                style: style,
                frameBtnSpec: frameBtnSpec,
                customColors: customColors,
                barHeight: height,
                titleColor: titleColor,
                bevelHighlight: bevelHighlight,
                bevelShadow: bevelShadow,
              ),
            ),
        ],
      );
    }

    final topRadius = style.windowCornerRadius > 0 ? Radius.circular(style.windowCornerRadius) : Radius.zero;
    final bool showSep = !isDefault &&
        style.headerShowBottomSeparator &&
        style.headerSeparatorType != RegionBorderType.none &&
        style.headerSeparatorWidth > 0.01;

    final headerSurface = StyledSurface(
      height: height,
      styleOverride: style,
      customColorsOverride: customColors,
      regionStyle: headerSpec.copyWith(
        border: headerSpec.border.copyWith(cornerRadius: 0.0),
      ),
      regionColors: headerColors,
      color: headerColors.surface1,
      radius: 0.0,
      applyOpacity: !isDefault,
      showShadow: false,
      showGloss: !isDefault && headerSpec.surface.type != SurfaceFillType.glossy && style.glossiness >= 0.35,
      glossScale: 0.7,
      showDithering: !isDefault,
      child: barBody,
    );

    return Column(
      key: const Key('styled_window_title_bar'),
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.only(topLeft: topRadius, topRight: topRadius),
          child: headerSurface,
        ),
        if (showSep)
          StyledSeparatorLine(
            key: const Key('header_bottom_separator'),
            color: headerColors.auxiliary,
            highlightColor: bevelHighlight,
            thickness: style.headerSeparatorWidth,
            type: style.headerSeparatorType,
          ),
      ],
    );
  }

  Widget _buildBeosTabTitleBar({
    required BuildContext context,
    required AppStyleTheme style,
    required RegionStyleSpec headerSpec,
    required ResolvedRegionColors headerColors,
    required RegionStyleSpec frameBtnSpec,
    required AppCustomThemeColors? customColors,
    required double height,
    required Color titleColor,
    required Color bevelHighlight,
    required Color bevelShadow,
  }) {
    final theme = Theme.of(context);
    final stripBg = isBeosCutoutActive
        ? Colors.transparent
        : (customColors?.pageBackground ?? theme.scaffoldBackgroundColor);
    final tabWidth = beosTabWidthFor(style);
    final windowFrameColors = customColors?.resolveRegion(ThemeRegionId.windowFrame) ??
        AppCustomThemeColors.resolveForContext(context, ThemeRegionId.windowFrame);
    final windowBorderColor = windowFrameColors.borderTop;

    final tabSpec = headerSpec.copyWith(
      border: headerSpec.border.hasVisibleBorder
          ? headerSpec.border
          : const BorderStyleSpec(
              showTop: true,
              showRight: true,
              showBottom: false,
              showLeft: true,
              type: RegionBorderType.bevelRaised,
              width: 1.5,
              cornerRadius: 0.0,
            ),
    );

    return SizedBox(
      key: const Key('styled_window_title_bar'),
      height: height,
      child: ColoredBox(
        color: stripBg,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SizedBox(
              width: tabWidth,
              height: height,
              child: StyledSurface(
                key: const Key('beos_title_tab'),
                height: height,
                styleOverride: style,
                customColorsOverride: customColors,
                regionStyle: tabSpec,
                regionColors: headerColors,
                color: headerColors.surface1,
                radius: tabSpec.border.cornerRadius,
                showShadow: false,
                child: Row(
                  children: [
                    const SizedBox(width: 6),
                    _buildFrameButton(
                      context: context,
                      kind: _FrameButtonKind.close,
                      style: style,
                      frameBtnSpec: frameBtnSpec,
                      customColors: customColors,
                      barHeight: height,
                      titleColor: titleColor,
                      bevelHighlight: bevelHighlight,
                      bevelShadow: bevelShadow,
                    ),
                    Expanded(
                      child: _maybeWrapDrag(
                        Container(
                          height: height,
                          alignment: style.titleAlignment == StyleTitleAlignment.center
                              ? Alignment.center
                              : Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (leadingIcon != null) ...[
                                leadingIcon!,
                                const SizedBox(width: 6),
                              ],
                              Flexible(
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: (height * 0.37).clamp(11.5, 15.0),
                                    fontWeight: FontWeight.w700,
                                    color: titleColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    _buildButtonGroup(
                      context: context,
                      buttons: const [_FrameButtonKind.minimize, _FrameButtonKind.maximize],
                      style: style,
                      frameBtnSpec: frameBtnSpec,
                      customColors: customColors,
                      barHeight: height,
                      titleColor: titleColor,
                      bevelHighlight: bevelHighlight,
                      bevelShadow: bevelShadow,
                    ),
                    const SizedBox(width: 6),
                  ],
                ),
              ),
            ),
            Expanded(
              child: isBeosCutoutActive
                  ? SizedBox(
                      key: const Key('beos_cutout_transparent_area'),
                      height: height,
                    )
                  : _maybeWrapDrag(
                      Container(
                        height: height,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: style.headerShowBottomSeparator ? headerColors.auxiliary : windowBorderColor,
                              width: style.headerSeparatorWidth.clamp(1.0, 3.0),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildButtonGroup({
    required BuildContext context,
    required List<_FrameButtonKind> buttons,
    required AppStyleTheme style,
    required RegionStyleSpec frameBtnSpec,
    required AppCustomThemeColors? customColors,
    required double barHeight,
    required Color titleColor,
    required Color bevelHighlight,
    required Color bevelShadow,
  }) {
    final children = <Widget>[];
    for (int i = 0; i < buttons.length; i++) {
      final kind = buttons[i];
      if (i > 0) {
        final extraGap = kind == _FrameButtonKind.close ? style.frameButtonGapBeforeClose : 0.0;
        final spacing = style.frameButtonSpacing + extraGap;
        if (spacing > 0) {
          children.add(SizedBox(width: spacing));
        }
      }
      children.add(
        _buildFrameButton(
          context: context,
          kind: kind,
          style: style,
          frameBtnSpec: frameBtnSpec,
          customColors: customColors,
          barHeight: barHeight,
          titleColor: titleColor,
          bevelHighlight: bevelHighlight,
          bevelShadow: bevelShadow,
        ),
      );
    }

    return SizedBox(
      height: barHeight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: style.frameButtonVerticalAlign.crossAxisAlignment,
        children: children,
      ),
    );
  }

  Widget _buildFrameButton({
    required BuildContext context,
    required _FrameButtonKind kind,
    required AppStyleTheme style,
    required RegionStyleSpec frameBtnSpec,
    required AppCustomThemeColors? customColors,
    required double barHeight,
    required Color titleColor,
    required Color bevelHighlight,
    required Color bevelShadow,
  }) {
    final Color? normalBg;
    final Color hoverBg;
    final Color iconColor;
    final IconData icon;
    final String tooltip;
    final VoidCallback? onPressed;
    final Key buttonKey;

    switch (kind) {
      case _FrameButtonKind.minimize:
        normalBg = customColors?.windowMinimizeBackground;
        hoverBg = customColors?.windowMinimizeHover ?? Colors.black.withValues(alpha: 0.12);
        iconColor = customColors?.windowMinimizeIcon ?? titleColor;
        icon = Icons.minimize;
        tooltip = 'Minimize';
        onPressed = onMinimize;
        buttonKey = const Key('frame_btn_minimize');
        break;
      case _FrameButtonKind.maximize:
        normalBg = customColors?.windowMaximizeBackground;
        hoverBg = customColors?.windowMaximizeHover ?? Colors.black.withValues(alpha: 0.12);
        iconColor = customColors?.windowMaximizeIcon ?? titleColor;
        icon = Icons.crop_square;
        tooltip = 'Maximize';
        onPressed = onMaximize;
        buttonKey = const Key('frame_btn_maximize');
        break;
      case _FrameButtonKind.close:
        normalBg = customColors?.windowCloseBackground;
        hoverBg = customColors?.windowCloseHover ?? const Color(0xFFE53935);
        iconColor = customColors?.windowCloseIcon ?? titleColor;
        icon = Icons.close;
        tooltip = 'Close';
        onPressed = onClose;
        buttonKey = const Key('frame_btn_close');
        break;
    }

    final maxBtnH = (barHeight - 2).clamp(14.0, barHeight);
    final btnH = style.frameButtonShape == StyleFrameButtonShape.rectangle && style.frameButtonSpacing == 0
        ? barHeight
        : style.frameButtonSize.clamp(14.0, maxBtnH);
    final btnW = style.frameButtonShape == StyleFrameButtonShape.rectangle
        ? (btnH * 1.28).clamp(24.0, 48.0)
        : btnH;

    return _StyledFrameButton(
      key: buttonKey,
      width: btnW,
      height: btnH,
      icon: icon,
      tooltip: tooltip,
      normalBg: normalBg,
      hoverBg: hoverBg,
      iconColor: iconColor,
      style: style,
      frameBtnSpec: frameBtnSpec,
      customColors: customColors,
      bevelHighlight: bevelHighlight,
      bevelShadow: bevelShadow,
      onPressed: onPressed,
    );
  }

  Widget _maybeWrapDrag(Widget child) {
    if (!enableWindowDrag) return child;
    return DragToMoveArea(child: child);
  }
}

class _StyledFrameButton extends StatefulWidget {
  final double width;
  final double height;
  final IconData icon;
  final String tooltip;
  final Color? normalBg;
  final Color hoverBg;
  final Color iconColor;
  final AppStyleTheme style;
  final RegionStyleSpec frameBtnSpec;
  final AppCustomThemeColors? customColors;
  final Color bevelHighlight;
  final Color bevelShadow;
  final VoidCallback? onPressed;

  const _StyledFrameButton({
    super.key,
    required this.width,
    required this.height,
    required this.icon,
    required this.tooltip,
    required this.normalBg,
    required this.hoverBg,
    required this.iconColor,
    required this.style,
    required this.frameBtnSpec,
    required this.customColors,
    required this.bevelHighlight,
    required this.bevelShadow,
    required this.onPressed,
  });

  @override
  State<_StyledFrameButton> createState() => _StyledFrameButtonState();
}

class _StyledFrameButtonState extends State<_StyledFrameButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final shape = widget.style.frameButtonShape;
    final isTrafficLight = shape == StyleFrameButtonShape.circle && widget.height <= 18.0;
    final bgColor = _hovered || _pressed ? widget.hoverBg : (widget.normalBg ?? Colors.transparent);

    final effectiveIconColor =
        _hovered && widget.hoverBg.computeLuminance() < 0.35 && widget.iconColor.computeLuminance() < 0.35
            ? Colors.white
            : widget.iconColor;

    final iconSize = isTrafficLight
        ? (widget.height * 0.68).clamp(8.0, 12.0)
        : (widget.height * 0.56).clamp(11.0, 18.0);
    final showIcon = !widget.style.frameButtonIconOnHoverOnly || _hovered || _pressed;

    final Widget innerContent = showIcon
        ? Icon(widget.icon, size: iconSize, color: effectiveIconColor)
        : const SizedBox.shrink();

    final StyleComponentShape surfaceShape = switch (shape) {
      StyleFrameButtonShape.circle => StyleComponentShape.pill,
      StyleFrameButtonShape.square || StyleFrameButtonShape.rectangle => StyleComponentShape.rectangle,
      StyleFrameButtonShape.roundedSquare => StyleComponentShape.rounded,
    };

    final double radius = switch (shape) {
      StyleFrameButtonShape.circle => widget.height,
      StyleFrameButtonShape.square || StyleFrameButtonShape.rectangle => 0.0,
      StyleFrameButtonShape.roundedSquare => widget.frameBtnSpec.border.cornerRadius > 0
          ? widget.frameBtnSpec.border.cornerRadius
          : 4.0,
    };

    final baseBorder = widget.frameBtnSpec.border;
    final BorderStyleSpec effectiveBorder = isTrafficLight && !baseBorder.hasVisibleBorder
        ? const BorderStyleSpec(
            showTop: true,
            showRight: true,
            showBottom: true,
            showLeft: true,
            type: RegionBorderType.solid,
            width: 0.75,
          )
        : (_pressed && baseBorder.type == RegionBorderType.bevelRaised
            ? baseBorder.copyWith(type: RegionBorderType.bevelSunken)
            : baseBorder);

    final frameColors = widget.customColors?.resolveRegion(ThemeRegionId.frameButton) ??
        AppCustomThemeColors.resolveForContext(context, ThemeRegionId.frameButton);

    final btnVisual = StyledSurface(
      width: widget.width,
      height: widget.height,
      alignment: Alignment.center,
      styleOverride: widget.style,
      customColorsOverride: widget.customColors,
      shapeOverride: surfaceShape,
      allowPill: shape == StyleFrameButtonShape.circle,
      radius: radius,
      regionStyle: widget.frameBtnSpec.copyWith(border: effectiveBorder),
      regionColors: frameColors.copyWith(
        surface1: bgColor,
        surface2: Color.lerp(bgColor, Colors.white, 0.22) ?? bgColor,
        surface3: Color.lerp(bgColor, Colors.black, 0.16) ?? bgColor,
        borderTop: isTrafficLight ? Colors.black.withValues(alpha: 0.2) : frameColors.borderTop,
        borderRight: isTrafficLight ? Colors.black.withValues(alpha: 0.2) : frameColors.borderRight,
        borderBottom: isTrafficLight ? Colors.black.withValues(alpha: 0.2) : frameColors.borderBottom,
        borderLeft: isTrafficLight ? Colors.black.withValues(alpha: 0.2) : frameColors.borderLeft,
      ),
      color: bgColor,
      applyOpacity: false,
      showShadow: false,
      showGloss: !widget.style.isDefault && shape != StyleFrameButtonShape.rectangle && widget.style.glossiness > 0.2,
      glossScale: 0.7,
      showDithering: false,
      child: innerContent,
    );

    return Tooltip(
      message: widget.tooltip,
      waitDuration: const Duration(milliseconds: 500),
      child: MouseRegion(
        cursor: widget.onPressed != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() {
          _hovered = false;
          _pressed = false;
        }),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: widget.onPressed != null ? (_) => setState(() => _pressed = true) : null,
          onTapUp: widget.onPressed != null ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: () => setState(() => _pressed = false),
          onTap: widget.onPressed,
          child: btnVisual,
        ),
      ),
    );
  }
}
