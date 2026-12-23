import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/app_color_theme.dart';
import '../models/app_settings.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';
import 'app_scrollbar.dart';
import 'app_search_field.dart';
import 'styled_surface.dart';

/// Immutable option entry rendered inside an [AppDropdown] menu.
class AppDropdownOption<T> {
  final T value;
  final String label;
  final String? trailingText;
  final Key? itemKey;

  const AppDropdownOption({
    required this.value,
    required this.label,
    this.trailingText,
    this.itemKey,
  });
}

/// Unified desktop dropdown control used across toolbars and settings.
///
/// Renders either a crisp bordered trigger or a floating-label [InputDecorator] trigger (when
/// [labelText] is provided) and opens an anchored overlay popup with compact rows, an optional
/// non-scrolling pinned header, keyboard navigation, and FlatBag's [AppScrollbar] whenever the
/// item list exceeds [maxMenuHeight].
class AppDropdown<T> extends StatefulWidget {
  static const Key popupSurfaceKey = Key('app_dropdown_popup_surface');

  final T value;
  final List<AppDropdownOption<T>> items;
  final ValueChanged<T> onChanged;
  final bool enabled;
  final String? labelText;
  final String? tooltip;
  final Widget? leading;
  final bool isExpanded;
  final double? width;
  final double? minTriggerWidth;
  final double triggerHeight;
  final double? menuWidth;
  final double? minMenuWidth;
  final double maxMenuHeight;
  final double itemHeight;
  final double fontSize;
  final double borderRadius;
  final Color? triggerBackgroundColor;
  final Color? triggerBorderColor;
  final bool alignMenuRight;
  final WidgetBuilder? pinnedHeaderBuilder;
  final double pinnedHeaderHeight;

  const AppDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.enabled = true,
    this.labelText,
    this.tooltip,
    this.leading,
    this.isExpanded = false,
    this.width,
    this.minTriggerWidth,
    this.triggerHeight = 30.0,
    this.menuWidth,
    this.minMenuWidth,
    this.maxMenuHeight = 320.0,
    this.itemHeight = 32.0,
    this.fontSize = 13.0,
    this.borderRadius = 4.0,
    this.triggerBackgroundColor,
    this.triggerBorderColor,
    this.alignMenuRight = false,
    this.pinnedHeaderBuilder,
    this.pinnedHeaderHeight = 37.0,
  });

  @override
  State<AppDropdown<T>> createState() => _AppDropdownState<T>();
}

class _AppDropdownState<T> extends State<AppDropdown<T>> {
  final GlobalKey _triggerKey = GlobalKey();
  OverlayEntry? _overlayEntry;
  bool _isHovered = false;
  bool _isOpen = false;

