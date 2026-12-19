import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/app_settings.dart';
import 'app_scrollbar.dart';

/// Describes the location of the selected item inside a flat or category-grouped grid.
class GridSelectedTarget {
  /// Zero-based item index within its grid (or within its category group).
  final int itemIndex;

  /// Item counts of each category group rendered before the selected item's group.
  final List<int> precedingGroupItemCounts;

  /// Whether a [CategorySectionHeader] precedes each group.
  final bool hasCategoryHeaders;

  /// Top padding of the grid (non-zero for flat GridView, zero for SliverGrid groups).
  final double topPadding;

  const GridSelectedTarget({
    required this.itemIndex,
    this.precedingGroupItemCounts = const [],
    this.hasCategoryHeaders = false,
    this.topPadding = 0.0,
  });
}

/// Wraps a vertically scrollable grid or category-grouped [CustomScrollView] in an [AppDualScrollbar]
/// with responsive minimum-items-per-row layout and optional scroll-to-selected support.
///
/// When [minColumnsEnabled] is enabled:
/// - If the viewport is wide enough to fit more than [minColumns] items at natural size
///   ([maxCrossAxisExtent]), additional columns are added automatically with no horizontal scrollbar.
/// - If the viewport is narrower than the required width for `min(minColumns, maxRowItemCount)` items
///   at [minItemWidth], the grid locks to that column count and reveals the horizontal [AppScrollbar].
class DualScrollGridViewport extends StatefulWidget {
  final ScrollController verticalController;
  final bool minColumnsEnabled;
  final int minColumns;
  final int maxRowItemCount;
  final double minItemWidth;
  final double maxCrossAxisExtent;
  final double childAspectRatio;
  final double crossAxisSpacing;
  final double mainAxisSpacing;
  final double horizontalPadding;
  final ValueListenable<int>? scrollToSelectedListenable;
  final bool animateScrollToSelected;
  final GridSelectedTarget? selectedTarget;
  final Widget Function(BuildContext context, SliverGridDelegate gridDelegate, GlobalKey selectedItemKey) builder;

  const DualScrollGridViewport({
    super.key,
    required this.verticalController,
    required this.minColumnsEnabled,
    required this.minColumns,
    required this.maxRowItemCount,
    required this.minItemWidth,
    required this.maxCrossAxisExtent,
    required this.childAspectRatio,
    required this.crossAxisSpacing,
    required this.mainAxisSpacing,
    required this.horizontalPadding,
    this.scrollToSelectedListenable,
    this.animateScrollToSelected = false,
    this.selectedTarget,
    required this.builder,
  });

  @override
  State<DualScrollGridViewport> createState() => _DualScrollGridViewportState();
}

class _DualScrollGridViewportState extends State<DualScrollGridViewport> {
  static const Duration _scrollAnimationDuration = Duration(milliseconds: 250);
  static const Duration _refineAnimationDuration = Duration(milliseconds: 120);

  final ScrollController _horizontalController = ScrollController();
  final GlobalKey _selectedItemKey = GlobalKey();
  int _scrollGeneration = 0;

  // Latest layout metrics captured during build for deterministic scroll-to-selected math.
  int _lastCrossAxisCount = 1;
  double _lastTileWidth = 0.0;
  double _lastTileHeight = 0.0;
  double _lastViewportWidth = 0.0;
  bool _lastNeedsHorizontalScroll = false;

  @override
  void initState() {
    super.initState();
    widget.scrollToSelectedListenable?.addListener(_handleScrollToSelected);
  }

