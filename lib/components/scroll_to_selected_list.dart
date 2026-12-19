import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Wraps a virtualized vertical list (flat `ListView.builder` or category-grouped `CustomScrollView`)
/// to scroll reliably to a selected item even when it is far offscreen and unmounted.
class ScrollToSelectedList extends StatefulWidget {
  final ScrollController controller;
  final ValueListenable<int> scrollToSelectedListenable;
  final bool animate;
  final int? selectedFlatIndex;
  final int totalItemCount;
  final Widget Function(
    BuildContext context,
    GlobalKey selectedItemKey,
    void Function(int flatIndex) onItemBuilt,
  )
  builder;

  const ScrollToSelectedList({
    super.key,
    required this.controller,
    required this.scrollToSelectedListenable,
    required this.animate,
    required this.selectedFlatIndex,
    required this.totalItemCount,
    required this.builder,
  });

  @override
  State<ScrollToSelectedList> createState() => _ScrollToSelectedListState();
}

class _ScrollToSelectedListState extends State<ScrollToSelectedList> {
  static const Duration _scrollAnimationDuration = Duration(milliseconds: 250);
  static const Duration _refineAnimationDuration = Duration(milliseconds: 120);
  static const int _maxRefinementSteps = 12;

  final GlobalKey _selectedItemKey = GlobalKey();
  int _scrollGeneration = 0;
  int? _minBuiltIndex;
  int? _maxBuiltIndex;

  @override
  void initState() {
    super.initState();
    widget.scrollToSelectedListenable.addListener(_handleScrollToSelected);
  }

  @override
  void didUpdateWidget(covariant ScrollToSelectedList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollToSelectedListenable != widget.scrollToSelectedListenable) {
      oldWidget.scrollToSelectedListenable.removeListener(_handleScrollToSelected);
      widget.scrollToSelectedListenable.addListener(_handleScrollToSelected);
    }
  }

  @override
  void dispose() {
    widget.scrollToSelectedListenable.removeListener(_handleScrollToSelected);
    super.dispose();
  }

  void _recordBuiltIndex(int flatIndex) {
    if (_minBuiltIndex == null || flatIndex < _minBuiltIndex!) {
      _minBuiltIndex = flatIndex;
    }
    if (_maxBuiltIndex == null || flatIndex > _maxBuiltIndex!) {
      _maxBuiltIndex = flatIndex;
    }
  }

  Future<void> _waitForNextFrame() {
    final completer = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!completer.isCompleted) completer.complete();
    });
    WidgetsBinding.instance.scheduleFrame();
    return completer.future;
  }

  /// Scrolls the vertical list to center [widget.selectedFlatIndex].
  /// Flow:
  /// 1. If the selected item is already mounted, center it immediately with [Scrollable.ensureVisible].
  /// 2. If offscreen, jump or animate to the estimated pixel offset derived from index ratio.
  /// 3. Refine across post-frame callbacks using the built index window until mounted, then center.
  Future<void> _handleScrollToSelected() async {
    final int? selectedIndex = widget.selectedFlatIndex;
    if (!mounted || selectedIndex == null || widget.totalItemCount <= 0 || !widget.controller.hasClients) {
      return;
    }

    final int generation = ++_scrollGeneration;
    final bool animate = widget.animate;

    // Fast path when the selected item is already in the viewport.
    final mountedContext = _selectedItemKey.currentContext;
    if (mountedContext != null && mountedContext.mounted) {
      await Scrollable.ensureVisible(
        mountedContext,
        alignment: 0.5,
        duration: animate ? _scrollAnimationDuration : Duration.zero,
        curve: Curves.easeOut,
      );
      return;
    }

    final pos = widget.controller.position;
    final double totalExtent = pos.maxScrollExtent + pos.viewportDimension;
    final double estimatedCenter = ((selectedIndex + 0.5) / widget.totalItemCount) * totalExtent;
    final double initialTarget = (estimatedCenter - pos.viewportDimension / 2).clamp(
      pos.minScrollExtent,
      pos.maxScrollExtent,
    );

    _minBuiltIndex = null;
    _maxBuiltIndex = null;

    if (animate) {
      await widget.controller.animateTo(
        initialTarget,
        duration: _scrollAnimationDuration,
        curve: Curves.easeOut,
      );
    } else {
      widget.controller.jumpTo(initialTarget);
    }

    for (int attempt = 0; attempt < _maxRefinementSteps; attempt++) {
      await _waitForNextFrame();
      if (!mounted || generation != _scrollGeneration || !widget.controller.hasClients) return;

      final currentContext = _selectedItemKey.currentContext;
      if (currentContext != null && currentContext.mounted) {
        await Scrollable.ensureVisible(
          currentContext,
          alignment: 0.5,
          duration: animate ? _refineAnimationDuration : Duration.zero,
          curve: Curves.easeOut,
        );
        return;
      }

      final currentPos = widget.controller.position;
      final double step = math.max(120.0, currentPos.viewportDimension * 0.75);
      double nextOffset;

      if (_maxBuiltIndex != null && selectedIndex > _maxBuiltIndex!) {
        if (currentPos.pixels >= currentPos.maxScrollExtent - 0.5) break;
        nextOffset = (currentPos.pixels + step).clamp(currentPos.minScrollExtent, currentPos.maxScrollExtent);
      } else if (_minBuiltIndex != null && selectedIndex < _minBuiltIndex!) {
        if (currentPos.pixels <= currentPos.minScrollExtent + 0.5) break;
        nextOffset = (currentPos.pixels - step).clamp(currentPos.minScrollExtent, currentPos.maxScrollExtent);
      } else {
        final updatedTotal = currentPos.maxScrollExtent + currentPos.viewportDimension;
        final updatedCenter = ((selectedIndex + 0.5) / widget.totalItemCount) * updatedTotal;
        nextOffset = (updatedCenter - currentPos.viewportDimension / 2).clamp(
          currentPos.minScrollExtent,
          currentPos.maxScrollExtent,
        );
        if ((nextOffset - currentPos.pixels).abs() < 1.0) break;
      }

      _minBuiltIndex = null;
      _maxBuiltIndex = null;
      widget.controller.jumpTo(nextOffset);
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _selectedItemKey, _recordBuiltIndex);
  }
}