  @override
  void didUpdateWidget(covariant AppDropdown<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) {
      _isHovered = false;
      if (_overlayEntry != null) {
        _closeMenu(notifyState: false);
      }
      return;
    }
    if (_overlayEntry != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _overlayEntry != null) {
          _overlayEntry!.markNeedsBuild();
        }
      });
    }
  }

  @override
  void deactivate() {
    _closeMenu(notifyState: false);
    super.deactivate();
  }

  @override
  void dispose() {
    _closeMenu(notifyState: false);
    super.dispose();
  }

  String _selectedLabel() {
    for (final option in widget.items) {
      if (option.value == widget.value) {
        return option.label;
      }
    }
    return widget.items.isNotEmpty ? widget.items.first.label : '';
  }

  double _effectiveItemHeight(BuildContext context) {
    final scaledFontSize = MediaQuery.textScalerOf(context).scale(widget.fontSize);
    return math.max(widget.itemHeight, (scaledFontSize * 1.65 + 10.0).ceilToDouble());
  }

  double _effectiveTriggerHeight(BuildContext context) {
    final scaledFontSize = MediaQuery.textScalerOf(context).scale(widget.fontSize);
    return math.max(widget.triggerHeight, (scaledFontSize * 1.5 + 10.0).ceilToDouble());
  }

  void _toggleMenu() {
    if (!widget.enabled) return;
    if (_isOpen) {
      _closeMenu();
    } else {
      _openMenu();
    }
  }

  /// Opens the anchored dropdown menu in the root overlay, clamping within viewport bounds.
  /// Flow:
  /// 1. Resolve trigger and overlay geometry.
  /// 2. Compute menu width, vertical direction (above or below trigger), and effective max height.
  /// 3. Insert the [_AppDropdownOverlay] entry and update open state.
  void _openMenu() {
    if (!widget.enabled || _isOpen || widget.items.isEmpty) return;

    final triggerContext = _triggerKey.currentContext;
    if (triggerContext == null) return;
    final triggerBox = triggerContext.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(context, rootOverlay: true);
    final overlayBox = overlay.context.findRenderObject() as RenderBox?;
    if (triggerBox == null || overlayBox == null) return;

    final triggerOffset = triggerBox.localToGlobal(Offset.zero, ancestor: overlayBox);
    final triggerSize = triggerBox.size;
    final overlaySize = overlayBox.size;

    const double viewportMargin = 8.0;
    const double verticalGap = 2.0;

    final double resolvedItemHeight = _effectiveItemHeight(context);
    final double headerAllowance = widget.pinnedHeaderBuilder != null ? widget.pinnedHeaderHeight : 0.0;
    final double naturalContentHeight = headerAllowance + widget.items.length * resolvedItemHeight + 2.0;

    final double spaceBelow = math.max(
      0.0,
      overlaySize.height - (triggerOffset.dy + triggerSize.height + verticalGap) - viewportMargin,
    );
    final double spaceAbove = math.max(0.0, triggerOffset.dy - verticalGap - viewportMargin);

    final bool openAbove = spaceBelow < math.min(naturalContentHeight, widget.maxMenuHeight) && spaceAbove > spaceBelow;
    final double availableVertical = openAbove ? spaceAbove : spaceBelow;
    final double effectiveMaxMenuHeight = math.max(
      headerAllowance + resolvedItemHeight + 2.0,
      math.min(widget.maxMenuHeight, availableVertical),
    );
    final double actualMenuHeight = math.min(naturalContentHeight, effectiveMaxMenuHeight);
    final bool willNeedScroll = (widget.items.length * resolvedItemHeight) > (effectiveMaxMenuHeight - headerAllowance - 2.0) + 0.5;

    final double measuredMenuWidth = widget.menuWidth ??
        _measureIntrinsicMenuWidth(
          context,
          includeScrollbar: willNeedScroll,
        );
    final double desiredWidth = widget.menuWidth ??
        math.max(
          math.max(triggerSize.width, widget.minMenuWidth ?? 0.0),
          measuredMenuWidth,
        );
    final double resolvedMenuWidth = math.min(
      overlaySize.width - viewportMargin * 2,
      desiredWidth,
    );

    final double desiredLeft = widget.alignMenuRight
        ? triggerOffset.dx + triggerSize.width - resolvedMenuWidth
        : triggerOffset.dx;
    final double clampedLeft = desiredLeft.clamp(
      viewportMargin,
      math.max(viewportMargin, overlaySize.width - resolvedMenuWidth - viewportMargin),
    );

    final double top = openAbove
        ? math.max(viewportMargin, triggerOffset.dy - verticalGap - actualMenuHeight)
        : triggerOffset.dy + triggerSize.height + verticalGap;

    _overlayEntry = OverlayEntry(
      builder: (overlayContext) {
        return _AppDropdownOverlay<T>(
          left: clampedLeft,
          top: top,
          menuWidth: resolvedMenuWidth,
          maxMenuHeight: effectiveMaxMenuHeight,
          itemHeight: resolvedItemHeight,
          fontSize: widget.fontSize,
          value: widget.value,
          items: widget.items,
          pinnedHeaderBuilder: widget.pinnedHeaderBuilder,
          pinnedHeaderHeight: widget.pinnedHeaderHeight,
          onSelect: (selected) {
            _closeMenu();
            if (selected != widget.value) {
              widget.onChanged(selected);
            }
          },
          onDismiss: _closeMenu,
        );
      },
    );

    overlay.insert(_overlayEntry!);
    setState(() => _isOpen = true);
  }

  /// Measures the intrinsic width required to display the widest option label and optional
  /// `trailingText` without truncation, accounting for row chrome and an active scrollbar.
  double _measureIntrinsicMenuWidth(BuildContext context, {required bool includeScrollbar}) {
    final textScaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final scrollbarAllowance = includeScrollbar ? AppTheme.scrollbarConfig.value.width + 2.0 : 0.0;
    // Horizontal padding (20) + selection indicator + gap (18) + border/safety margin (8).
    const double rowChrome = 46.0;
    double maxRowWidth = 0.0;

    for (final option in widget.items) {
      final labelPainter = TextPainter(
        text: TextSpan(
          text: option.label,
          style: TextStyle(fontSize: widget.fontSize, fontWeight: FontWeight.w600),
        ),
        maxLines: 1,
        textDirection: direction,
        textScaler: textScaler,
      )..layout();

      double trailingWidth = 0.0;
      if (option.trailingText != null && option.trailingText!.isNotEmpty) {
        final trailingPainter = TextPainter(
          text: TextSpan(
            text: option.trailingText,
            style: TextStyle(fontSize: (widget.fontSize - 1.5).clamp(9.0, 20.0)),
          ),
          maxLines: 1,
          textDirection: direction,
          textScaler: textScaler,
        )..layout();
        trailingWidth = trailingPainter.width + 10.0;
      }

      final rowWidth = rowChrome + labelPainter.width + trailingWidth + scrollbarAllowance;
      if (rowWidth > maxRowWidth) {
        maxRowWidth = rowWidth;
      }
    }

    return maxRowWidth;
  }

  void _closeMenu({bool notifyState = true}) {
    final entry = _overlayEntry;
    if (entry == null) return;
    _overlayEntry = null;
    if (entry.mounted) {
      entry.remove();
    }
    if (notifyState && mounted && _isOpen) {
      setState(() => _isOpen = false);
    } else {
      _isOpen = false;
    }
  }

  Widget _buildTriggerRow(ThemeData theme, {required bool expandRow, required double iconSize}) {
    final customColors = theme.extension<AppCustomThemeColors>();
    final fgColor = widget.enabled
        ? (customColors?.primaryText ?? theme.colorScheme.onSurface)
        : (customColors?.disabledText.withValues(alpha: 0.65) ?? theme.colorScheme.onSurface.withValues(alpha: 0.38));
    final labelWidget = Text(
      _selectedLabel(),
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
      style: TextStyle(fontSize: widget.fontSize, color: fgColor),
    );

    return Row(
      mainAxisSize: expandRow ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (widget.leading != null) ...[
          widget.leading!,
          const SizedBox(width: 5),
        ],
        if (expandRow) Expanded(child: labelWidget) else Flexible(child: labelWidget),
        const SizedBox(width: 2),
        Icon(
          _isOpen ? Icons.arrow_drop_up : Icons.arrow_drop_down,
          size: iconSize,
          color: fgColor,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = AppStyleThemeData.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bool expandRow = widget.isExpanded || widget.width != null;

    final Widget triggerSurface;
    if (widget.labelText != null) {
      // Share AppLabeledFieldFrame with AppSearchField so toolbar controls match height to the pixel.
      final decorated = AppLabeledFieldFrame(
        labelText: widget.labelText!,
        isFocused: widget.enabled && _isOpen,
        isHovered: widget.enabled && _isHovered,
        enabled: widget.enabled,
        fillColor: widget.triggerBackgroundColor,
        borderRadius: widget.borderRadius,
        contentPadding: const EdgeInsets.only(left: 10, right: 6),
        child: _buildTriggerRow(theme, expandRow: expandRow, iconSize: 19),
      );

      triggerSurface = (widget.width != null || widget.minTriggerWidth != null)
          ? ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: widget.width ?? widget.minTriggerWidth ?? 0.0,
                maxWidth: widget.width ?? double.infinity,
              ),
              child: decorated,
            )
          : decorated;
    } else {
      final customColors = theme.extension<AppCustomThemeColors>();
      final defaultBorder = widget.triggerBorderColor ??
          (customColors?.outlineColor ?? theme.colorScheme.outline.withValues(alpha: isDark ? 0.72 : 0.85));
      final borderColor = !widget.enabled
          ? (customColors != null
              ? customColors.outlineColor.withValues(alpha: 0.4)
              : theme.colorScheme.outline.withValues(alpha: isDark ? 0.30 : 0.35))
          : (_isOpen ? (customColors?.accentColor ?? theme.colorScheme.primary) : defaultBorder);

      final Color bgColor;
      if (customColors != null) {
        bgColor = !widget.enabled
            ? customColors.fieldBackground.withValues(alpha: 0.5)
            : _isOpen
            ? customColors.selectedItemBackground
            : _isHovered
            ? customColors.buttonHover
            : (widget.triggerBackgroundColor ?? customColors.fieldBackground);
      } else {
        bgColor = !widget.enabled
            ? theme.colorScheme.onSurface.withValues(alpha: isDark ? 0.04 : 0.03)
            : _isOpen
            ? theme.colorScheme.primaryContainer.withValues(alpha: isDark ? 0.25 : 0.35)
            : _isHovered
            ? theme.colorScheme.onSurface.withValues(alpha: isDark ? 0.07 : 0.04)
            : (widget.triggerBackgroundColor ?? Colors.transparent);
      }

      if (style.isDefault) {
        triggerSurface = Container(
          width: widget.width,
          height: _effectiveTriggerHeight(context),
          constraints: widget.minTriggerWidth != null ? BoxConstraints(minWidth: widget.minTriggerWidth!) : null,
          padding: const EdgeInsets.only(left: 8, right: 4),
          decoration: BoxDecoration(
            color: bgColor,
            border: Border.all(color: borderColor, width: 1.0),
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
          child: _buildTriggerRow(theme, expandRow: expandRow, iconSize: 18),
        );
      } else {
        final inputSpec = style.resolveRegion(ThemeRegionId.input);
        final inputColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.input);
        final resolvedBg = bgColor == Colors.transparent ? theme.cardColor : bgColor;
        final effectiveColors = _isOpen
            ? inputColors.copyWith(
                surface1: resolvedBg,
                borderTop: borderColor,
                borderRight: borderColor,
                borderBottom: borderColor,
                borderLeft: borderColor,
              )
            : inputColors.copyWith(surface1: resolvedBg);
        triggerSurface = StyledSurface(
          width: widget.width,
          height: _effectiveTriggerHeight(context),
          constraints: widget.minTriggerWidth != null ? BoxConstraints(minWidth: widget.minTriggerWidth!) : null,
          padding: const EdgeInsets.only(left: 10, right: 6),
          regionStyle: inputSpec,
          regionColors: effectiveColors,
          color: resolvedBg,
          radius: inputSpec.border.cornerRadius,
          allowPill: true,
          showShadow: false,
          showGloss: false,
          alignment: Alignment.centerLeft,
          child: _buildTriggerRow(theme, expandRow: expandRow, iconSize: 18),
        );
      }
    }

    final trigger = MouseRegion(
      cursor: widget.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: widget.enabled ? (_) => setState(() => _isHovered = true) : null,
      onExit: widget.enabled ? (_) => setState(() => _isHovered = false) : null,
      child: GestureDetector(
        key: _triggerKey,
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? _toggleMenu : null,
        child: triggerSurface,
      ),
    );

    if (widget.tooltip == null || widget.tooltip!.isEmpty) {
      return trigger;
    }
    return Tooltip(message: widget.tooltip!, child: trigger);
  }
}

