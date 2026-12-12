import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../models/app_settings.dart';

/// A customizable desktop vertical scrollbar rendered in a dedicated gutter beside [child].
///
/// Supports optional top/bottom arrow buttons, configurable gutter width, multiple drag handle
/// shapes, and configurable track click behavior (page up/down or jump to position).
class AppScrollbar extends StatefulWidget {
  static const Key gutterKey = Key('app_scrollbar_gutter');
  static const Key upArrowKey = Key('app_scrollbar_up_arrow');
  static const Key downArrowKey = Key('app_scrollbar_down_arrow');
  static const Key trackKey = Key('app_scrollbar_track');
  static const Key thumbKey = Key('app_scrollbar_thumb');

  final ScrollController controller;
  final Widget child;

  /// Optional explicit configuration override; defaults to [AppTheme.scrollbarConfig].
  final AppScrollbarConfig? config;

  const AppScrollbar({
    super.key,
    required this.controller,
    required this.child,
    this.config,
  });

  @override
  State<AppScrollbar> createState() => _AppScrollbarState();
}

class _AppScrollbarState extends State<AppScrollbar> {
  // --- Scroll Metrics State ---
  _ScrollMetricsSnapshot _metrics = _ScrollMetricsSnapshot.empty;
  bool _metricsSyncScheduled = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerChanged);
    _scheduleMetricsSync();
  }

  @override
  void didUpdateWidget(covariant AppScrollbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      widget.controller.addListener(_handleControllerChanged);
    }
    // Re-sync after view switches where a new Scrollable may attach or detach.
    _scheduleMetricsSync();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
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
    final next = _ScrollMetricsSnapshot.fromPosition(_activePosition);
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: (notification) {
              _scheduleMetricsSync();
              return false;
            },
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                _scheduleMetricsSync();
                return false;
              },
              child: ScrollConfiguration(
                // Suppress Flutter's default overlay desktop scrollbar so only our gutter renders.
                behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                child: widget.child,
              ),
            ),
          ),
        ),
        _ScrollbarGutter(
          config: config,
          metrics: _metrics,
          onScrollBy: _scrollBy,
          onJumpToPixels: _jumpToPixels,
        ),
      ],
    );
  }
}

/// Immutable snapshot of vertical scroll extents used to compute thumb geometry and button states.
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
  bool get canScrollUp => canScroll && pixels > minScrollExtent + 0.5;
  bool get canScrollDown => canScroll && pixels < maxScrollExtent - 0.5;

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
  int get hashCode => Object.hash(hasDimensions, pixels.round(), minScrollExtent.round(), maxScrollExtent.round(), viewportDimension.round());
}

/// The vertical gutter containing optional top/bottom arrow buttons and the interactive track.
class _ScrollbarGutter extends StatelessWidget {
  final AppScrollbarConfig config;
  final _ScrollMetricsSnapshot metrics;
  final void Function(double delta, {bool animate}) onScrollBy;
  final ValueChanged<double> onJumpToPixels;

  const _ScrollbarGutter({
    required this.config,
    required this.metrics,
    required this.onScrollBy,
    required this.onJumpToPixels,
  });

  double _arrowStep() {
    if (!metrics.canScroll) return 0.0;
    return math.min(48.0, math.max(16.0, metrics.viewportDimension * 0.25));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final trackBg = theme.colorScheme.surfaceContainerHighest.withValues(alpha: isDark ? 0.35 : 0.45);
    final borderColor = theme.dividerColor.withValues(alpha: 0.45);

    return SizedBox(
      key: AppScrollbar.gutterKey,
      width: config.width,
      child: ColoredBox(
        color: trackBg,
        child: Column(
          children: [
            if (config.showArrows)
              _ScrollbarArrowButton(
                key: AppScrollbar.upArrowKey,
                isUp: true,
                size: config.width,
                enabled: metrics.canScrollUp,
                onStep: ({required bool isRepeat}) => onScrollBy(-_arrowStep(), animate: !isRepeat),
              ),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(left: BorderSide(color: borderColor, width: 1.0)),
                ),
                child: _ScrollbarTrack(
                  config: config,
                  metrics: metrics,
                  onScrollBy: onScrollBy,
                  onJumpToPixels: onJumpToPixels,
                ),
              ),
            ),
            if (config.showArrows)
              _ScrollbarArrowButton(
                key: AppScrollbar.downArrowKey,
                isUp: false,
                size: config.width,
                enabled: metrics.canScrollDown,
                onStep: ({required bool isRepeat}) => onScrollBy(_arrowStep(), animate: !isRepeat),
              ),
          ],
        ),
      ),
    );
  }
}

