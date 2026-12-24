import 'package:flutter/material.dart';

import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';
import 'styled_surface.dart';

/// Shared fixed-height floating-label frame used by [AppSearchField] and labeled [AppDropdown]
/// so toolbar search inputs and dropdowns align to the exact same pixel height across all styles,
/// [InputLabelPlacement] modes (`onOutline`, `above`, `inline`), [InputSizeFactor] presets
/// (`veryCompact`, `compact`, `normal`, `wide`), and font scales.
class AppLabeledFieldFrame extends StatelessWidget {
  final String labelText;
  final bool isFocused;
  final bool isHovered;
  final bool enabled;
  final Color? fillColor;
  final double borderRadius;
  final EdgeInsetsGeometry? contentPadding;
  final Widget child;

  const AppLabeledFieldFrame({
    super.key,
    required this.labelText,
    required this.child,
    this.isFocused = false,
    this.isHovered = false,
    this.enabled = true,
    this.fillColor,
    this.borderRadius = 4.0,
    this.contentPadding,
  });

  static double boxHeightFor(BuildContext context) {
    final style = AppStyleThemeData.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    return (style.inputSizeFactor.baseBoxHeight * textScale).clamp(26.0, 62.0);
  }

  static double labelTopInsetFor(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    return (6.0 * textScale).clamp(5.0, 10.0);
  }

  static double aboveLabelHeightFor(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    return (16.0 * textScale).clamp(14.0, 24.0);
  }

  static double totalHeightFor(BuildContext context) {
    final style = AppStyleThemeData.of(context);
    final boxH = boxHeightFor(context);
    switch (style.inputLabelPlacement) {
      case InputLabelPlacement.onOutline:
        return boxH + labelTopInsetFor(context);
      case InputLabelPlacement.above:
        return boxH + aboveLabelHeightFor(context);
      case InputLabelPlacement.inline:
        return boxH;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final customColors = theme.extension<AppCustomThemeColors>();
    final style = AppStyleThemeData.of(context);
    final inputSpec = style.resolveRegion(ThemeRegionId.input);
    final inputColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.input);
    final isDark = theme.brightness == Brightness.dark;

    final boxHeight = boxHeightFor(context);
    final resolvedPad = contentPadding ??
        EdgeInsets.symmetric(horizontal: style.inputSizeFactor.horizontalPadding);

    final accentColor = inputColors.auxiliary;
    final defaultOutline = customColors != null
        ? inputColors.borderTop
        : theme.colorScheme.outline.withValues(alpha: isDark ? 0.72 : 0.85);
    final borderColor = !enabled
        ? defaultOutline.withValues(alpha: 0.4)
        : isFocused
        ? accentColor
        : isHovered
        ? inputColors.text.withValues(alpha: 0.65)
        : defaultOutline;

    final resolvedBg = fillColor ?? inputColors.surface1;
    final labelBg = customColors?.pageBackground ?? theme.scaffoldBackgroundColor;
    final labelColor = !enabled
        ? inputColors.subText.withValues(alpha: 0.45)
        : isFocused
        ? accentColor
        : inputColors.subText;

    final effectiveRadius = style.isDefault
        ? borderRadius
        : style.resolveCornerRadius(inputSpec.border.cornerRadius, allowStadium: true);
    final borderWidth = isFocused
        ? (style.isDefault ? 1.5 : (inputSpec.border.width + 0.5).clamp(1.25, 4.5))
        : (style.isDefault ? 1.0 : inputSpec.border.width);

    final bool hasCustomInputRegion = style.regionStyles.containsKey(ThemeRegionId.input) ||
        (customColors?.regionOverrides.containsKey(ThemeRegionId.input) ?? false);

    final Widget fieldBox;
    if (style.isDefault && !hasCustomInputRegion) {
      fieldBox = Container(
        height: boxHeight,
        padding: resolvedPad,
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: resolvedBg,
          borderRadius: BorderRadius.circular(effectiveRadius),
          border: Border.all(color: borderColor, width: borderWidth),
        ),
        child: child,
      );
    } else {
      final effectiveColors = isFocused
          ? inputColors.copyWith(
              surface1: resolvedBg,
              borderTop: accentColor,
              borderRight: accentColor,
              borderBottom: accentColor,
              borderLeft: accentColor,
            )
          : inputColors.copyWith(surface1: resolvedBg);
      fieldBox = StyledSurface(
        height: boxHeight,
        padding: resolvedPad,
        alignment: Alignment.centerLeft,
        styleOverride: style,
        customColorsOverride: customColors,
        regionStyle: inputSpec.copyWith(
          border: inputSpec.border.copyWith(width: borderWidth),
        ),
        regionColors: effectiveColors,
        color: resolvedBg,
        radius: inputSpec.border.cornerRadius,
        allowPill: true,
        showShadow: false,
        showGloss: false,
        child: child,
      );
    }