class _AppDropdownOverlay<T> extends StatefulWidget {
  final double left;
  final double top;
  final double menuWidth;
  final double maxMenuHeight;
  final double itemHeight;
  final double fontSize;
  final T value;
  final List<AppDropdownOption<T>> items;
  final WidgetBuilder? pinnedHeaderBuilder;
  final double pinnedHeaderHeight;
  final ValueChanged<T> onSelect;
  final VoidCallback onDismiss;

  const _AppDropdownOverlay({
    required this.left,
    required this.top,
    required this.menuWidth,
    required this.maxMenuHeight,
    required this.itemHeight,
    required this.fontSize,
    required this.value,
    required this.items,
    required this.pinnedHeaderBuilder,
    required this.pinnedHeaderHeight,
    required this.onSelect,
    required this.onDismiss,
  });

  @override
  State<_AppDropdownOverlay<T>> createState() => _AppDropdownOverlayState<T>();
}

class _AppDropdownOverlayState<T> extends State<_AppDropdownOverlay<T>> {
  late final ScrollController _scrollController;
  final FocusNode _focusNode = FocusNode(debugLabel: 'AppDropdownPopup');
  int _highlightedIndex = -1;

  double get _headerAllowance => widget.pinnedHeaderBuilder != null ? widget.pinnedHeaderHeight : 0.0;
  double get _contentHeight => widget.items.length * widget.itemHeight;
  // Reserve 2px for the 1px top and bottom borders of the popup frame.
  double get _maxListHeight => math.max(widget.itemHeight, widget.maxMenuHeight - _headerAllowance - 2.0);
  bool get _needsScroll => _contentHeight > _maxListHeight + 0.5;

