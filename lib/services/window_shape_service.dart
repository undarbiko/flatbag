import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridges Flutter layout to the native Linux GTK3 runner (`my_application.cc`)
/// to query compositor RGBA support and configure click-through `input_shape`
/// regions (such as BeOS title-bar tab cutouts).
class WindowShapeService {
  static const MethodChannel _channel = MethodChannel('io.github.undarbiko.flatbag/window_shape');

  static bool? _cachedComposited;
  static String? _lastAppliedSignature;
  static double? _lastAppliedCornerRadius;

  /// Returns `true` when running on a composited Linux desktop capable of
  /// rendering transparent window cutouts without black artifacts.
  static Future<bool> isComposited() async {
    if (_cachedComposited != null) return _cachedComposited!;
    if (kIsWeb || !Platform.isLinux) {
      _cachedComposited = false;
      return false;
    }
    try {
      final result = await _channel.invokeMethod<bool>('isComposited');
      _cachedComposited = result ?? false;
      return _cachedComposited!;
    } catch (_) {
      _cachedComposited = false;
      return false;
    }
  }

  /// Computes the L-shaped hit-test rectangles for a BeOS window:
  /// the title tab on top-left plus the full main window body below it.
  static List<Rect> buildBeosCutoutRects({
    required Size windowSize,
    required double tabWidth,
    required double tabHeight,
  }) {
    if (windowSize.width <= 0 || windowSize.height <= 0) return const [];
    final clampedTabW = tabWidth.clamp(120.0, windowSize.width);
    final clampedTabH = tabHeight.clamp(24.0, windowSize.height);
    if (clampedTabW >= windowSize.width - 1.0) {
      return const [];
    }
    return [
      Rect.fromLTWH(0, 0, clampedTabW, clampedTabH),
      Rect.fromLTWH(0, clampedTabH, windowSize.width, (windowSize.height - clampedTabH).clamp(0.0, windowSize.height)),
    ];
  }

  /// Applies a list of interactive hit-test & visual shape rectangles to the native GTK window.
  /// Passing an empty list resets the window shape to its full rectangle.
  /// When [sourceSize] is provided, the native runner translates and scales the rectangles
  /// into `FlView`'s exact offset and allocation inside `GtkWindow` (accounting for GTK CSD
  /// margins and fractional display scaling).
  static Future<void> setInteractiveRects(List<Rect> rects, {Size? sourceSize}) async {
    if (kIsWeb || !Platform.isLinux) return;
    final srcPart = sourceSize != null ? '@${sourceSize.width.round()}x${sourceSize.height.round()}' : '';
    final signature =
        '${rects.map((r) => '${r.left.round()},${r.top.round()},${r.width.round()},${r.height.round()}').join(';')}$srcPart';
    if (signature == _lastAppliedSignature) return;
    _lastAppliedSignature = signature;

    try {
      await _channel.invokeMethod<void>('setShapeRects', {
        if (sourceSize != null) 'sourceWidth': sourceSize.width,
        if (sourceSize != null) 'sourceHeight': sourceSize.height,
        'rects': [
          for (final r in rects)
            {
              'x': r.left,
              'y': r.top,
              'w': r.width,
              'h': r.height,
            },
        ],
      });
    } catch (_) {}
  }

  /// Resets the native input shape to the full rectangular window.
  static Future<void> resetShape() => setInteractiveRects(const []);

  /// Synchronizes the native GTK3 CSD window corner radius across all four corners
  /// (including the bottom corners, which standard GTK themes leave square) so
  /// rounded styles do not show square CSD corners behind Flutter's rounded clip.
  static Future<void> setCornerRadius(double radius) async {
    if (kIsWeb || !Platform.isLinux) return;
    final normalized = (radius.clamp(0.0, 40.0) * 10).round() / 10.0;
    if (_lastAppliedCornerRadius == normalized) return;
    _lastAppliedCornerRadius = normalized;

    try {
      await _channel.invokeMethod<void>('setCornerRadius', {'radius': normalized});
    } catch (_) {}
  }

  /// Clears cached state (for unit tests).
  @visibleForTesting
  static void resetTestCache({bool? composited}) {
    _cachedComposited = composited;
    _lastAppliedSignature = null;
    _lastAppliedCornerRadius = null;
  }
}
