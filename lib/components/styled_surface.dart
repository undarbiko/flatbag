import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';

/// Evaluates a sorted list of color stops `(colors, stops)` at normalized position `t` in `[0, 1]`.
Color evaluateGradientStops(List<Color> colors, List<double> stops, double t) {
  if (colors.isEmpty) return Colors.transparent;
  if (colors.length == 1) return colors.first;
  final clampedT = t.clamp(0.0, 1.0);
  if (clampedT <= stops.first) return colors.first;
  if (clampedT >= stops.last) return colors.last;
  for (int i = 0; i < stops.length - 1; i++) {
    final s0 = stops[i];
    final s1 = stops[i + 1];
    if (clampedT >= s0 && clampedT <= s1) {
      final span = s1 - s0;
      final localT = span <= 0.0001 ? 0.0 : (clampedT - s0) / span;
      return Color.lerp(colors[i], colors[i + 1], localT) ?? colors[i];
    }
  }
  return colors.last;
}

/// Paints a horizontal multi-stop color transition using discrete vertical solid strips.
/// Avoids horizontal `LinearGradient` shaders which can clamp prematurely on Linux Impeller
/// under fractional display scaling.
class HorizontalGradientStripPainter extends CustomPainter {
  final Color startColor;
  final Color endColor;
  final List<Color>? colors;
  final List<double>? stops;
  final int strips;

