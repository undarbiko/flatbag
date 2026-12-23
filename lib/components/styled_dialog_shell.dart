import 'package:flutter/material.dart';

import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';
import 'styled_surface.dart';

/// Provides viewport-clamped drag translation for a dialog when dragged by its
/// [DraggableDialogHeader]. Double-clicking the header resets the dialog to center.
class DraggableDialogFrame extends StatefulWidget {
  final Widget child;
  final EdgeInsets insetPadding;

  const DraggableDialogFrame({
    super.key,
    required this.child,
    this.insetPadding = const EdgeInsets.all(20),
  });

  static _DraggableDialogScope? _of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_DraggableDialogScope>();
  }

  @override
  State<DraggableDialogFrame> createState() => _DraggableDialogFrameState();
}

class _DraggableDialogFrameState extends State<DraggableDialogFrame> {
  Offset _offset = Offset.zero;

  void _handleDrag(Offset delta, Size viewportSize) {
    final maxDx = (viewportSize.width * 0.45).clamp(80.0, 900.0);
    final maxDy = (viewportSize.height * 0.42).clamp(60.0, 600.0);
    setState(() {
      _offset = Offset(
        (_offset.dx + delta.dx).clamp(-maxDx, maxDx),
        (_offset.dy + delta.dy).clamp(-maxDy, maxDy),
      );
    });
  }

  void _resetOffset() {
    if (_offset != Offset.zero) {
      setState(() => _offset = Offset.zero);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewportSize = MediaQuery.sizeOf(context);
    return _DraggableDialogScope(
      onDrag: (delta) => _handleDrag(delta, viewportSize),
      onReset: _resetOffset,
      child: Transform.translate(
        offset: _offset,
        child: widget.child,
      ),
    );
  }
}

class _DraggableDialogScope extends InheritedWidget {
  final ValueChanged<Offset> onDrag;
  final VoidCallback onReset;

  const _DraggableDialogScope({
    required this.onDrag,
    required this.onReset,
    required super.child,
  });

  @override
  bool updateShouldNotify(covariant _DraggableDialogScope oldWidget) => false;
}

/// Wraps a dialog header bar so dragging it moves the enclosing [DraggableDialogFrame]
/// and double-clicking re-centers it.
class DraggableDialogHeader extends StatelessWidget {
  final Widget child;

  const DraggableDialogHeader({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final scope = DraggableDialogFrame._of(context);
    if (scope == null) return child;
    return MouseRegion(
      cursor: SystemMouseCursors.move,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onPanUpdate: (details) => scope.onDrag(details.delta),
        onDoubleTap: scope.onReset,
        child: child,
      ),
    );
  }
}

/// Standardized popup/dialog container honoring `ThemeRegionId.popup` and
/// `ThemeRegionId.popupHeader` surface, border, and color settings.
class StyledDialogShell extends StatelessWidget {
  final String title;
  final IconData? leadingIcon;
  final double width;
  final double height;
  final Widget child;
  final VoidCallback? onClose;

  const StyledDialogShell({
    super.key,
    required this.title,
    this.leadingIcon,
    required this.width,
    required this.height,
    required this.child,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final style = AppStyleThemeData.of(context);
    final popupColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.popup);
    final headerColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.popupHeader);