/// Interactive stepper button placed at the top or bottom of the scrollbar gutter.
class _ScrollbarArrowButton extends StatefulWidget {
  final bool isUp;
  final double size;
  final bool enabled;
  final void Function({required bool isRepeat}) onStep;

  const _ScrollbarArrowButton({
    super.key,
    required this.isUp,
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
            painter: _ScrollbarArrowPainter(isUp: widget.isUp, color: arrowColor),
          ),
        ),
      ),
    );
  }
}

/// Paints a crisp upward or downward triangle scaled proportionally to the arrow button size.
class _ScrollbarArrowPainter extends CustomPainter {
  final bool isUp;
  final Color color;

  const _ScrollbarArrowPainter({required this.isUp, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final double triWidth = (size.width * 0.50).clamp(4.0, 12.0);
    final double triHeight = (size.height * 0.28).clamp(2.5, 7.0);
    final double cx = size.width / 2;
    final double cy = size.height / 2;
    final double halfW = triWidth / 2;
    final double halfH = triHeight / 2;

    final Path path = Path();
    if (isUp) {
      path
        ..moveTo(cx, cy - halfH)
        ..lineTo(cx + halfW, cy + halfH)
        ..lineTo(cx - halfW, cy + halfH)
        ..close();
    } else {
      path
        ..moveTo(cx, cy + halfH)
        ..lineTo(cx + halfW, cy - halfH)
        ..lineTo(cx - halfW, cy - halfH)
        ..close();
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ScrollbarArrowPainter oldDelegate) {
    return oldDelegate.isUp != isUp || oldDelegate.color != color;
  }
}

/// Interactive scrollbar track that renders the drag handle and handles track clicks/drags.
class _ScrollbarTrack extends StatefulWidget {
  final AppScrollbarConfig config;
  final _ScrollMetricsSnapshot metrics;
  final void Function(double delta, {bool animate}) onScrollBy;
  final ValueChanged<double> onJumpToPixels;

  const _ScrollbarTrack({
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
  double _dragStartGlobalY = 0.0;
  double _dragStartPixels = 0.0;

  Timer? _pageDelayTimer;
  Timer? _pageRepeatTimer;
  double? _activeTrackTapY;
  double _lastTrackHeight = 0.0;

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
    _activeTrackTapY = null;
  }

  _ThumbGeometry _computeGeometry(double trackHeight) {
    final metrics = widget.metrics;
    if (!metrics.canScroll || trackHeight <= 0.0) {
      return _ThumbGeometry.hidden;
    }

    final double totalContent = metrics.viewportDimension + metrics.scrollableRange;
    final double rawThumbHeight = trackHeight * (metrics.viewportDimension / totalContent);
    final double minThumbHeight = math.min(trackHeight, math.max(24.0, widget.config.width * 1.5));
    final double thumbHeight = rawThumbHeight.clamp(minThumbHeight, trackHeight);
    final double availableTravel = math.max(0.0, trackHeight - thumbHeight);
    final double scrollFraction = ((metrics.pixels - metrics.minScrollExtent) / metrics.scrollableRange).clamp(0.0, 1.0);
    final double thumbTop = availableTravel * scrollFraction;

    return _ThumbGeometry(
      visible: true,
      top: thumbTop,
      height: thumbHeight,
      availableTravel: availableTravel,
    );
  }

  void _jumpTrackToLocalY(double localY, double trackHeight) {
    final geometry = _computeGeometry(trackHeight);
    if (!geometry.visible || geometry.availableTravel <= 0.0) return;

    final double targetTop = (localY - geometry.height / 2).clamp(0.0, geometry.availableTravel);
    final double fraction = targetTop / geometry.availableTravel;
    final double targetPixels = widget.metrics.minScrollExtent + fraction * widget.metrics.scrollableRange;
    widget.onJumpToPixels(targetPixels);
  }

  void _pageTrackToward(double localY, double trackHeight, {required bool isRepeat}) {
    final geometry = _computeGeometry(trackHeight);
    if (!geometry.visible) {
      _stopTrackRepeat();
      return;
    }

    final double pageDelta = math.max(24.0, widget.metrics.viewportDimension * 0.85);
    if (localY < geometry.top) {
      widget.onScrollBy(-pageDelta, animate: !isRepeat);
    } else if (localY > geometry.top + geometry.height) {
      widget.onScrollBy(pageDelta, animate: !isRepeat);
    } else {
      // Stop repeating once the thumb reaches the held cursor position.
      _stopTrackRepeat();
    }
  }

  void _handleTrackTapDown(TapDownDetails details, double trackHeight) {
    if (!widget.metrics.canScroll) return;
    _lastTrackHeight = trackHeight;
    final double localY = details.localPosition.dy;

    if (widget.config.trackClickBehavior == ScrollbarTrackClickBehavior.jump) {
      _jumpTrackToLocalY(localY, trackHeight);
      return;
    }

    _stopTrackRepeat();
    _activeTrackTapY = localY;
    _pageTrackToward(localY, trackHeight, isRepeat: false);
    _pageDelayTimer = Timer(_pageInitialDelay, () {
      _pageRepeatTimer = Timer.periodic(_pageRepeatInterval, (_) {
        if (!mounted || _activeTrackTapY == null) {
          _stopTrackRepeat();
          return;
        }
        _pageTrackToward(_activeTrackTapY!, _lastTrackHeight, isRepeat: true);
      });
    });
  }

  void _handleThumbDragStart(DragStartDetails details) {
    if (!widget.metrics.canScroll) return;
    _stopTrackRepeat();
    setState(() => _isThumbDragging = true);
    _dragStartGlobalY = details.globalPosition.dy;
    _dragStartPixels = widget.metrics.pixels;
  }

  void _handleThumbDragUpdate(DragUpdateDetails details, double trackHeight) {
    if (!_isThumbDragging || !widget.metrics.canScroll) return;
    final geometry = _computeGeometry(trackHeight);
    if (!geometry.visible || geometry.availableTravel <= 0.0) return;

    final double deltaY = details.globalPosition.dy - _dragStartGlobalY;
    final double deltaPixels = (deltaY / geometry.availableTravel) * widget.metrics.scrollableRange;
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
        final double trackHeight = constraints.maxHeight;
        final geometry = _computeGeometry(trackHeight);
        final bool isJumpMode = widget.config.trackClickBehavior == ScrollbarTrackClickBehavior.jump;

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: GestureDetector(
                key: AppScrollbar.trackKey,
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) => _handleTrackTapDown(details, trackHeight),
                onTapUp: (_) => _stopTrackRepeat(),
                onTapCancel: _stopTrackRepeat,
                // In jump mode, allow clicking and scrubbing continuously along the empty track.
                onVerticalDragStart: isJumpMode && widget.metrics.canScroll
                    ? (details) {
                        setState(() => _isThumbDragging = true);
                        _jumpTrackToLocalY(details.localPosition.dy, trackHeight);
                      }
                    : null,
                onVerticalDragUpdate: isJumpMode && widget.metrics.canScroll
                    ? (details) => _jumpTrackToLocalY(details.localPosition.dy, trackHeight)
                    : null,
                onVerticalDragEnd: isJumpMode ? (_) => _handleThumbDragEnd() : null,
                onVerticalDragCancel: isJumpMode ? _handleThumbDragEnd : null,
                child: const SizedBox.expand(),
              ),
            ),
            if (geometry.visible)
              Positioned(
                top: geometry.top,
                left: 0,
                right: 0,
                height: geometry.height,
                child: MouseRegion(
                  cursor: _isThumbDragging ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
                  onEnter: (_) => setState(() => _isThumbHovered = true),
                  onExit: (_) => setState(() => _isThumbHovered = false),
                  child: GestureDetector(
                    key: AppScrollbar.thumbKey,
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragStart: _handleThumbDragStart,
                    onVerticalDragUpdate: (details) => _handleThumbDragUpdate(details, trackHeight),
                    onVerticalDragEnd: (_) => _handleThumbDragEnd(),
                    onVerticalDragCancel: _handleThumbDragEnd,
                    child: _ScrollbarThumb(
                      style: widget.config.handleStyle,
                      gutterWidth: widget.config.width,
                      isHovered: _isThumbHovered,
                      isDragging: _isThumbDragging,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ThumbGeometry {
  static const hidden = _ThumbGeometry(visible: false, top: 0.0, height: 0.0, availableTravel: 0.0);

  final bool visible;
  final double top;
  final double height;
  final double availableTravel;

  const _ThumbGeometry({
    required this.visible,
    required this.top,
    required this.height,
    required this.availableTravel,
  });
}

/// Renders the visual drag handle according to the selected [ScrollbarHandleStyle].
class _ScrollbarThumb extends StatelessWidget {
  final ScrollbarHandleStyle style;
  final double gutterWidth;
  final bool isHovered;
  final bool isDragging;

  const _ScrollbarThumb({
    required this.style,
    required this.gutterWidth,
    required this.isHovered,
    required this.isDragging,
  });

  ShapeBorder _buildShape(double thumbWidth) {
    switch (style) {
      case ScrollbarHandleStyle.pill:
        return const StadiumBorder();
      case ScrollbarHandleStyle.rounded:
        return RoundedRectangleBorder(borderRadius: BorderRadius.circular((thumbWidth * 0.25).clamp(2.0, 4.0)));
      case ScrollbarHandleStyle.square:
        return const RoundedRectangleBorder(borderRadius: BorderRadius.zero);
      case ScrollbarHandleStyle.beveled:
        return BeveledRectangleBorder(borderRadius: BorderRadius.circular((thumbWidth * 0.35).clamp(2.0, 5.0)));
      case ScrollbarHandleStyle.classicGrip:
        return RoundedRectangleBorder(borderRadius: BorderRadius.circular((thumbWidth * 0.20).clamp(1.5, 3.0)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final double horizontalInset = gutterWidth >= 12.0 ? 2.0 : 1.0;
    final double thumbWidth = math.max(4.0, gutterWidth - horizontalInset * 2);

    final Color thumbColor;
    if (isDragging) {
      thumbColor = colorScheme.primary.withValues(alpha: 0.88);
    } else if (isHovered) {
      thumbColor = colorScheme.onSurface.withValues(alpha: isDark ? 0.54 : 0.46);
    } else {
      thumbColor = colorScheme.onSurface.withValues(alpha: isDark ? 0.34 : 0.28);
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalInset, vertical: 1.0),
      child: DecoratedBox(
        decoration: ShapeDecoration(color: thumbColor, shape: _buildShape(thumbWidth)),
        child: style == ScrollbarHandleStyle.classicGrip
            ? CustomPaint(
                painter: _ClassicGripPainter(color: colorScheme.surface.withValues(alpha: isDark ? 0.55 : 0.72)),
              )
            : const SizedBox.expand(),
      ),
    );
  }
}

/// Paints three subtle centered horizontal ridges for [ScrollbarHandleStyle.classicGrip].
class _ClassicGripPainter extends CustomPainter {
  final Color color;

  const _ClassicGripPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.height < 20.0 || size.width < 4.0) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    final double horizontalMargin = (size.width * 0.22).clamp(1.5, 4.0);
    final double left = horizontalMargin;
    final double right = size.width - horizontalMargin;
    if (right <= left) return;

    final double cy = size.height / 2;
    const double spacing = 3.0;
    canvas.drawLine(Offset(left, cy - spacing), Offset(right, cy - spacing), paint);
    canvas.drawLine(Offset(left, cy), Offset(right, cy), paint);
    canvas.drawLine(Offset(left, cy + spacing), Offset(right, cy + spacing), paint);
  }

  @override
  bool shouldRepaint(covariant _ClassicGripPainter oldDelegate) => oldDelegate.color != color;
}