  const HorizontalGradientStripPainter({
    required this.startColor,
    required this.endColor,
    this.colors,
    this.stops,
    this.strips = 64,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final resolvedColors = colors ?? [startColor, endColor];
    final resolvedStops = stops ?? const [0.0, 1.0];
    if (resolvedColors.length <= 1 ||
        (resolvedColors.length == 2 && resolvedColors.first == resolvedColors.last)) {
      canvas.drawRect(Offset.zero & size, Paint()..color = resolvedColors.first);
      return;
    }

    final count = math.max(strips, (size.width / 2.0).ceil()).clamp(8, 768);
    final step = size.width / count;
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    for (int i = 0; i < count; i++) {
      final t = count == 1 ? 0.0 : i / (count - 1);
      paint.color = evaluateGradientStops(resolvedColors, resolvedStops, t);
      final left = i * step;
      final right = i == count - 1 ? size.width : (i + 1) * step + 0.6;
      canvas.drawRect(Rect.fromLTRB(left, 0, right, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant HorizontalGradientStripPainter oldDelegate) {
    return oldDelegate.startColor != startColor ||
        oldDelegate.endColor != endColor ||
        oldDelegate.strips != strips ||
        oldDelegate.colors != colors ||
        oldDelegate.stops != stops;
  }
}

/// Renders a horizontal separator line (e.g. header bottom divider) with any [RegionBorderType].
class StyledSeparatorLine extends StatelessWidget {
  final Color color;
  final Color? highlightColor;
  final double thickness;
  final RegionBorderType type;

  const StyledSeparatorLine({
    super.key,
    required this.color,
    this.highlightColor,
    this.thickness = 1.0,
    this.type = RegionBorderType.solid,
  });

  @override
  Widget build(BuildContext context) {
    if (type == RegionBorderType.none || thickness <= 0.01) {
      return const SizedBox.shrink();
    }
    final height = type == RegionBorderType.doubleLine || type == RegionBorderType.etched
        ? math.max(thickness * 2.0 + 1.0, 3.0)
        : thickness;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SeparatorLinePainter(
          color: color,
          highlightColor: highlightColor ?? Colors.white.withValues(alpha: 0.65),
          thickness: thickness,
          type: type,
        ),
      ),
    );
  }
}

class _SeparatorLinePainter extends CustomPainter {
  final Color color;
  final Color highlightColor;
  final double thickness;
  final RegionBorderType type;

  const _SeparatorLinePainter({
    required this.color,
    required this.highlightColor,
    required this.thickness,
    required this.type,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..style = PaintingStyle.stroke;

    switch (type) {
      case RegionBorderType.none:
        return;
      case RegionBorderType.solid:
        final y = size.height / 2;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
        return;
      case RegionBorderType.dashed:
      case RegionBorderType.dotted:
        final y = size.height / 2;
        final dash = type == RegionBorderType.dotted ? math.max(1.5, thickness) : math.max(6.0, thickness * 4);
        final gap = type == RegionBorderType.dotted ? math.max(2.5, thickness * 1.6) : math.max(4.0, thickness * 2.5);
        double x = 0;
        while (x < size.width) {
          canvas.drawLine(Offset(x, y), Offset(math.min(size.width, x + dash), y), paint);
          x += dash + gap;
        }
        return;
      case RegionBorderType.doubleLine:
        canvas.drawLine(Offset(0, thickness / 2), Offset(size.width, thickness / 2), paint);
        canvas.drawLine(
          Offset(0, size.height - thickness / 2),
          Offset(size.width, size.height - thickness / 2),
          paint,
        );
        return;
      case RegionBorderType.bevelRaised:
        paint.color = highlightColor;
        canvas.drawLine(Offset(0, thickness / 2), Offset(size.width, thickness / 2), paint);
        paint.color = color;
        canvas.drawLine(
          Offset(0, size.height - thickness / 2),
          Offset(size.width, size.height - thickness / 2),
          paint,
        );
        return;
      case RegionBorderType.bevelSunken:
      case RegionBorderType.etched:
        paint.color = color;
        canvas.drawLine(Offset(0, thickness / 2), Offset(size.width, thickness / 2), paint);
        paint.color = highlightColor;
        canvas.drawLine(
          Offset(0, size.height - thickness / 2),
          Offset(size.width, size.height - thickness / 2),
          paint,
        );
        return;
    }
  }

  @override
  bool shouldRepaint(covariant _SeparatorLinePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.thickness != thickness ||
        oldDelegate.type != type;
  }
}

/// Reusable styled container that renders the active [AppStyleTheme]'s geometry,
/// multi-stop/pattern/glossy/glass surfaces, 4-side per-color/per-type borders,
/// surface opacity, directional shadows, 3D bevels, and dithering.
class StyledSurface extends StatelessWidget {
  final Widget child;
  final Color color;
  final Color? borderColor;
  final double? radius;
  final bool allowPill;
  final double? borderThicknessOverride;
  final AppStyleTheme? styleOverride;
  final AppCustomThemeColors? customColorsOverride;
  final RegionStyleSpec? regionStyle;
  final ResolvedRegionColors? regionColors;
  final StyleComponentShape? shapeOverride;
  final StyleBevelType? bevelOverride;
  final bool applyOpacity;
  final bool showShadow;
  final double shadowScale;
  final bool showGloss;
  final double glossScale;
  final bool showDithering;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final BoxConstraints? constraints;
  final AlignmentGeometry? alignment;

  const StyledSurface({
    super.key,
    required this.child,
    required this.color,
    this.borderColor,
    this.radius,
    this.allowPill = false,
    this.borderThicknessOverride,
    this.styleOverride,
    this.customColorsOverride,
    this.regionStyle,
    this.regionColors,
    this.shapeOverride,
    this.bevelOverride,
    this.applyOpacity = true,
    this.showShadow = true,
    this.shadowScale = 1.0,
    this.showGloss = true,
    this.glossScale = 1.0,
    this.showDithering = true,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.constraints,
    this.alignment,
  });

  @override
  Widget build(BuildContext context) {
    final style = styleOverride ?? AppStyleThemeData.of(context);
    final customColors = customColorsOverride ?? Theme.of(context).extension<AppCustomThemeColors>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final effectiveShapeKind = shapeOverride ??
        (regionStyle?.shapeOverrideName != null
            ? StyleComponentShape.fromName(regionStyle!.shapeOverrideName, fallback: style.componentShape)
            : style.componentShape);
    final effectiveStyle = effectiveShapeKind == style.componentShape
        ? style
        : style.copyWith(componentShape: effectiveShapeKind);

    final effectiveRadius = radius ?? regionStyle?.border.cornerRadius ?? style.cardCornerRadius;
    final resolvedRadius = effectiveStyle.resolveCornerRadius(effectiveRadius, allowStadium: allowPill);
    final outerClipShape = effectiveStyle.buildShapeBorder(
      radius: effectiveRadius,
      side: BorderSide.none,
      allowStadium: allowPill,
    );

    final resolvedOutline = borderColor ?? customColors?.outlineColor ?? Theme.of(context).colorScheme.outline;
    final BorderStyleSpec borderSpec = regionStyle?.border ??
        BorderStyleSpec(
          showTop: (borderThicknessOverride ?? style.borderThickness) > 0.01,
          showRight: (borderThicknessOverride ?? style.borderThickness) > 0.01,
          showBottom: (borderThicknessOverride ?? style.borderThickness) > 0.01,
          showLeft: (borderThicknessOverride ?? style.borderThickness) > 0.01,
          type: (borderThicknessOverride ?? style.borderThickness) <= 0.01
              ? RegionBorderType.none
              : RegionBorderType.solid,
          width: borderThicknessOverride ?? style.borderThickness,
          cornerRadius: effectiveRadius,
        );

    final double effectiveBorderWidth = borderThicknessOverride ?? borderSpec.width;
    final effectiveBorderSpec = borderSpec.copyWith(width: effectiveBorderWidth, cornerRadius: effectiveRadius);

    final SurfaceStyleSpec surfaceSpec = regionStyle?.surface ?? const SurfaceStyleSpec(type: SurfaceFillType.solid);

    final Color baseS1 = regionColors?.surface1 ?? color;
    final Color baseS2 = regionColors?.surface2 ?? baseS1;
    final Color baseS3 = regionColors?.surface3 ?? baseS2;
    final double opacityFactor = applyOpacity
        ? (surfaceSpec.type == SurfaceFillType.glass
            ? (style.surfaceOpacity * 0.84).clamp(0.45, 0.94)
            : style.surfaceOpacity)
        : 1.0;

    Color applyAlpha(Color c) => opacityFactor < 0.999
        ? c.withValues(alpha: (c.a * opacityFactor).clamp(0.0, 1.0))
        : c;

    final c1 = applyAlpha(baseS1);
    final c2 = applyAlpha(baseS2);
    final c3 = applyAlpha(baseS3);

    final bTop = borderColor ?? regionColors?.borderTop ?? resolvedOutline;
    final bRight = borderColor ?? regionColors?.borderRight ?? resolvedOutline;
    final bBottom = borderColor ?? regionColors?.borderBottom ?? resolvedOutline;
    final bLeft = borderColor ?? regionColors?.borderLeft ?? resolvedOutline;

    final bevelHighlight = customColors?.bevelHighlightColor ?? (isDark ? const Color(0xFF5A6270) : Colors.white);
    final bevelShadow = customColors?.bevelShadowColor ?? (isDark ? const Color(0xFF101318) : const Color(0xFF808080));

    final effectiveBevel = bevelOverride ??
        (effectiveBorderSpec.type == RegionBorderType.bevelRaised
            ? StyleBevelType.raised
            : effectiveBorderSpec.type == RegionBorderType.bevelSunken
            ? StyleBevelType.sunken
            : effectiveBorderSpec.type == RegionBorderType.etched
            ? StyleBevelType.etched
            : style.bevelStyle);

    Widget content = child;
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }
    if (alignment != null) {
      content = Align(alignment: alignment!, child: content);
    }

    final clippedBody = ClipPath(
      clipper: ShapeBorderClipper(shape: outerClipShape),
      child: CustomPaint(
        painter: _StyledSurfaceBackgroundPainter(
          surfaceSpec: surfaceSpec,
          color1: c1,
          color2: c2,
          color3: c3,
          isDark: isDark,
        ),
        foregroundPainter: _StyledSurfaceOverlayPainter(
          style: effectiveStyle,
          surfaceSpec: surfaceSpec,
          borderSpec: effectiveBorderSpec,
          borderTopColor: bTop,
          borderRightColor: bRight,
          borderBottomColor: bBottom,
          borderLeftColor: bLeft,
          resolvedRadius: resolvedRadius,
          allowPill: allowPill,
          bevelType: effectiveBevel,
          bevelHighlight: bevelHighlight,
          bevelShadow: bevelShadow,
          showGloss: showGloss,
          glossScale: glossScale,
          showDithering: showDithering,
        ),
        child: content,
      ),
    );

    final shadows = showShadow
        ? style.buildShadows(
            scale: shadowScale,
            highlightColor: bevelHighlight,
            shadowColor: bevelShadow,
          )
        : const <BoxShadow>[];
    return Container(
      width: width,
      height: height,
      constraints: constraints,
      margin: margin,
      decoration: shadows.isEmpty
          ? null
          : ShapeDecoration(
              shape: outerClipShape,
              shadows: shadows,
            ),
      child: clippedBody,
    );
  }
}

/// Convenience widget that renders a styled region box directly from [ThemeRegionId].
class StyledRegionBox extends StatelessWidget {
  final ThemeRegionId region;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final BoxConstraints? constraints;
  final AlignmentGeometry? alignment;
  final bool allowPill;
  final bool showShadow;
  final double shadowScale;
  final bool showGloss;
  final double glossScale;
  final bool showDithering;
  final AppStyleTheme? styleOverride;
  final AppCustomThemeColors? customColorsOverride;
  final ResolvedRegionColors? regionColorsOverride;
  final RegionStyleSpec? regionStyleOverride;

  const StyledRegionBox({
    super.key,
    required this.region,
    required this.child,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.constraints,
    this.alignment,
    this.allowPill = false,
    this.showShadow = false,
    this.shadowScale = 0.6,
    this.showGloss = true,
    this.glossScale = 0.65,
    this.showDithering = true,
    this.styleOverride,
    this.customColorsOverride,
    this.regionColorsOverride,
    this.regionStyleOverride,
  });

  @override
  Widget build(BuildContext context) {
    final style = styleOverride ?? AppStyleThemeData.of(context);
    final regionSpec = regionStyleOverride ?? style.resolveRegion(region);
    final colors = regionColorsOverride ??
        (customColorsOverride?.resolveRegion(region) ?? AppCustomThemeColors.resolveForContext(context, region));

    return StyledSurface(
      styleOverride: style,
      customColorsOverride: customColorsOverride,
      regionStyle: regionSpec,
      regionColors: colors,
      color: colors.surface1,
      radius: regionSpec.border.cornerRadius,
      allowPill: allowPill,
      showShadow: showShadow,
      shadowScale: shadowScale,
      showGloss: showGloss,
      glossScale: glossScale,
      showDithering: showDithering,
      padding: padding,
      margin: margin,
      width: width,
      height: height,
      constraints: constraints,
      alignment: alignment,
      child: child,
    );
  }
}

/// Resolved visual configuration for a list, grid, or icon view item in either
/// its unselected or selected state.
class ViewItemVisualSpec {
  final ThemeRegionId region;
  final AppStyleTheme style;
  final RegionStyleSpec regionStyle;
  final ResolvedRegionColors regionColors;
  final bool hasExplicitOverride;
  final bool useStyledSurface;
  final bool shouldDecorateIcon;
  final double resolvedRadius;
  final Color titleColor;
  final Color descColor;
  final Color metaColor;

  const ViewItemVisualSpec({
    required this.region,
    required this.style,
    required this.regionStyle,
    required this.regionColors,
    required this.hasExplicitOverride,
    required this.useStyledSurface,
    required this.shouldDecorateIcon,
    required this.resolvedRadius,
    required this.titleColor,
    required this.descColor,
    required this.metaColor,
  });

  static ViewItemVisualSpec resolve(
    BuildContext context, {
    required ThemeRegionId region,
    required bool isSelected,
    Color? installedTintOverride,
  }) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final style = AppStyleThemeData.of(context);
    final customColors = theme.extension<AppCustomThemeColors>();
    final regionSpec = style.resolveRegion(region);
    final colorOverride = customColors?.regionOverrides[region];
    final hasExplicitStyle = style.regionStyles.containsKey(region);
    final hasExplicitColor = colorOverride != null && !colorOverride.isEmpty;
    final hasExplicitOverride = hasExplicitStyle || hasExplicitColor;

    var colors = AppCustomThemeColors.resolveForContext(context, region);
    if (!isSelected && installedTintOverride != null && colorOverride?.surface1 == null) {
      colors = colors.copyWith(surface1: installedTintOverride);
    }
    if (region == ThemeRegionId.iconItem &&
        regionSpec.surface.type != SurfaceFillType.solid &&
        colors.surface1.a <= 0.001) {
      colors = colors.copyWith(surface1: colors.surface2);
    }

    final shapeKind = style.resolveRegionShape(region);
    final shapeStyle = shapeKind == style.componentShape ? style : style.copyWith(componentShape: shapeKind);
    final resolvedRadius = shapeStyle.resolveCornerRadius(regionSpec.border.cornerRadius);

    final bool shouldDecorateIcon = isSelected ||
        regionSpec.border.hasVisibleBorder ||
        regionSpec.surface.type != SurfaceFillType.solid ||
        colors.surface1.a > 0.001;

    final Color titleColor = colors.text;
    final Color metaColor = colors.subText;
    final Color descColor = colorOverride?.subText != null
        ? colors.subText
        : (isSelected ? colors.subText : (customColors?.itemDescriptionText ?? cs.onSurface));

    return ViewItemVisualSpec(
      region: region,
      style: style,
      regionStyle: regionSpec,
      regionColors: colors,
      hasExplicitOverride: hasExplicitOverride,
      useStyledSurface: !style.isDefault || hasExplicitOverride,
      shouldDecorateIcon: shouldDecorateIcon,
      resolvedRadius: resolvedRadius,
      titleColor: titleColor,
      descColor: descColor,
      metaColor: metaColor,
    );
  }
}

class _StyledSurfaceBackgroundPainter extends CustomPainter {
  final SurfaceStyleSpec surfaceSpec;
  final Color color1;
  final Color color2;
  final Color color3;
  final bool isDark;