  @override
  void initState() {
    super.initState();
    _highlightedIndex = widget.items.indexWhere((option) => option.value == widget.value);
    double initialOffset = 0.0;
    if (_needsScroll && _highlightedIndex >= 0) {
      final maxExtent = math.max(0.0, _contentHeight - _maxListHeight);
      final centered = (_highlightedIndex * widget.itemHeight) - (_maxListHeight - widget.itemHeight) / 2;
      initialOffset = centered.clamp(0.0, maxExtent);
    }
    _scrollController = ScrollController(initialScrollOffset: initialOffset);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _AppDropdownOverlay<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_highlightedIndex >= widget.items.length) {
      _highlightedIndex = widget.items.indexWhere((option) => option.value == widget.value);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _moveHighlight(int delta) {
    if (widget.items.isEmpty) return;
    final next = _highlightedIndex < 0
        ? (delta > 0 ? 0 : widget.items.length - 1)
        : (_highlightedIndex + delta).clamp(0, widget.items.length - 1);
    if (next == _highlightedIndex) return;
    setState(() => _highlightedIndex = next);
    _scrollIndexIntoView(next);
  }

  void _scrollIndexIntoView(int index) {
    if (!_needsScroll || !_scrollController.hasClients) return;
    final itemTop = index * widget.itemHeight;
    final itemBottom = itemTop + widget.itemHeight;
    final viewportTop = _scrollController.offset;
    final viewportBottom = viewportTop + _maxListHeight;
    if (itemTop < viewportTop) {
      _scrollController.jumpTo(itemTop);
    } else if (itemBottom > viewportBottom) {
      _scrollController.jumpTo(itemBottom - _maxListHeight);
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      widget.onDismiss();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      _moveHighlight(1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      _moveHighlight(-1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      if (_highlightedIndex >= 0 && _highlightedIndex < widget.items.length) {
        widget.onSelect(widget.items[_highlightedIndex].value);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = AppStyleThemeData.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = theme.colorScheme.outline.withValues(alpha: isDark ? 0.65 : 0.78);
    final basePopupBg = isDark ? theme.colorScheme.surfaceContainerHigh : theme.colorScheme.surface;
    final popupBg = style.isDefault ? basePopupBg : basePopupBg.withValues(alpha: style.surfaceOpacity);
    final popupRadius = style.isDefault ? 6.0 : style.resolveCornerRadius(style.fieldCornerRadius);
    final popupBorderWidth = style.isDefault ? 1.0 : style.borderThickness;
    final listHeight = math.min(_contentHeight, _maxListHeight);

    final listView = ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.zero,
      itemExtent: widget.itemHeight,
      itemCount: widget.items.length,
      itemBuilder: (context, index) {
        final option = widget.items[index];
        final isSelected = option.value == widget.value;
        final isHighlighted = index == _highlightedIndex;
        return _AppDropdownRow<T>(
          key: option.itemKey,
          option: option,
          height: widget.itemHeight,
          fontSize: widget.fontSize,
          isSelected: isSelected,
          isHighlighted: isHighlighted,
          onHoverChanged: (hovered) {
            if (hovered && _highlightedIndex != index) {
              setState(() => _highlightedIndex = index);
            }
          },
          onTap: () => widget.onSelect(option.value),
        );
      },
    );

    final Widget listSection = SizedBox(
      height: listHeight,
      child: _needsScroll
          ? AppScrollbar(
              controller: _scrollController,
              child: listView,
            )
          : ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
              child: listView,
            ),
    );

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onDismiss,
            onSecondaryTap: widget.onDismiss,
          ),
        ),
        Positioned(
          left: widget.left,
          top: widget.top,
          width: widget.menuWidth,
          child: Focus(
            focusNode: _focusNode,
            onKeyEvent: _handleKeyEvent,
            child: Material(
              key: AppDropdown.popupSurfaceKey,
              elevation: style.isDefault ? 8 : (style.shadowAmount <= 0.01 ? 0 : (2 + style.shadowAmount * 10)),
              color: popupBg,
              shadowColor: Colors.black.withValues(alpha: isDark ? 0.55 : 0.25),
              shape: style.isDefault
                  ? RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                      side: BorderSide(color: borderColor, width: 1.0),
                    )
                  : style.buildShapeBorder(
                      radius: popupRadius,
                      side: popupBorderWidth <= 0.01 ? BorderSide.none : BorderSide(color: borderColor, width: popupBorderWidth),
                    ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.pinnedHeaderBuilder != null) ...[
                    SizedBox(
                      height: widget.pinnedHeaderHeight - 1.0,
                      child: widget.pinnedHeaderBuilder!(context),
                    ),
                    Divider(height: 1.0, thickness: 1.0, color: theme.dividerColor),
                  ],
                  listSection,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AppDropdownRow<T> extends StatelessWidget {
  final AppDropdownOption<T> option;
  final double height;
  final double fontSize;
  final bool isSelected;
  final bool isHighlighted;
  final ValueChanged<bool> onHoverChanged;
  final VoidCallback onTap;

  const _AppDropdownRow({
    super.key,
    required this.option,
    required this.height,
    required this.fontSize,
    required this.isSelected,
    required this.isHighlighted,
    required this.onHoverChanged,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final customColors = theme.extension<AppCustomThemeColors>();
    final isDark = theme.brightness == Brightness.dark;
    final mutedColor = customColors?.secondaryText ?? theme.colorScheme.onSurfaceVariant;

    Color rowBg = Colors.transparent;
    if (customColors != null) {
      if (isSelected) {
        rowBg = customColors.selectedItemBackground;
      } else if (isHighlighted) {
        rowBg = customColors.buttonHover;
      }
    } else if (isSelected) {
      rowBg = theme.colorScheme.primaryContainer.withValues(alpha: isDark ? 0.55 : 0.65);
    } else if (isHighlighted) {
      rowBg = theme.colorScheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.06);
    }

    final textColor = customColors != null
        ? (isSelected ? customColors.selectedItemText : customColors.primaryText)
        : (isSelected ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurface);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          color: rowBg,
          child: Row(
            children: [
              SizedBox(
                width: 14,
                child: isSelected
                    ? Center(
                        child: Icon(
                          Icons.circle,
                          size: 6,
                          color: textColor,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  option.label,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    color: textColor,
                  ),
                ),
              ),
              if (option.trailingText != null) ...[
                const SizedBox(width: 8),
                Text(
                  option.trailingText!,
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: fontSize - 1.5,
                    color: isSelected
                        ? (customColors?.selectedItemSecondaryText ?? textColor.withValues(alpha: 0.85))
                        : mutedColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