    switch (style.inputLabelPlacement) {
      case InputLabelPlacement.inline:
        return SizedBox(
          height: boxHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '$labelText:',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: (style.inputSizeFactor.fontSize - 1.0).clamp(10.5, 13.5),
                  fontWeight: FontWeight.w500,
                  color: labelColor,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(child: fieldBox),
            ],
          ),
        );

      case InputLabelPlacement.above:
        final aboveH = aboveLabelHeightFor(context);
        return SizedBox(
          height: boxHeight + aboveH,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: aboveH,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    labelText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.0,
                      fontWeight: FontWeight.w500,
                      color: labelColor,
                    ),
                  ),
                ),
              ),
              fieldBox,
            ],
          ),
        );

      case InputLabelPlacement.onOutline:
        final labelTop = labelTopInsetFor(context);
        return SizedBox(
          height: boxHeight + labelTop,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: labelTop,
                height: boxHeight,
                child: fieldBox,
              ),
              Positioned(
                left: style.resolveRegionShape(ThemeRegionId.input) == StyleComponentShape.pill && !style.isDefault
                    ? 14
                    : 9,
                top: 0,
                child: IgnorePointer(
                  child: Container(
                    color: labelBg,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      labelText,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.15,
                        color: labelColor,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }
}

/// Custom fixed-height search input built on [EditableText] inside [AppLabeledFieldFrame]
/// so its height, border, bevel, label placement, and size factor match toolbar dropdowns exactly.
class AppSearchField extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String labelText;
  final String hintText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final double? fontSize;

  const AppSearchField({
    super.key,
    required this.controller,
    this.focusNode,
    required this.labelText,
    required this.hintText,
    required this.onChanged,
    required this.onClear,
    this.fontSize,
  });

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  FocusNode? _ownedFocusNode;
  FocusNode get _focusNode => widget.focusNode ?? (_ownedFocusNode ??= FocusNode(debugLabel: 'AppSearchField'));
  bool _isHovered = false;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
    _isFocused = _focusNode.hasFocus;
  }

  @override
  void didUpdateWidget(covariant AppSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      final oldNode = oldWidget.focusNode ?? _ownedFocusNode;
      oldNode?.removeListener(_handleFocusChange);
      if (widget.focusNode != null) {
        _ownedFocusNode?.dispose();
        _ownedFocusNode = null;
      }
      _focusNode.addListener(_handleFocusChange);
      _isFocused = _focusNode.hasFocus;
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _ownedFocusNode?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (mounted && _isFocused != _focusNode.hasFocus) {
      setState(() => _isFocused = _focusNode.hasFocus);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final customColors = theme.extension<AppCustomThemeColors>();
    final style = AppStyleThemeData.of(context);
    final inputColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.input);
    final effectiveFontSize = widget.fontSize ?? style.inputSizeFactor.fontSize;
    final textColor = inputColors.text;
    final hintColor = inputColors.subText;
    final accentColor = inputColors.auxiliary;
    final selectionBg = customColors != null
        ? customColors.selectedItemBackground.withValues(alpha: 0.45)
        : theme.colorScheme.primary.withValues(alpha: 0.28);

    return MouseRegion(
      cursor: SystemMouseCursors.text,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _focusNode.requestFocus(),
        child: AppLabeledFieldFrame(
          labelText: widget.labelText,
          isFocused: _isFocused,
          isHovered: _isHovered,
          contentPadding: EdgeInsets.only(left: style.inputSizeFactor.horizontalPadding * 0.8, right: 4),
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: widget.controller,
            builder: (context, value, _) {
              final hasText = value.text.isNotEmpty;
              return Row(
                children: [
                  Icon(Icons.search, size: (effectiveFontSize + 4.0).clamp(14.0, 20.0), color: hintColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        if (!hasText)
                          IgnorePointer(
                            child: Text(
                              widget.hintText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: effectiveFontSize, color: hintColor),
                            ),
                          ),
                        EditableText(
                          controller: widget.controller,
                          focusNode: _focusNode,
                          style: TextStyle(fontSize: effectiveFontSize, color: textColor),
                          cursorColor: accentColor,
                          backgroundCursorColor: hintColor,
                          selectionColor: selectionBg,
                          maxLines: 1,
                          onChanged: widget.onChanged,
                        ),
                      ],
                    ),
                  ),
                  if (hasText)
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: Tooltip(
                        message: 'Clear search',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: widget.onClear,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            child: Icon(Icons.clear, size: 16, color: hintColor),
                          ),
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 24),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