  const _StyledSurfaceBackgroundPainter({
    required this.surfaceSpec,
    required this.color1,
    required this.color2,
    required this.color3,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final rect = Offset.zero & size;

    switch (surfaceSpec.type) {
      case SurfaceFillType.solid:
        canvas.drawRect(rect, Paint()..color = color1);
        return;

      case SurfaceFillType.linearGradient:
      case SurfaceFillType.glossy:
        _paintMultiStopLinear(canvas, size);
        if (surfaceSpec.type == SurfaceFillType.glossy) {
          _paintGlossyBand(canvas, size, 0.44);
        }
        return;

      case SurfaceFillType.radialGradient:
        final (:colors, :stops) = surfaceSpec.resolveStops(color1, color2, color3);
        final center = surfaceSpec.direction == SurfaceGradientDirection.radialTopLeft
            ? const Alignment(-0.7, -0.7)
            : Alignment.center;
        final paint = Paint()
          ..shader = RadialGradient(
            center: center,
            radius: 0.95,
            colors: colors,
            stops: stops,
          ).createShader(rect);
        canvas.drawRect(rect, paint);
        return;

      case SurfaceFillType.sweepGradient:
        final (:colors, :stops) = surfaceSpec.resolveStops(color1, color2, color3);
        final paint = Paint()
          ..shader = SweepGradient(
            colors: [...colors, colors.first],
            stops: [...stops.map((s) => s * 0.95), 1.0],
          ).createShader(rect);
        canvas.drawRect(rect, paint);
        return;

      case SurfaceFillType.glass:
        _paintMultiStopLinear(canvas, size);
        // Frosted diagonal glass highlight + subtle bottom bounce.
        final glassTop = Rect.fromLTWH(0, 0, size.width, size.height * 0.55);
        canvas.drawRect(
          glassTop,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(alpha: isDark ? 0.16 : 0.42),
                Colors.white.withValues(alpha: isDark ? 0.04 : 0.12),
                Colors.transparent,
              ],
            ).createShader(glassTop),
        );
        return;

      case SurfaceFillType.stripedPattern:
        canvas.drawRect(rect, Paint()..color = color1);
        final step = surfaceSpec.patternScale.clamp(3.0, 32.0);
        final stripeColor = (surfaceSpec.useColor2 ? color2 : (isDark ? Colors.white : Colors.black))
            .withValues(alpha: surfaceSpec.patternOpacity.clamp(0.02, 0.85));
        final paint = Paint()
          ..color = stripeColor
          ..strokeWidth = (step * 0.35).clamp(1.0, 8.0);
        for (double x = -size.height; x < size.width + size.height; x += step) {
          canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), paint);
        }
        return;