    return DraggableDialogFrame(
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width, maxHeight: height),
          child: StyledRegionBox(
            region: ThemeRegionId.popup,
            width: width,
            height: height,
            showShadow: true,
            shadowScale: 1.2,
            showGloss: false,
            regionColorsOverride: popupColors,
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  DraggableDialogHeader(
                    child: StyledRegionBox(
                      region: ThemeRegionId.popupHeader,
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.0,
                        vertical: style.isDefault ? 8.0 : (style.internalPadding * 0.7).clamp(6.0, 12.0),
                      ),
                      showShadow: false,
                      child: Row(
                        children: [
                          if (leadingIcon != null) ...[
                            Icon(leadingIcon, size: 19, color: headerColors.text),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: headerColors.text,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.close, size: 20, color: headerColors.text),
                            tooltip: 'Close',
                            visualDensity: VisualDensity.compact,
                            onPressed: onClose ?? () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tab bar for dialogs and popups supporting all 4 [PopupTabStyle] variants:
/// `underline`, `boxed`, `pill`, and `classicFolder`, sized according to
/// the active style's [InputSizeFactor] (`wide` keeps the default 46px height).
class StyledPopupTabBar extends StatelessWidget {
  final List<Widget> tabs;
  final TabController? controller;
  final bool isScrollable;

  const StyledPopupTabBar({
    super.key,
    required this.tabs,
    this.controller,
    this.isScrollable = false,
  });

  static double tabHeightFor(InputSizeFactor factor) {
    switch (factor) {
      case InputSizeFactor.veryCompact:
        return 28.0;
      case InputSizeFactor.compact:
        return 32.0;
      case InputSizeFactor.normal:
        return 38.0;
      case InputSizeFactor.wide:
        return 46.0;
    }
  }

  List<Widget> _resizeTabs(double height) {
    return [
      for (final tab in tabs)
        if (tab is Tab && tab.height == null)
          Tab(
            key: tab.key,
            text: tab.text,
            icon: tab.icon,
            iconMargin: tab.iconMargin,
            height: height,
            child: tab.child,
          )
        else
          tab,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = AppStyleThemeData.of(context);
    final customColors = theme.extension<AppCustomThemeColors>();
    final popupColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.popup);
    final activeBg = customColors?.selectedItemBackground ?? theme.colorScheme.primaryContainer;
    final activeFg = customColors?.selectedItemText ?? theme.colorScheme.onPrimaryContainer;
    final inactiveFg = popupColors.subText;
    final accent = popupColors.auxiliary;
    final outline = popupColors.borderBottom;

    final sizeFactor = style.inputSizeFactor;
    final double tabHeight = tabHeightFor(sizeFactor);
    final double fontSize = sizeFactor.fontSize;
    final labelStyle = TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600);
    final unselectedLabelStyle = TextStyle(fontSize: fontSize, fontWeight: FontWeight.w500);
    final double verticalPad = switch (sizeFactor) {
      InputSizeFactor.veryCompact => 2.0,
      InputSizeFactor.compact => 3.0,
      InputSizeFactor.normal => 3.5,
      InputSizeFactor.wide => 4.0,
    };
    final double horizontalPad = switch (sizeFactor) {
      InputSizeFactor.veryCompact => 6.0,
      InputSizeFactor.compact => 7.0,
      InputSizeFactor.normal => 8.0,
      InputSizeFactor.wide => 8.0,
    };
    final resizedTabs = _resizeTabs(tabHeight);
    final tabLabelPadding = EdgeInsets.symmetric(horizontal: sizeFactor.horizontalPadding);

    switch (style.popupTabStyle) {
      case PopupTabStyle.underline:
        return TabBar(
          key: const Key('styled_popup_tab_bar'),
          controller: controller,
          isScrollable: isScrollable,
          labelColor: popupColors.text,
          unselectedLabelColor: inactiveFg,
          labelStyle: labelStyle,
          unselectedLabelStyle: unselectedLabelStyle,
          labelPadding: tabLabelPadding,
          indicatorColor: accent,
          dividerColor: outline,
          tabs: resizedTabs,
        );

      case PopupTabStyle.boxed:
        return Container(
          key: const Key('styled_popup_tab_bar'),
          decoration: BoxDecoration(
            color: popupColors.surface2,
            border: Border(bottom: BorderSide(color: outline, width: 1.0)),
          ),
          padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: verticalPad),
          child: TabBar(
            controller: controller,
            isScrollable: isScrollable,
            dividerColor: Colors.transparent,
            labelColor: activeFg,
            unselectedLabelColor: inactiveFg,
            labelStyle: labelStyle,
            unselectedLabelStyle: unselectedLabelStyle,
            labelPadding: tabLabelPadding,
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(
              color: activeBg,
              borderRadius: BorderRadius.circular(style.resolveCornerRadius(style.buttonCornerRadius).clamp(0.0, 8.0)),
              border: Border.all(color: accent, width: 1.0),
            ),
            tabs: resizedTabs,
          ),
        );

      case PopupTabStyle.pill:
        final double outerRadius = (tabHeight / 2) + verticalPad + 2;
        final double innerRadius = (tabHeight / 2);
        return Container(
          key: const Key('styled_popup_tab_bar'),
          margin: EdgeInsets.symmetric(horizontal: 12, vertical: verticalPad + 1),
          padding: EdgeInsets.all(verticalPad),
          decoration: BoxDecoration(
            color: popupColors.surface2,
            borderRadius: BorderRadius.circular(outerRadius),
            border: Border.all(color: outline, width: 1.0),
          ),
          child: TabBar(
            controller: controller,
            isScrollable: isScrollable,
            dividerColor: Colors.transparent,
            labelColor: activeFg,
            unselectedLabelColor: inactiveFg,
            labelStyle: labelStyle,
            unselectedLabelStyle: unselectedLabelStyle,
            labelPadding: tabLabelPadding,
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(
              color: activeBg,
              borderRadius: BorderRadius.circular(innerRadius),
            ),
            tabs: resizedTabs,
          ),
        );

      case PopupTabStyle.classicFolder:
        final hi = customColors?.bevelHighlightColor ?? Colors.white;
        final lo = customColors?.bevelShadowColor ?? const Color(0xFF808080);
        return Container(
          key: const Key('styled_popup_tab_bar'),
          decoration: BoxDecoration(
            color: popupColors.surface2,
            border: Border(bottom: BorderSide(color: lo, width: 1.25)),
          ),
          padding: EdgeInsets.only(left: horizontalPad + 2, right: horizontalPad + 2, top: verticalPad + 2),
          child: TabBar(
            controller: controller,
            isScrollable: isScrollable,
            dividerColor: Colors.transparent,
            labelColor: popupColors.text,
            unselectedLabelColor: inactiveFg,
            labelStyle: labelStyle,
            unselectedLabelStyle: unselectedLabelStyle,
            labelPadding: tabLabelPadding,
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(
              color: popupColors.surface1,
              border: Border(
                top: BorderSide(color: hi, width: 1.5),
                left: BorderSide(color: hi, width: 1.5),
                right: BorderSide(color: lo, width: 1.5),
                bottom: BorderSide(color: popupColors.surface1, width: 2.0),
              ),
            ),
            tabs: resizedTabs,
          ),
        );
    }
  }
}