  @override
  void didUpdateWidget(covariant DualScrollGridViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollToSelectedListenable != widget.scrollToSelectedListenable) {
      oldWidget.scrollToSelectedListenable?.removeListener(_handleScrollToSelected);
      widget.scrollToSelectedListenable?.addListener(_handleScrollToSelected);
    }
  }

  @override
  void dispose() {
    widget.scrollToSelectedListenable?.removeListener(_handleScrollToSelected);
    _horizontalController.dispose();
    super.dispose();
  }

  Future<void> _waitForNextFrame() {
    final completer = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!completer.isCompleted) completer.complete();
    });
    WidgetsBinding.instance.scheduleFrame();
    return completer.future;
  }

  /// Scrolls vertically (and horizontally when needed) to bring [widget.selectedTarget] to the center.
  /// Flow:
  /// 1. Compute exact column/row offsets from the current grid layout metrics.
  /// 2. Jump immediately (default) or animate smoothly to bring the offscreen item into the viewport.
  /// 3. Once mounted, refine alignment with [Scrollable.ensureVisible] to account for header heights.
  Future<void> _handleScrollToSelected() async {
    final target = widget.selectedTarget;
    if (!mounted || target == null || _lastCrossAxisCount <= 0 || _lastTileHeight <= 0.0) return;

    final int generation = ++_scrollGeneration;
    final bool animate = widget.animateScrollToSelected;
    final double textScale = MediaQuery.textScalerOf(context).scale(1);
    final double estimatedHeaderHeight = 24.0 + 22.0 * textScale + 7.0;

    final int col = target.itemIndex % _lastCrossAxisCount;
    final int row = target.itemIndex ~/ _lastCrossAxisCount;

    double itemTop = target.topPadding;
    if (target.hasCategoryHeaders) {
      for (final groupCount in target.precedingGroupItemCounts) {
        final int groupRows = (groupCount / _lastCrossAxisCount).ceil();
        final double groupGridHeight = groupRows > 0
            ? groupRows * _lastTileHeight + (groupRows - 1) * widget.mainAxisSpacing
            : 0.0;
        itemTop += estimatedHeaderHeight + groupGridHeight;
      }
      itemTop += estimatedHeaderHeight;
    }
    itemTop += row * (_lastTileHeight + widget.mainAxisSpacing);

    final futures = <Future<void>>[];

    if (widget.verticalController.hasClients) {
      final vPos = widget.verticalController.position;
      final double targetY = (itemTop - (vPos.viewportDimension - _lastTileHeight) / 2).clamp(
        vPos.minScrollExtent,
        vPos.maxScrollExtent,
      );
      if (animate) {
        futures.add(
          widget.verticalController.animateTo(
            targetY,
            duration: _scrollAnimationDuration,
            curve: Curves.easeOut,
          ),
        );
      } else {
        widget.verticalController.jumpTo(targetY);
      }
    }

    if (_lastNeedsHorizontalScroll && _horizontalController.hasClients) {
      final hPos = _horizontalController.position;
      final double itemLeft = widget.horizontalPadding + col * (_lastTileWidth + widget.crossAxisSpacing);
      final double targetX = (itemLeft - (_lastViewportWidth - _lastTileWidth) / 2).clamp(
        hPos.minScrollExtent,
        hPos.maxScrollExtent,
      );
      if (animate) {
        futures.add(
          _horizontalController.animateTo(
            targetX,
            duration: _scrollAnimationDuration,
            curve: Curves.easeOut,
          ),
        );
      } else {
        _horizontalController.jumpTo(targetX);
      }
    }

    if (futures.isNotEmpty) {
      await Future.wait(futures);
    }
    await _waitForNextFrame();

    if (!mounted || generation != _scrollGeneration) return;
    final selectedContext = _selectedItemKey.currentContext;
    if (selectedContext != null && selectedContext.mounted) {
      await Scrollable.ensureVisible(
        selectedContext,
        alignment: 0.5,
        duration: animate ? _refineAnimationDuration : Duration.zero,
        curve: Curves.easeOut,
      );
    }
  }

  /// Resolves the grid delegate, column count, tile size, and horizontal scroll width for [viewportWidth].
  ({
    bool needsHorizontalScroll,
    double contentWidth,
    int crossAxisCount,
    double tileWidth,
    double tileHeight,
    SliverGridDelegate gridDelegate,
  })
  _resolveLayout(double viewportWidth) {
    final int effectiveMinColumns = widget.minColumnsEnabled
        ? math.min(math.max(1, widget.minColumns), math.max(0, widget.maxRowItemCount))
        : 0;

    final double requiredUsableWidth = effectiveMinColumns > 0
        ? effectiveMinColumns * widget.minItemWidth + (effectiveMinColumns - 1) * widget.crossAxisSpacing
        : 0.0;
    final double requiredTotalWidth = effectiveMinColumns > 0 ? requiredUsableWidth + widget.horizontalPadding * 2 : 0.0;

    final bool needsHorizontalScroll = effectiveMinColumns > 0 && requiredTotalWidth > viewportWidth + 0.5;
    final double contentWidth = needsHorizontalScroll ? requiredTotalWidth : viewportWidth;
    final double contentUsableWidth = math.max(0.0, contentWidth - widget.horizontalPadding * 2);

    // Match Flutter's SliverGridDelegateWithMaxCrossAxisExtent column calculation to transition smoothly.
    final int naturalColumns = math.max(
      1,
      ((contentUsableWidth + widget.crossAxisSpacing) / (widget.maxCrossAxisExtent + widget.crossAxisSpacing)).ceil(),
    );

    final bool useFixedCount = effectiveMinColumns > 0 && naturalColumns <= effectiveMinColumns;
    final int crossAxisCount = useFixedCount ? effectiveMinColumns : naturalColumns;
    final double tileWidth = math.max(
      0.0,
      (contentUsableWidth - (crossAxisCount - 1) * widget.crossAxisSpacing) / crossAxisCount,
    );
    final double tileHeight = widget.childAspectRatio > 0 ? tileWidth / widget.childAspectRatio : 0.0;

    final SliverGridDelegate gridDelegate = useFixedCount
        ? SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: effectiveMinColumns,
            childAspectRatio: widget.childAspectRatio,
            crossAxisSpacing: widget.crossAxisSpacing,
            mainAxisSpacing: widget.mainAxisSpacing,
          )
        : SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: widget.maxCrossAxisExtent,
            childAspectRatio: widget.childAspectRatio,
            crossAxisSpacing: widget.crossAxisSpacing,
            mainAxisSpacing: widget.mainAxisSpacing,
          );

    return (
      needsHorizontalScroll: needsHorizontalScroll,
      contentWidth: contentWidth,
      crossAxisCount: crossAxisCount,
      tileWidth: tileWidth,
      tileHeight: tileHeight,
      gridDelegate: gridDelegate,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppScrollbarConfig>(
      valueListenable: AppTheme.scrollbarConfig,
      builder: (context, scrollbarConfig, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final double totalWidth = constraints.hasBoundedWidth ? constraints.maxWidth : 0.0;
            final double viewportWidth = math.max(0.0, totalWidth - scrollbarConfig.width);
            final layout = _resolveLayout(viewportWidth);

            _lastCrossAxisCount = layout.crossAxisCount;
            _lastTileWidth = layout.tileWidth;
            _lastTileHeight = layout.tileHeight;
            _lastViewportWidth = viewportWidth;
            _lastNeedsHorizontalScroll = layout.needsHorizontalScroll;

            return AppDualScrollbar(
              verticalController: widget.verticalController,
              horizontalController: _horizontalController,
              showHorizontal: layout.needsHorizontalScroll,
              config: scrollbarConfig,
              child: SingleChildScrollView(
                controller: _horizontalController,
                scrollDirection: Axis.horizontal,
                // Keep the horizontal ScrollView mounted so resizing across the threshold preserves vertical scroll offset.
                physics: layout.needsHorizontalScroll ? null : const NeverScrollableScrollPhysics(),
                child: SizedBox(
                  width: layout.contentWidth,
                  child: widget.builder(context, layout.gridDelegate, _selectedItemKey),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