      case SurfaceFillType.dotsPattern:
        canvas.drawRect(rect, Paint()..color = color1);
        final step = surfaceSpec.patternScale.clamp(4.0, 32.0);
        final dotColor = (surfaceSpec.useColor2 ? color2 : (isDark ? Colors.white : Colors.black))
            .withValues(alpha: surfaceSpec.patternOpacity.clamp(0.04, 0.85));
        final radius = (step * 0.18).clamp(0.8, 4.0);
        final paint = Paint()..color = dotColor;
        const maxPerAxis = 90;
        final dx = math.max(step, size.width / maxPerAxis);
        final dy = math.max(step, size.height / maxPerAxis);
        int row = 0;
        for (double y = dy / 2; y < size.height; y += dy) {
          final offset = (row.isOdd ? dx / 2 : 0.0);
          for (double x = offset; x < size.width; x += dx) {
            canvas.drawCircle(Offset(x, y), radius, paint);
          }
          row++;
        }
        return;

      case SurfaceFillType.gridPattern:
        canvas.drawRect(rect, Paint()..color = color1);
        final step = surfaceSpec.patternScale.clamp(4.0, 32.0);
        final lineColor = (surfaceSpec.useColor2 ? color2 : (isDark ? Colors.white : Colors.black))
            .withValues(alpha: surfaceSpec.patternOpacity.clamp(0.04, 0.85));
        final paint = Paint()
          ..color = lineColor
          ..strokeWidth = 0.8;
        for (double x = step; x < size.width; x += step) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
        }
        for (double y = step; y < size.height; y += step) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
        }
        return;

      case SurfaceFillType.brushedMetal:
        _paintMultiStopLinear(canvas, size);
        final step = (surfaceSpec.patternScale * 0.4).clamp(2.0, 6.0);
        final alpha = (surfaceSpec.patternOpacity * 0.65).clamp(0.03, 0.25);
        final lightLine = Paint()
          ..color = Colors.white.withValues(alpha: alpha)
          ..strokeWidth = 0.7;
        final darkLine = Paint()
          ..color = Colors.black.withValues(alpha: alpha * 0.8)
          ..strokeWidth = 0.7;
        int i = 0;
        for (double y = 1.0; y < size.height; y += step) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), i.isEven ? lightLine : darkLine);
          i++;
        }
        return;

      case SurfaceFillType.grainTexture:
        _paintMultiStopLinear(canvas, size);
        final cell = (surfaceSpec.patternScale * 0.65).clamp(3.0, 14.0);
        final alpha = (surfaceSpec.patternOpacity * 0.72).clamp(0.03, 0.28);
        final lightDots = <Offset>[];
        final darkDots = <Offset>[];
        final lightPores = Paint()
          ..color = Colors.white.withValues(alpha: alpha * 0.75)
          ..style = PaintingStyle.fill;
        final darkPores = Paint()
          ..color = Colors.black.withValues(alpha: alpha)
          ..style = PaintingStyle.fill;
        const maxCells = 110;
        final dx = math.max(cell, size.width / maxCells);
        final dy = math.max(cell, size.height / maxCells);
        final dotRadius = (dx * 0.24).clamp(0.7, 2.2);
        int row = 0;
        for (double y = 0.0; y < size.height; y += dy) {
          int col = 0;
          for (double x = 0.0; x < size.width; x += dx) {
            // Deterministic spatial hash for organic leather/ceramic pebble grain.
            int h = (row * 73856093) ^ (col * 19349663);
            h = ((h >> 13) ^ h) * 1274126177;
            h = h ^ (h >> 16);
            final bucket = h & 7;
            final ox = x + (((h >> 3) & 3) * 0.22) * dx;
            final oy = y + (((h >> 5) & 3) * 0.22) * dy;
            if (bucket == 0 || bucket == 1) {
              darkDots.add(Offset(ox, oy));
            } else if (bucket == 2) {
              lightDots.add(Offset(ox, oy));
            }
            col++;
          }
          row++;
        }
        for (final pt in darkDots) {
          canvas.drawCircle(pt, dotRadius, darkPores);
        }
        for (final pt in lightDots) {
          canvas.drawCircle(pt, dotRadius * 0.85, lightPores);
        }
        return;
    }
  }

  void _paintMultiStopLinear(Canvas canvas, Size size) {
    final (:colors, :stops) = surfaceSpec.resolveStops(color1, color2, color3);
    if (colors.length <= 1 || (colors.length == 2 && colors[0] == colors[1])) {
      canvas.drawRect(Offset.zero & size, Paint()..color = colors.first);
      return;
    }

    // Use discrete vertical solid strips for horizontal gradients so Linux Impeller
    // fractional display scaling never clamps the right side of the gradient.
    if (surfaceSpec.direction == SurfaceGradientDirection.leftToRight) {
      HorizontalGradientStripPainter(
        startColor: colors.first,
        endColor: colors.last,
        colors: colors,
        stops: stops,
        strips: 64,
      ).paint(canvas, size);
      return;
    }

    // Use discrete diagonal strips for diagonal gradients on wide surfaces for the same reason.
    if (surfaceSpec.direction == SurfaceGradientDirection.topLeftToBottomRight ||
        surfaceSpec.direction == SurfaceGradientDirection.topRightToBottomLeft) {
      final isRightToLeft = surfaceSpec.direction == SurfaceGradientDirection.topRightToBottomLeft;
      final diag = size.width + size.height;
      final steps = (diag / 2.5).ceil().clamp(64, 512);
      final band = diag / steps;
      final paint = Paint()
        ..style = PaintingStyle.fill
        ..isAntiAlias = false;
      for (int i = 0; i < steps; i++) {
        final t = i / (steps - 1);
        paint.color = evaluateGradientStops(colors, stops, t);
        final d0 = i * band;
        final d1 = (i + 1) * band + 1.0;
        final path = Path();
        if (!isRightToLeft) {
          path
            ..moveTo(d0, 0)
            ..lineTo(d1, 0)
            ..lineTo(d1 - size.height, size.height)
            ..lineTo(d0 - size.height, size.height)
            ..close();
        } else {
          final x0 = size.width - d0;
          final x1 = size.width - d1;
          path
            ..moveTo(x0, 0)
            ..lineTo(x1, 0)
            ..lineTo(x1 + size.height, size.height)
            ..lineTo(x0 + size.height, size.height)
            ..close();
        }
        canvas.drawPath(path, paint);
      }
      return;
    }

    // Vertical gradient (topToBottom / fallback) is immune to horizontal DPR clamping.
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
          stops: stops,
        ).createShader(rect),
    );
  }

  void _paintGlossyBand(Canvas canvas, Size size, double strength) {
    final topH = size.height * 0.50;
    final topRect = Rect.fromLTWH(0, 0, size.width, topH);
    canvas.drawRect(
      topRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: strength),
            Colors.white.withValues(alpha: strength * 0.28),
            Colors.white.withValues(alpha: 0.04),
          ],
        ).createShader(topRect),
    );
    final bottomRect = Rect.fromLTWH(0, topH, size.width, size.height - topH);
    canvas.drawRect(
      bottomRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: strength * 0.14),
            Colors.white.withValues(alpha: strength * 0.18),
          ],
        ).createShader(bottomRect),
    );
  }

  @override
  bool shouldRepaint(covariant _StyledSurfaceBackgroundPainter oldDelegate) {
    return oldDelegate.surfaceSpec != surfaceSpec ||
        oldDelegate.color1 != color1 ||
        oldDelegate.color2 != color2 ||
        oldDelegate.color3 != color3 ||
        oldDelegate.isDark != isDark;
  }
}

