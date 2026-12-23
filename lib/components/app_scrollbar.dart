import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../models/app_color_theme.dart';
import '../models/app_settings.dart';

/// A customizable desktop scrollbar rendered in a dedicated gutter beside [child].
///
/// Supports both [Axis.vertical] and [Axis.horizontal] with optional stepper arrows,
/// configurable thickness, handle styles, and configurable track click behavior (page step
/// or jump/scrub).
class AppScrollbar extends StatefulWidget {
  static const Key verticalGutterKey = Key('app_scrollbar_vertical_gutter');
  static const Key horizontalGutterKey = Key('app_scrollbar_horizontal_gutter');
  static const Key upArrowKey = Key('app_scrollbar_up_arrow');
  static const Key downArrowKey = Key('app_scrollbar_down_arrow');
  static const Key leftArrowKey = Key('app_scrollbar_left_arrow');
  static const Key rightArrowKey = Key('app_scrollbar_right_arrow');
  static const Key verticalTrackKey = Key('app_scrollbar_vertical_track');
  static const Key horizontalTrackKey = Key('app_scrollbar_horizontal_track');
  static const Key verticalThumbKey = Key('app_scrollbar_vertical_thumb');
  static const Key horizontalThumbKey = Key('app_scrollbar_horizontal_thumb');

  // Backward-compatible aliases for vertical scrollbar keys.
  static const Key gutterKey = verticalGutterKey;
  static const Key trackKey = verticalTrackKey;
  static const Key thumbKey = verticalThumbKey;

  final ScrollController controller;
  final Widget child;
  final Axis axis;

  /// Optional explicit configuration override; defaults to [AppTheme.scrollbarConfig].
  final AppScrollbarConfig? config;

  const AppScrollbar({
    super.key,
    required this.controller,
    required this.child,
    this.axis = Axis.vertical,
    this.config,
  });

  @override
  State<AppScrollbar> createState() => _AppScrollbarState();
}

class _AppScrollbarState extends State<AppScrollbar> {
  @override
  Widget build(BuildContext context) {
    final explicitConfig = widget.config;
    if (explicitConfig != null) {
      return _buildLayout(context, explicitConfig);
    }
    return ValueListenableBuilder<AppScrollbarConfig>(
      valueListenable: AppTheme.scrollbarConfig,
      builder: (context, config, _) => _buildLayout(context, config),
    );
  }

  Widget _buildLayout(BuildContext context, AppScrollbarConfig config) {
    final content = ScrollConfiguration(
      // Suppress Flutter's default overlay desktop scrollbar so only our gutter renders.
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: widget.child,
    );

    if (widget.axis == Axis.vertical) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: content),
          AppScrollbarGutter(
            controller: widget.controller,
            axis: Axis.vertical,
            config: config,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: content),
        AppScrollbarGutter(
          controller: widget.controller,
          axis: Axis.horizontal,
          config: config,
        ),
      ],
    );
  }
}

/// Composes a vertical gutter on the right and an optional horizontal gutter on the bottom
/// around a two-axis scrollable [child], filling the bottom-right corner junction cleanly.
class AppDualScrollbar extends StatelessWidget {
  static const Key cornerKey = Key('app_scrollbar_corner');

  final ScrollController verticalController;
  final ScrollController? horizontalController;
  final bool showHorizontal;
  final AppScrollbarConfig? config;
  final Widget child;

