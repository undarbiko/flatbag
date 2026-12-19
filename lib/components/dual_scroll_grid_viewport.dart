import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/app_settings.dart';
import 'app_scrollbar.dart';

/// Wraps a vertically scrollable grid or category-grouped [CustomScrollView] in an [AppDualScrollbar]
/// with responsive minimum-items-per-row layout.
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
  final Widget Function(BuildContext context, SliverGridDelegate gridDelegate) builder;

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
    required this.builder,
  });

  @override
  State<DualScrollGridViewport> createState() => _DualScrollGridViewportState();
}

class _DualScrollGridViewportState extends State<DualScrollGridViewport> {
  final ScrollController _horizontalController = ScrollController();

  @override
  void dispose() {
    _horizontalController.dispose();
    super.dispose();
  }

  /// Resolves the grid delegate and horizontal scroll width for the available [viewportWidth].
  ({bool needsHorizontalScroll, double contentWidth, SliverGridDelegate gridDelegate}) _resolveLayout(
    double viewportWidth,
  ) {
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

    final SliverGridDelegate gridDelegate = (effectiveMinColumns > 0 && naturalColumns <= effectiveMinColumns)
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
                  child: widget.builder(context, layout.gridDelegate),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