class _StyledSurfaceOverlayPainter extends CustomPainter {
  final AppStyleTheme style;
  final SurfaceStyleSpec surfaceSpec;
  final BorderStyleSpec borderSpec;
  final Color borderTopColor;
  final Color borderRightColor;
  final Color borderBottomColor;
  final Color borderLeftColor;
  final double resolvedRadius;
  final bool allowPill;
  final StyleBevelType bevelType;
  final Color bevelHighlight;
  final Color bevelShadow;
  final bool showGloss;
  final double glossScale;
  final bool showDithering;

  const _StyledSurfaceOverlayPainter({
    required this.style,
    required this.surfaceSpec,
    required this.borderSpec,
    required this.borderTopColor,
    required this.borderRightColor,
    required this.borderBottomColor,
    required this.borderLeftColor,
    required this.resolvedRadius,
    required this.allowPill,
    required this.bevelType,
    required this.bevelHighlight,
    required this.bevelShadow,
    required this.showGloss,
    required this.glossScale,
    required this.showDithering,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 1 || size.height <= 1) return;

    if (showDithering && style.dithering > 0.01) {
      _paintDithering(canvas, size, style.dithering);
    }

    if (showGloss && style.glossiness > 0.01 && surfaceSpec.type != SurfaceFillType.glossy) {
      _paintGloss(canvas, size, (style.glossiness * glossScale).clamp(0.0, 1.0), style.lightDirection);
    }

    final bool borderIsBevel = borderSpec.type == RegionBorderType.bevelRaised ||
        borderSpec.type == RegionBorderType.bevelSunken ||
        borderSpec.type == RegionBorderType.etched;

    if (borderSpec.hasVisibleBorder && !borderIsBevel) {
      _paintPerSideBorder(canvas, size);
    }

    final double inset = borderSpec.hasVisibleBorder && !borderIsBevel ? borderSpec.width.clamp(0.0, 6.0) : 0.0;
    if (style.neumorphicDualShadows && bevelType == StyleBevelType.sunken) {
      _paintSoftInnerShadow(canvas, size, inset: inset);
    } else if (bevelType != StyleBevelType.none && (style.bevelDepth > 0.01 || borderIsBevel)) {
      final effectiveDepth = borderIsBevel ? math.max(borderSpec.width, style.bevelDepth.clamp(1.0, 4.0)) : style.bevelDepth;
      _paintBevel(canvas, size, inset: inset, depthOverride: effectiveDepth);
    }
  }