  const AppDualScrollbar({
    super.key,
    required this.verticalController,
    this.horizontalController,
    this.showHorizontal = true,
    this.config,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final explicitConfig = config;
    if (explicitConfig != null) {
      return _buildLayout(context, explicitConfig);
    }
    return ValueListenableBuilder<AppScrollbarConfig>(
      valueListenable: AppTheme.scrollbarConfig,
      builder: (context, activeConfig, _) => _buildLayout(context, activeConfig),
    );
  }

  Widget _buildLayout(BuildContext context, AppScrollbarConfig activeConfig) {
    final bool hasHorizontal = showHorizontal && horizontalController != null;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cornerBg = theme.colorScheme.surfaceContainerHighest.withValues(alpha: isDark ? 0.35 : 0.45);
    final borderColor = theme.dividerColor.withValues(alpha: 0.45);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                  child: child,
                ),
              ),
              AppScrollbarGutter(
                controller: verticalController,
                axis: Axis.vertical,
                config: activeConfig,
              ),
            ],
          ),
        ),
        if (hasHorizontal)
          SizedBox(
            height: activeConfig.width,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: AppScrollbarGutter(
                    controller: horizontalController!,
                    axis: Axis.horizontal,
                    config: activeConfig,
                  ),
                ),
                Container(
                  key: cornerKey,
                  width: activeConfig.width,
                  height: activeConfig.width,
                  decoration: BoxDecoration(
                    color: cornerBg,
                    border: Border(
                      top: BorderSide(color: borderColor, width: 1.0),
                      left: BorderSide(color: borderColor, width: 1.0),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Standalone interactive scrollbar gutter bound to a [ScrollController] on a single [axis].
class AppScrollbarGutter extends StatefulWidget {
  final ScrollController controller;
  final Axis axis;
  final AppScrollbarConfig config;

  const AppScrollbarGutter({
    super.key,
    required this.controller,
    required this.axis,
    required this.config,
  });

  @override
  State<AppScrollbarGutter> createState() => _AppScrollbarGutterState();
}

class _AppScrollbarGutterState extends State<AppScrollbarGutter> {
  // --- Scroll Metrics State ---
  _ScrollMetricsSnapshot _metrics = _ScrollMetricsSnapshot.empty;
  bool _metricsSyncScheduled = false;
  ScrollPosition? _attachedPosition;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerChanged);
    _scheduleMetricsSync();
  }

  @override
  void didUpdateWidget(covariant AppScrollbarGutter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      _detachPositionListener();
      widget.controller.addListener(_handleControllerChanged);
    }
    _scheduleMetricsSync();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    _detachPositionListener();
    super.dispose();
  }

  ScrollPosition? get _activePosition {
    if (!widget.controller.hasClients || widget.controller.positions.length != 1) {
      return null;
    }
    final position = widget.controller.position;
    if (!position.hasContentDimensions || !position.hasViewportDimension) {
      return null;
    }
    return position;
  }

  void _attachPositionListener(ScrollPosition? position) {
    if (identical(_attachedPosition, position)) return;
    _detachPositionListener();
    _attachedPosition = position;
    position?.isScrollingNotifier.addListener(_handleControllerChanged);
  }

  void _detachPositionListener() {
    _attachedPosition?.isScrollingNotifier.removeListener(_handleControllerChanged);
    _attachedPosition = null;
  }

  void _handleControllerChanged() {
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      _scheduleMetricsSync();
    } else {
      _syncMetrics();
    }
  }

  void _scheduleMetricsSync() {
    if (!mounted || _metricsSyncScheduled) return;
    _metricsSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _metricsSyncScheduled = false;
      if (mounted) {
        _syncMetrics();
      }
    });
  }

  void _syncMetrics() {
    final position = _activePosition;
    _attachPositionListener(position);
    final next = _ScrollMetricsSnapshot.fromPosition(position);
    if (next != _metrics) {
      setState(() {
        _metrics = next;
      });
    }
  }

  void _scrollBy(double delta, {bool animate = false}) {
    final position = _activePosition;
    if (position == null) return;
    final target = (position.pixels + delta).clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < 0.01) return;
    if (animate) {
      position.animateTo(target, duration: const Duration(milliseconds: 100), curve: Curves.easeOut);
    } else {
      position.jumpTo(target);
    }
  }

  void _jumpToPixels(double targetPixels) {
    final position = _activePosition;
    if (position == null) return;
    final clamped = targetPixels.clamp(position.minScrollExtent, position.maxScrollExtent);
    position.jumpTo(clamped);
  }

  double _arrowStep() {
    if (!_metrics.canScroll) return 0.0;
    return math.min(48.0, math.max(16.0, _metrics.viewportDimension * 0.25));
  }

  @override
  Widget build(BuildContext context) {
    // Re-check metrics after layout updates (e.g. content resize or window resize).
    _scheduleMetricsSync();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final trackBg = theme.colorScheme.surfaceContainerHighest.withValues(alpha: isDark ? 0.35 : 0.45);
    final borderColor = theme.dividerColor.withValues(alpha: 0.45);
    final isVertical = widget.axis == Axis.vertical;

    final track = DecoratedBox(
      decoration: BoxDecoration(
        border: isVertical
            ? Border(left: BorderSide(color: borderColor, width: 1.0))
            : Border(top: BorderSide(color: borderColor, width: 1.0)),
      ),
      child: _ScrollbarTrack(
        axis: widget.axis,
        config: widget.config,
        metrics: _metrics,
        onScrollBy: _scrollBy,
        onJumpToPixels: _jumpToPixels,
      ),
    );

    if (isVertical) {
      return SizedBox(
        key: AppScrollbar.verticalGutterKey,
        width: widget.config.width,
        child: ColoredBox(
          color: trackBg,
          child: Column(
            children: [
              if (widget.config.showArrows)
                _ScrollbarArrowButton(
                  key: AppScrollbar.upArrowKey,
                  direction: _ArrowDirection.up,
                  size: widget.config.width,
                  enabled: _metrics.canScrollBackward,
                  onStep: ({required bool isRepeat}) => _scrollBy(-_arrowStep(), animate: !isRepeat),
                ),
              Expanded(child: track),
              if (widget.config.showArrows)
                _ScrollbarArrowButton(
                  key: AppScrollbar.downArrowKey,
                  direction: _ArrowDirection.down,
                  size: widget.config.width,
                  enabled: _metrics.canScrollForward,
                  onStep: ({required bool isRepeat}) => _scrollBy(_arrowStep(), animate: !isRepeat),
                ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      key: AppScrollbar.horizontalGutterKey,
      height: widget.config.width,
      child: ColoredBox(
        color: trackBg,
        child: Row(
          children: [
            if (widget.config.showArrows)
              _ScrollbarArrowButton(
                key: AppScrollbar.leftArrowKey,
                direction: _ArrowDirection.left,
                size: widget.config.width,
                enabled: _metrics.canScrollBackward,
                onStep: ({required bool isRepeat}) => _scrollBy(-_arrowStep(), animate: !isRepeat),
              ),
            Expanded(child: track),
            if (widget.config.showArrows)
              _ScrollbarArrowButton(
                key: AppScrollbar.rightArrowKey,
                direction: _ArrowDirection.right,
                size: widget.config.width,
                enabled: _metrics.canScrollForward,
                onStep: ({required bool isRepeat}) => _scrollBy(_arrowStep(), animate: !isRepeat),
              ),
          ],
        ),
      ),
    );
  }
}

/// Immutable snapshot of scroll extents used to compute thumb geometry and arrow states.
class _ScrollMetricsSnapshot {
  static const empty = _ScrollMetricsSnapshot(
    hasDimensions: false,
    pixels: 0.0,
    minScrollExtent: 0.0,
    maxScrollExtent: 0.0,
    viewportDimension: 0.0,
  );

  final bool hasDimensions;
  final double pixels;
  final double minScrollExtent;
  final double maxScrollExtent;
  final double viewportDimension;

  const _ScrollMetricsSnapshot({
    required this.hasDimensions,
    required this.pixels,
    required this.minScrollExtent,
    required this.maxScrollExtent,
    required this.viewportDimension,
  });

  factory _ScrollMetricsSnapshot.fromPosition(ScrollPosition? position) {
    if (position == null) return empty;
    return _ScrollMetricsSnapshot(
      hasDimensions: true,
      pixels: position.pixels,
      minScrollExtent: position.minScrollExtent,
      maxScrollExtent: position.maxScrollExtent,
      viewportDimension: position.viewportDimension,
    );
  }

  double get scrollableRange => math.max(0.0, maxScrollExtent - minScrollExtent);
  bool get canScroll => hasDimensions && scrollableRange > 0.5 && viewportDimension > 0.0;
  bool get canScrollBackward => canScroll && pixels > minScrollExtent + 0.5;
  bool get canScrollForward => canScroll && pixels < maxScrollExtent - 0.5;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is _ScrollMetricsSnapshot &&
        other.hasDimensions == hasDimensions &&
        (other.pixels - pixels).abs() < 0.01 &&
        (other.minScrollExtent - minScrollExtent).abs() < 0.01 &&
        (other.maxScrollExtent - maxScrollExtent).abs() < 0.01 &&
        (other.viewportDimension - viewportDimension).abs() < 0.01;
  }

  @override
  int get hashCode => Object.hash(
    hasDimensions,
    pixels.round(),
    minScrollExtent.round(),
    maxScrollExtent.round(),
    viewportDimension.round(),
  );
}

enum _ArrowDirection { up, down, left, right }

/// Interactive stepper button placed at either end of a scrollbar gutter.
class _ScrollbarArrowButton extends StatefulWidget {
  final _ArrowDirection direction;
  final double size;
  final bool enabled;
  final void Function({required bool isRepeat}) onStep;

  const _ScrollbarArrowButton({
    super.key,
    required this.direction,
    required this.size,
    required this.enabled,
    required this.onStep,
  });

  @override
  State<_ScrollbarArrowButton> createState() => _ScrollbarArrowButtonState();
}

class _ScrollbarArrowButtonState extends State<_ScrollbarArrowButton> {
  static const Duration _initialRepeatDelay = Duration(milliseconds: 350);
  static const Duration _repeatInterval = Duration(milliseconds: 50);

  bool _isHovered = false;
  bool _isPressed = false;
  Timer? _delayTimer;
  Timer? _repeatTimer;

  @override
  void didUpdateWidget(covariant _ScrollbarArrowButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && (_isPressed || _delayTimer != null || _repeatTimer != null)) {
      _stopRepeating();
    }
  }

  @override
  void dispose() {
    _stopRepeating(updateState: false);
    super.dispose();
  }

  void _startRepeating() {
    if (!widget.enabled) return;
    _stopRepeating(updateState: false);
    setState(() => _isPressed = true);
    widget.onStep(isRepeat: false);
    _delayTimer = Timer(_initialRepeatDelay, () {
      _repeatTimer = Timer.periodic(_repeatInterval, (_) {
        if (!mounted || !widget.enabled) {
          _stopRepeating();
          return;
        }
        widget.onStep(isRepeat: true);
      });
    });
  }

  void _stopRepeating({bool updateState = true}) {
    _delayTimer?.cancel();
    _delayTimer = null;
    _repeatTimer?.cancel();
    _repeatTimer = null;
    if (updateState && mounted && _isPressed) {
      setState(() => _isPressed = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    Color backgroundColor = colorScheme.onSurface.withValues(alpha: isDark ? 0.05 : 0.03);
    if (widget.enabled) {
      if (_isPressed) {
        backgroundColor = colorScheme.primary.withValues(alpha: isDark ? 0.35 : 0.25);
      } else if (_isHovered) {
        backgroundColor = colorScheme.onSurface.withValues(alpha: isDark ? 0.14 : 0.10);
      }
    }

    final Color buttonBorderColor = widget.enabled
        ? (_isPressed
              ? colorScheme.primary.withValues(alpha: 0.75)
              : _isHovered
              ? colorScheme.outline.withValues(alpha: isDark ? 0.65 : 0.55)
              : colorScheme.outline.withValues(alpha: isDark ? 0.45 : 0.35))
        : theme.dividerColor.withValues(alpha: 0.45);

    final Color arrowColor = widget.enabled
        ? (_isPressed ? colorScheme.primary : colorScheme.onSurface.withValues(alpha: isDark ? 0.78 : 0.72))
        : colorScheme.onSurface.withValues(alpha: 0.22);

    return MouseRegion(
      cursor: widget.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.enabled ? (_) => _startRepeating() : null,
        onTapUp: (_) => _stopRepeating(),
        onTapCancel: _stopRepeating,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: backgroundColor,
            border: Border.all(color: buttonBorderColor, width: 1.0),
          ),
          child: CustomPaint(
            painter: _ScrollbarArrowPainter(direction: widget.direction, color: arrowColor),
          ),
        ),
      ),
    );
  }
}

/// Paints a crisp directional triangle scaled proportionally to the arrow button size.
class _ScrollbarArrowPainter extends CustomPainter {
  final _ArrowDirection direction;
  final Color color;

  const _ScrollbarArrowPainter({required this.direction, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final double primarySpan = (size.width * 0.50).clamp(4.0, 12.0);
    final double secondarySpan = (size.height * 0.28).clamp(2.5, 7.0);
    final double cx = size.width / 2;
    final double cy = size.height / 2;
    final double halfPrimary = primarySpan / 2;
    final double halfSecondary = secondarySpan / 2;

    final path = Path();
    switch (direction) {
      case _ArrowDirection.up:
        path
          ..moveTo(cx, cy - halfSecondary)
          ..lineTo(cx + halfPrimary, cy + halfSecondary)
          ..lineTo(cx - halfPrimary, cy + halfSecondary)
          ..close();
      case _ArrowDirection.down:
        path
          ..moveTo(cx, cy + halfSecondary)
          ..lineTo(cx + halfPrimary, cy - halfSecondary)
          ..lineTo(cx - halfPrimary, cy - halfSecondary)
          ..close();
      case _ArrowDirection.left:
        path
          ..moveTo(cx - halfSecondary, cy)
          ..lineTo(cx + halfSecondary, cy - halfPrimary)
          ..lineTo(cx + halfSecondary, cy + halfPrimary)
          ..close();
      case _ArrowDirection.right:
        path
          ..moveTo(cx + halfSecondary, cy)
          ..lineTo(cx - halfSecondary, cy - halfPrimary)
          ..lineTo(cx - halfSecondary, cy + halfPrimary)
          ..close();
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ScrollbarArrowPainter oldDelegate) {
    return oldDelegate.direction != direction || oldDelegate.color != color;
  }
}

/// Interactive scrollbar track that renders the drag handle and handles track clicks/drags.
class _ScrollbarTrack extends StatefulWidget {
  final Axis axis;
  final AppScrollbarConfig config;
  final _ScrollMetricsSnapshot metrics;
  final void Function(double delta, {bool animate}) onScrollBy;
  final ValueChanged<double> onJumpToPixels;

  const _ScrollbarTrack({
    required this.axis,
    required this.config,
    required this.metrics,
    required this.onScrollBy,
    required this.onJumpToPixels,
  });

  @override
  State<_ScrollbarTrack> createState() => _ScrollbarTrackState();
}

class _ScrollbarTrackState extends State<_ScrollbarTrack> {
  static const Duration _pageInitialDelay = Duration(milliseconds: 350);
  static const Duration _pageRepeatInterval = Duration(milliseconds: 80);

  bool _isThumbHovered = false;
  bool _isThumbDragging = false;
  double _dragStartGlobalPos = 0.0;
  double _dragStartPixels = 0.0;

  Timer? _pageDelayTimer;
  Timer? _pageRepeatTimer;
  double? _activeTrackTapPos;
  double _lastTrackExtent = 0.0;

  bool get _isVertical => widget.axis == Axis.vertical;

  @override
  void dispose() {
    _stopTrackRepeat();
    super.dispose();
  }

  void _stopTrackRepeat() {
    _pageDelayTimer?.cancel();
    _pageDelayTimer = null;
    _pageRepeatTimer?.cancel();
    _pageRepeatTimer = null;
    _activeTrackTapPos = null;
  }

  _ThumbGeometry _computeGeometry(double trackExtent) {
    final metrics = widget.metrics;
    if (!metrics.canScroll || trackExtent <= 0.0) {
      return _ThumbGeometry.hidden;
    }

    final totalContent = metrics.viewportDimension + metrics.scrollableRange;
    final rawThumbLength = trackExtent * (metrics.viewportDimension / totalContent);
    final minThumbLength = math.min(trackExtent, math.max(24.0, widget.config.width * 1.5));
    final thumbLength = rawThumbLength.clamp(minThumbLength, trackExtent);
    final availableTravel = math.max(0.0, trackExtent - thumbLength);
    final scrollFraction = ((metrics.pixels - metrics.minScrollExtent) / metrics.scrollableRange).clamp(0.0, 1.0);
    final thumbStart = availableTravel * scrollFraction;

    return _ThumbGeometry(
      visible: true,
      start: thumbStart,
      length: thumbLength,
      availableTravel: availableTravel,
    );
  }

  void _jumpTrackToLocalPos(double localPos, double trackExtent) {
    final geometry = _computeGeometry(trackExtent);
    if (!geometry.visible || geometry.availableTravel <= 0.0) return;

    final targetStart = (localPos - geometry.length / 2).clamp(0.0, geometry.availableTravel);
    final fraction = targetStart / geometry.availableTravel;
    final targetPixels = widget.metrics.minScrollExtent + fraction * widget.metrics.scrollableRange;
    widget.onJumpToPixels(targetPixels);
  }

  void _pageTrackToward(double localPos, double trackExtent, {required bool isRepeat}) {
    final geometry = _computeGeometry(trackExtent);
    if (!geometry.visible) {
      _stopTrackRepeat();
      return;
    }

    final pageDelta = math.max(24.0, widget.metrics.viewportDimension * 0.85);
    if (localPos < geometry.start) {
      widget.onScrollBy(-pageDelta, animate: !isRepeat);
    } else if (localPos > geometry.start + geometry.length) {
      widget.onScrollBy(pageDelta, animate: !isRepeat);
    } else {
      // Stop repeating once the thumb reaches the held cursor position.
      _stopTrackRepeat();
    }
  }

  void _handleTrackTapDown(TapDownDetails details, double trackExtent) {
    if (!widget.metrics.canScroll) return;
    _lastTrackExtent = trackExtent;
    final localPos = _isVertical ? details.localPosition.dy : details.localPosition.dx;

    if (widget.config.trackClickBehavior == ScrollbarTrackClickBehavior.jump) {
      _jumpTrackToLocalPos(localPos, trackExtent);
      return;
    }

    _stopTrackRepeat();
    _activeTrackTapPos = localPos;
    _pageTrackToward(localPos, trackExtent, isRepeat: false);
    _pageDelayTimer = Timer(_pageInitialDelay, () {
      _pageRepeatTimer = Timer.periodic(_pageRepeatInterval, (_) {
        if (!mounted || _activeTrackTapPos == null) {
          _stopTrackRepeat();
          return;
        }
        _pageTrackToward(_activeTrackTapPos!, _lastTrackExtent, isRepeat: true);
      });
    });
  }

  void _handleThumbDragStart(DragStartDetails details) {
    if (!widget.metrics.canScroll) return;
    _stopTrackRepeat();
    setState(() => _isThumbDragging = true);
    _dragStartGlobalPos = _isVertical ? details.globalPosition.dy : details.globalPosition.dx;
    _dragStartPixels = widget.metrics.pixels;
  }

  void _handleThumbDragUpdate(DragUpdateDetails details, double trackExtent) {
    if (!_isThumbDragging || !widget.metrics.canScroll) return;
    final geometry = _computeGeometry(trackExtent);
    if (!geometry.visible || geometry.availableTravel <= 0.0) return;

    final currentGlobalPos = _isVertical ? details.globalPosition.dy : details.globalPosition.dx;
    final deltaPos = currentGlobalPos - _dragStartGlobalPos;
    final deltaPixels = (deltaPos / geometry.availableTravel) * widget.metrics.scrollableRange;
    widget.onJumpToPixels(_dragStartPixels + deltaPixels);
  }

  void _handleThumbDragEnd() {
    if (_isThumbDragging) {
      setState(() => _isThumbDragging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final trackExtent = _isVertical ? constraints.maxHeight : constraints.maxWidth;
        final geometry = _computeGeometry(trackExtent);
        final isJumpMode = widget.config.trackClickBehavior == ScrollbarTrackClickBehavior.jump;

        final trackGesture = GestureDetector(
          key: _isVertical ? AppScrollbar.verticalTrackKey : AppScrollbar.horizontalTrackKey,
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => _handleTrackTapDown(details, trackExtent),
          onTapUp: (_) => _stopTrackRepeat(),
          onTapCancel: _stopTrackRepeat,
          onVerticalDragStart: _isVertical && isJumpMode && widget.metrics.canScroll
              ? (details) {
                  setState(() => _isThumbDragging = true);
                  _jumpTrackToLocalPos(details.localPosition.dy, trackExtent);
                }
              : null,
          onVerticalDragUpdate: _isVertical && isJumpMode && widget.metrics.canScroll
              ? (details) => _jumpTrackToLocalPos(details.localPosition.dy, trackExtent)
              : null,
          onVerticalDragEnd: _isVertical && isJumpMode ? (_) => _handleThumbDragEnd() : null,
          onVerticalDragCancel: _isVertical && isJumpMode ? _handleThumbDragEnd : null,
          onHorizontalDragStart: !_isVertical && isJumpMode && widget.metrics.canScroll
              ? (details) {
                  setState(() => _isThumbDragging = true);
                  _jumpTrackToLocalPos(details.localPosition.dx, trackExtent);
                }
              : null,
          onHorizontalDragUpdate: !_isVertical && isJumpMode && widget.metrics.canScroll
              ? (details) => _jumpTrackToLocalPos(details.localPosition.dx, trackExtent)
              : null,
          onHorizontalDragEnd: !_isVertical && isJumpMode ? (_) => _handleThumbDragEnd() : null,
          onHorizontalDragCancel: !_isVertical && isJumpMode ? _handleThumbDragEnd : null,
          child: const SizedBox.expand(),
        );

        final thumbWidget = MouseRegion(
          cursor: _isThumbDragging ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
          onEnter: (_) => setState(() => _isThumbHovered = true),
          onExit: (_) => setState(() => _isThumbHovered = false),
          child: GestureDetector(
            key: _isVertical ? AppScrollbar.verticalThumbKey : AppScrollbar.horizontalThumbKey,
            behavior: HitTestBehavior.opaque,
            onVerticalDragStart: _isVertical ? _handleThumbDragStart : null,
            onVerticalDragUpdate: _isVertical ? (d) => _handleThumbDragUpdate(d, trackExtent) : null,
            onVerticalDragEnd: _isVertical ? (_) => _handleThumbDragEnd() : null,
            onVerticalDragCancel: _isVertical ? _handleThumbDragEnd : null,
            onHorizontalDragStart: !_isVertical ? _handleThumbDragStart : null,
            onHorizontalDragUpdate: !_isVertical ? (d) => _handleThumbDragUpdate(d, trackExtent) : null,
            onHorizontalDragEnd: !_isVertical ? (_) => _handleThumbDragEnd() : null,
            onHorizontalDragCancel: !_isVertical ? _handleThumbDragEnd : null,
            child: _ScrollbarThumb(
              axis: widget.axis,
              style: widget.config.handleStyle,
              gutterThickness: widget.config.width,
              isHovered: _isThumbHovered,
              isDragging: _isThumbDragging,
            ),
          ),
        );

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(child: trackGesture),
            if (geometry.visible)
              Positioned(
                top: _isVertical ? geometry.start : 0,
                bottom: _isVertical ? null : 0,
                left: _isVertical ? 0 : geometry.start,
                right: _isVertical ? 0 : null,
                height: _isVertical ? geometry.length : null,
                width: _isVertical ? null : geometry.length,
                child: thumbWidget,
              ),
          ],
        );
      },
    );
  }
}

class _ThumbGeometry {
  static const hidden = _ThumbGeometry(visible: false, start: 0.0, length: 0.0, availableTravel: 0.0);

  final bool visible;
  final double start;
  final double length;
  final double availableTravel;

  const _ThumbGeometry({
    required this.visible,
    required this.start,
    required this.length,
    required this.availableTravel,
  });
}

/// Renders the visual drag handle according to the selected [ScrollbarHandleStyle].
class _ScrollbarThumb extends StatelessWidget {
  final Axis axis;
  final ScrollbarHandleStyle style;
  final double gutterThickness;
  final bool isHovered;
  final bool isDragging;

  const _ScrollbarThumb({
    required this.axis,
    required this.style,
    required this.gutterThickness,
    required this.isHovered,
    required this.isDragging,
  });

  ShapeBorder _buildShape(double thumbCrossExtent) {
    switch (style) {
      case ScrollbarHandleStyle.pill:
        return const StadiumBorder();
      case ScrollbarHandleStyle.rounded:
        return RoundedRectangleBorder(
          borderRadius: BorderRadius.circular((thumbCrossExtent * 0.25).clamp(2.0, 4.0)),
        );
      case ScrollbarHandleStyle.square:
        return const RoundedRectangleBorder(borderRadius: BorderRadius.zero);
      case ScrollbarHandleStyle.beveled:
        return BeveledRectangleBorder(
          borderRadius: BorderRadius.circular((thumbCrossExtent * 0.35).clamp(2.0, 5.0)),
        );
      case ScrollbarHandleStyle.classicGrip:
        return RoundedRectangleBorder(
          borderRadius: BorderRadius.circular((thumbCrossExtent * 0.20).clamp(1.5, 3.0)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final customColors = theme.extension<AppCustomThemeColors>();
    final isDark = theme.brightness == Brightness.dark;
    final crossInset = gutterThickness >= 12.0 ? 2.0 : 1.0;
    final thumbCrossExtent = math.max(4.0, gutterThickness - crossInset * 2);

    final Color thumbColor;
    if (customColors != null) {
      thumbColor = isDragging ? customColors.accentColor : customColors.scrollbarThumb;
    } else if (isDragging) {
      thumbColor = colorScheme.primary.withValues(alpha: 0.88);
    } else if (isHovered) {
      thumbColor = colorScheme.onSurface.withValues(alpha: isDark ? 0.54 : 0.46);
    } else {
      thumbColor = colorScheme.onSurface.withValues(alpha: isDark ? 0.34 : 0.28);
    }

    final padding = axis == Axis.vertical
        ? EdgeInsets.symmetric(horizontal: crossInset, vertical: 1.0)
        : EdgeInsets.symmetric(horizontal: 1.0, vertical: crossInset);

    return Padding(
      padding: padding,
      child: DecoratedBox(
        decoration: ShapeDecoration(color: thumbColor, shape: _buildShape(thumbCrossExtent)),
        child: style == ScrollbarHandleStyle.classicGrip
            ? CustomPaint(
                painter: _ClassicGripPainter(
                  axis: axis,
                  color: colorScheme.surface.withValues(alpha: isDark ? 0.55 : 0.72),
                ),
              )
            : const SizedBox.expand(),
      ),
    );
  }
}

/// Paints three subtle centered grip ridges for [ScrollbarHandleStyle.classicGrip].
class _ClassicGripPainter extends CustomPainter {
  final Axis axis;
  final Color color;

  const _ClassicGripPainter({required this.axis, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    const spacing = 3.0;
    if (axis == Axis.vertical) {
      if (size.height < 20.0 || size.width < 4.0) return;
      final margin = (size.width * 0.22).clamp(1.5, 4.0);
      final left = margin;
      final right = size.width - margin;
      if (right <= left) return;
      final cy = size.height / 2;
      canvas.drawLine(Offset(left, cy - spacing), Offset(right, cy - spacing), paint);
      canvas.drawLine(Offset(left, cy), Offset(right, cy), paint);
      canvas.drawLine(Offset(left, cy + spacing), Offset(right, cy + spacing), paint);
    } else {
      if (size.width < 20.0 || size.height < 4.0) return;
      final margin = (size.height * 0.22).clamp(1.5, 4.0);
      final top = margin;
      final bottom = size.height - margin;
      if (bottom <= top) return;
      final cx = size.width / 2;
      canvas.drawLine(Offset(cx - spacing, top), Offset(cx - spacing, bottom), paint);
      canvas.drawLine(Offset(cx, top), Offset(cx, bottom), paint);
      canvas.drawLine(Offset(cx + spacing, top), Offset(cx + spacing, bottom), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ClassicGripPainter oldDelegate) {
    return oldDelegate.axis != axis || oldDelegate.color != color;
  }
}