  /// Paints a soft blurred recessed inner shadow along the inner contour for
  /// sunken wells and input fields in Neumorphic / Ceramic Skeuomorphic modes.
  void _paintSoftInnerShadow(Canvas canvas, Size size, {required double inset}) {
    final rect = Rect.fromLTRB(
      inset,
      inset,
      math.max(inset + 1, size.width - inset),
      math.max(inset + 1, size.height - inset),
    );
    if (rect.width <= 4 || rect.height <= 4) return;
    final outerPath = _buildInsetContourPath(rect, inset);
    final blur = (style.shadowBlur * 0.40).clamp(2.0, 6.5);
    final offset = (style.shadowAmount * 4.5).clamp(1.2, 3.8);
    final deepShadow = Color.lerp(bevelShadow, Colors.black, 0.28) ?? bevelShadow;

    canvas.save();
    canvas.clipPath(outerPath);
    // Top-left recessed dark shadow.
    canvas.drawPath(
      outerPath.shift(Offset(offset, offset)),
      Paint()
        ..color = deepShadow.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = blur * 1.45
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
    );
    // Bottom-right inner bounce highlight.
    canvas.drawPath(
      outerPath.shift(Offset(-offset, -offset)),
      Paint()
        ..color = bevelHighlight.withValues(alpha: 0.88)
        ..style = PaintingStyle.stroke
        ..strokeWidth = blur * 1.25
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur * 0.8),
    );
    canvas.restore();
    // Crisp top-left / outer hairline rim around the recessed well.
    canvas.drawPath(
      outerPath,
      Paint()
        ..color = deepShadow.withValues(alpha: 0.52)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );
  }

  void _paintDithering(Canvas canvas, Size size, double intensity) {
    final clamped = intensity.clamp(0.0, 1.0);
    final step = size.width * size.height > 180000 ? 6.0 : 4.0;
    final lightAlpha = (clamped * 0.14).clamp(0.0, 0.18);
    final darkAlpha = (clamped * 0.16).clamp(0.0, 0.22);

    final lightPoints = <Offset>[];
    final darkPoints = <Offset>[];
    const maxCellsPerAxis = 120;
    final dx = math.max(step, size.width / maxCellsPerAxis);
    final dy = math.max(step, size.height / maxCellsPerAxis);

    int row = 0;
    for (double y = 1.0; y < size.height - 1.0; y += dy) {
      int col = 0;
      for (double x = 1.0; x < size.width - 1.0; x += dx) {
        final bayer = ((row & 1) << 1) | (col & 1);
        if (bayer == 0) {
          lightPoints.add(Offset(x, y));
        } else if (bayer == 3) {
          darkPoints.add(Offset(x, y));
        }
        col++;
      }
      row++;
    }

    if (lightPoints.isNotEmpty) {
      canvas.drawPoints(
        PointMode.points,
        lightPoints,
        Paint()
          ..color = Colors.white.withValues(alpha: lightAlpha)
          ..strokeWidth = 1.0,
      );
    }
    if (darkPoints.isNotEmpty) {
      canvas.drawPoints(
        PointMode.points,
        darkPoints,
        Paint()
          ..color = Colors.black.withValues(alpha: darkAlpha)
          ..strokeWidth = 1.0,
      );
    }
  }

  void _paintGloss(Canvas canvas, Size size, double gloss, StyleLightDirection dir) {
    if (dir == StyleLightDirection.left) {
      final bandWidth = size.width * 0.48;
      const strips = 16;
      final stripW = bandWidth / strips;
      final paint = Paint()..style = PaintingStyle.fill;
      for (int i = 0; i < strips; i++) {
        final t = 1.0 - (i / strips);
        paint.color = Colors.white.withValues(alpha: gloss * 0.34 * t * t);
        canvas.drawRect(Rect.fromLTWH(i * stripW, 0, stripW + 0.5, size.height), paint);
      }
      return;
    }

    if (dir == StyleLightDirection.bottom) {
      final bandRect = Rect.fromLTWH(0, size.height * 0.50, size.width, size.height * 0.50);
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.white.withValues(alpha: gloss * 0.42),
            Colors.white.withValues(alpha: gloss * 0.08),
            Colors.transparent,
          ],
        ).createShader(bandRect);
      canvas.drawRect(bandRect, paint);
      return;
    }

    final topHeight = size.height * 0.52;
    final topRect = Rect.fromLTWH(0, 0, size.width, topHeight);
    final topPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: gloss * 0.52),
          Colors.white.withValues(alpha: gloss * 0.16),
          Colors.white.withValues(alpha: gloss * 0.02),
        ],
      ).createShader(topRect);
    canvas.drawRect(topRect, topPaint);

    if (gloss >= 0.45) {
      final lowerRect = Rect.fromLTWH(0, topHeight, size.width, size.height - topHeight);
      final lowerPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: (gloss - 0.35) * 0.10),
            Colors.white.withValues(alpha: (gloss - 0.35) * 0.12),
          ],
        ).createShader(lowerRect);
      canvas.drawRect(lowerRect, lowerPaint);
    }
  }

  /// Paints per-side borders (supporting independent visibility, 4 distinct side colors,
  /// solid/dashed/dotted/doubleLine types, and rounded/beveled/pill corners).
  void _paintPerSideBorder(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = borderSpec.width.clamp(0.5, 6.0);
    final half = stroke / 2.0;
    final outerRect = Rect.fromLTRB(half, half, math.max(half + 1, w - half), math.max(half + 1, h - half));

    final bool allFourSame = borderSpec.showTop &&
        borderSpec.showRight &&
        borderSpec.showBottom &&
        borderSpec.showLeft &&
        borderTopColor == borderRightColor &&
        borderTopColor == borderBottomColor &&
        borderTopColor == borderLeftColor;

    void strokePathWithType(Path path, Color color, double lineWidth) {
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = lineWidth
        ..strokeJoin = StrokeJoin.round;

      if (borderSpec.type == RegionBorderType.dashed || borderSpec.type == RegionBorderType.dotted) {
        final dash = borderSpec.type == RegionBorderType.dotted ? math.max(1.5, lineWidth) : math.max(6.0, lineWidth * 4);
        final gap = borderSpec.type == RegionBorderType.dotted ? math.max(2.5, lineWidth * 1.6) : math.max(4.0, lineWidth * 2.5);
        for (final metric in path.computeMetrics()) {
          double dist = 0.0;
          while (dist < metric.length) {
            final end = math.min(dist + dash, metric.length);
            canvas.drawPath(metric.extractPath(dist, end), paint);
            dist += dash + gap;
          }
        }
      } else {
        canvas.drawPath(path, paint);
      }
    }

    void drawSingleContour(Rect r, double shrink, double lineWidth) {
      final contourPath = _buildInsetContourPath(r, shrink);
      if (allFourSame) {
        strokePathWithType(contourPath, borderTopColor, lineWidth);
        return;
      }

      // Split into 4 corner-mitered trapezoids so each side obeys its own visibility and color.
      final miter = math.min(w, h) / 2.0;
      if (borderSpec.showTop) {
        final clip = Path()
          ..moveTo(0, 0)
          ..lineTo(w, 0)
          ..lineTo(w - miter, miter)
          ..lineTo(miter, miter)
          ..close();
        canvas.save();
        canvas.clipPath(clip);
        strokePathWithType(contourPath, borderTopColor, lineWidth);
        canvas.restore();
      }
      if (borderSpec.showRight) {
        final clip = Path()
          ..moveTo(w, 0)
          ..lineTo(w, h)
          ..lineTo(w - miter, h - miter)
          ..lineTo(w - miter, miter)
          ..close();
        canvas.save();
        canvas.clipPath(clip);
        strokePathWithType(contourPath, borderRightColor, lineWidth);
        canvas.restore();
      }
      if (borderSpec.showBottom) {
        final clip = Path()
          ..moveTo(0, h)
          ..lineTo(miter, h - miter)
          ..lineTo(w - miter, h - miter)
          ..lineTo(w, h)
          ..close();
        canvas.save();
        canvas.clipPath(clip);
        strokePathWithType(contourPath, borderBottomColor, lineWidth);
        canvas.restore();
      }
      if (borderSpec.showLeft) {
        final clip = Path()
          ..moveTo(0, 0)
          ..lineTo(miter, miter)
          ..lineTo(miter, h - miter)
          ..lineTo(0, h)
          ..close();
        canvas.save();
        canvas.clipPath(clip);
        strokePathWithType(contourPath, borderLeftColor, lineWidth);
        canvas.restore();
      }
    }

    if (borderSpec.type == RegionBorderType.doubleLine) {
      final lineW = math.max(0.8, stroke * 0.45);
      final outerR = Rect.fromLTRB(
        lineW / 2,
        lineW / 2,
        math.max(lineW + 1, w - lineW / 2),
        math.max(lineW + 1, h - lineW / 2),
      );
      drawSingleContour(outerR, lineW / 2, lineW);
      final gap = math.max(1.5, stroke * 0.65);
      final innerR = outerR.deflate(lineW + gap);
      if (innerR.width > 2 && innerR.height > 2) {
        drawSingleContour(innerR, lineW * 1.5 + gap, lineW);
      }
      return;
    }

    drawSingleContour(outerRect, half, stroke);
  }

  void _paintBevel(Canvas canvas, Size size, {required double inset, required double depthOverride}) {
    final rect = Rect.fromLTRB(
      inset,
      inset,
      math.max(inset + 1, size.width - inset),
      math.max(inset + 1, size.height - inset),
    );
    if (rect.width <= 2 || rect.height <= 2) return;
    final depth = depthOverride.clamp(0.5, 4.0);

    bool lightOnTop = true;
    bool lightOnLeft = true;
    switch (style.lightDirection) {
      case StyleLightDirection.topLeft:
      case StyleLightDirection.top:
      case StyleLightDirection.left:
        lightOnTop = true;
        lightOnLeft = true;
        break;
      case StyleLightDirection.topRight:
        lightOnTop = true;
        lightOnLeft = false;
        break;
      case StyleLightDirection.bottom:
        lightOnTop = false;
        lightOnLeft = false;
        break;
    }

    if (bevelType == StyleBevelType.sunken) {
      lightOnTop = !lightOnTop;
      lightOnLeft = !lightOnLeft;
    }

    final double alpha = bevelType == StyleBevelType.soft ? 0.52 : 0.92;
    final hi = bevelHighlight.withValues(alpha: alpha);
    final lo = bevelShadow.withValues(alpha: alpha);

    if (bevelType == StyleBevelType.etched) {
      final stroke = (depth * 0.7).clamp(0.75, 2.0);
      _drawContourBevel(
        canvas: canvas,
        size: size,
        rect: rect,
        insetFromOuter: inset,
        stroke: stroke,
        lightColor: lo,
        shadowColor: hi,
        lightOnTop: true,
        lightOnLeft: true,
      );
      final inner = rect.deflate(stroke);
      if (inner.width > 3 && inner.height > 3) {
        _drawContourBevel(
          canvas: canvas,
          size: size,
          rect: inner,
          insetFromOuter: inset + stroke,
          stroke: stroke,
          lightColor: hi,
          shadowColor: lo,
          lightOnTop: true,
          lightOnLeft: true,
        );
      }
      return;
    }

    final primaryStroke = (depth >= 1.75 ? depth * 0.55 : depth).clamp(0.75, 2.5);
    _drawContourBevel(
      canvas: canvas,
      size: size,
      rect: rect,
      insetFromOuter: inset,
      stroke: primaryStroke,
      lightColor: hi,
      shadowColor: lo,
      lightOnTop: lightOnTop,
      lightOnLeft: lightOnLeft,
    );

    if (depth >= 1.75 && bevelType != StyleBevelType.soft) {
      final inner = rect.deflate(primaryStroke);
      if (inner.width > 4 && inner.height > 4) {
        final innerStroke = (depth * 0.45).clamp(0.75, 1.5);
        _drawContourBevel(
          canvas: canvas,
          size: size,
          rect: inner,
          insetFromOuter: inset + primaryStroke,
          stroke: innerStroke,
          lightColor: hi.withValues(alpha: 0.45),
          shadowColor: lo.withValues(alpha: 0.65),
          lightOnTop: lightOnTop,
          lightOnLeft: lightOnLeft,
        );
      }
    }
  }

  /// Builds a concentric shape path inset by [shrink] from the outer surface boundary.
  Path _buildInsetContourPath(Rect strokeRect, double shrink) {
    final bool isPillCapsule = style.componentShape == StyleComponentShape.pill && allowPill;
    if (isPillCapsule) {
      final r = math.min(strokeRect.width, strokeRect.height) / 2.0;
      return Path()..addRRect(RRect.fromRectAndRadius(strokeRect, Radius.circular(r)));
    }

    final radius = math.max(0.0, resolvedRadius - shrink);
    switch (style.componentShape) {
      case StyleComponentShape.rectangle:
        return Path()..addRect(strokeRect);
      case StyleComponentShape.rounded:
      case StyleComponentShape.pill:
        if (radius <= 0.01) {
          return Path()..addRect(strokeRect);
        }
        return Path()..addRRect(RRect.fromRectAndRadius(strokeRect, Radius.circular(radius)));
      case StyleComponentShape.beveled:
        return BeveledRectangleBorder(borderRadius: BorderRadius.circular(radius)).getOuterPath(strokeRect);
    }
  }

  void _drawContourBevel({
    required Canvas canvas,
    required Size size,
    required Rect rect,
    required double insetFromOuter,
    required double stroke,
    required Color lightColor,
    required Color shadowColor,
    required bool lightOnTop,
    required bool lightOnLeft,
  }) {
    final half = stroke / 2.0;
    final strokeRect = rect.deflate(half);
    if (strokeRect.width <= 1 || strokeRect.height <= 1) return;

    final contourPath = _buildInsetContourPath(strokeRect, insetFromOuter + half);
    final w = size.width;
    final h = size.height;
    final miter = math.min(w, h) / 2.0;

    final Path primaryClip;
    final Path secondaryClip;
    if (lightOnTop == lightOnLeft) {
      primaryClip = Path()
        ..moveTo(0, 0)
        ..lineTo(w, 0)
        ..lineTo(w - miter, miter)
        ..lineTo(miter, h - miter)
        ..lineTo(0, h)
        ..close();
      secondaryClip = Path()
        ..moveTo(w, 0)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..lineTo(miter, h - miter)
        ..lineTo(w - miter, miter)
        ..close();
    } else {
      primaryClip = Path()
        ..moveTo(0, 0)
        ..lineTo(w, 0)
        ..lineTo(w, h)
        ..lineTo(w - miter, h - miter)
        ..lineTo(miter, miter)
        ..close();
      secondaryClip = Path()
        ..moveTo(0, 0)
        ..lineTo(miter, miter)
        ..lineTo(w - miter, h - miter)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
    }

    final Color firstColor = lightOnTop ? lightColor : shadowColor;
    final Color secondColor = lightOnTop ? shadowColor : lightColor;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.clipPath(primaryClip);
    paint.color = firstColor;
    canvas.drawPath(contourPath, paint);
    canvas.restore();

    canvas.save();
    canvas.clipPath(secondaryClip);
    paint.color = secondColor;
    canvas.drawPath(contourPath, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StyledSurfaceOverlayPainter oldDelegate) {
    return oldDelegate.style != style ||
        oldDelegate.surfaceSpec != surfaceSpec ||
        oldDelegate.borderSpec != borderSpec ||
        oldDelegate.borderTopColor != borderTopColor ||
        oldDelegate.borderRightColor != borderRightColor ||
        oldDelegate.borderBottomColor != borderBottomColor ||
        oldDelegate.borderLeftColor != borderLeftColor ||
        oldDelegate.resolvedRadius != resolvedRadius ||
        oldDelegate.allowPill != allowPill ||
        oldDelegate.bevelType != bevelType ||
        oldDelegate.bevelHighlight != bevelHighlight ||
        oldDelegate.bevelShadow != bevelShadow ||
        oldDelegate.showGloss != showGloss ||
        oldDelegate.glossScale != glossScale ||
        oldDelegate.showDithering != showDithering;
  }
}
