import 'package:flutter/material.dart';
import '../components/styled_surface.dart';
import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';

/// A standardized button component used across various action panels in the application.
class CustomActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color? textColor;
  final VoidCallback? onPressed;

  const CustomActionButton({super.key, required this.icon, required this.label, required this.color, this.textColor, this.onPressed});

  @override
  State<CustomActionButton> createState() => _CustomActionButtonState();
}

class _CustomActionButtonState extends State<CustomActionButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final customColors = Theme.of(context).extension<AppCustomThemeColors>();
    final style = AppStyleThemeData.of(context);
    final effectiveForeground = widget.textColor ??
        (customColors != null
            ? (widget.color.computeLuminance() > 0.5 ? Colors.black : Colors.white)
            : Colors.black);

    if (style.isDefault) {
      return ElevatedButton.icon(
        icon: Icon(widget.icon, size: 20),
        label: Text(widget.label),
        style: ButtonStyle(
          elevation: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return 0.0;
            return 3.0;
          }),
          shadowColor: WidgetStateProperty.all(Colors.black),
          surfaceTintColor: WidgetStateProperty.all(Colors.transparent),
          side: WidgetStateProperty.resolveWith((states) {
            if (customColors != null) {
              final borderColor = states.contains(WidgetState.disabled)
                  ? customColors.outlineColor.withValues(alpha: 0.45)
                  : customColors.outlineColor;
              return BorderSide(color: borderColor, width: 1.0);
            }
            if (states.contains(WidgetState.disabled)) {
              return BorderSide(color: Colors.grey[400]!, width: 1.0);
            }
            return const BorderSide(color: Colors.black45, width: 1.0);
          }),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              if (customColors != null) return customColors.buttonNormal.withValues(alpha: 0.45);
              return Theme.of(context).brightness == Brightness.dark ? Colors.grey[800] : Colors.grey[200];
            }
            if (customColors != null && states.contains(WidgetState.pressed)) {
              return customColors.buttonPressed;
            }
            return widget.color;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              if (customColors != null) return customColors.disabledText.withValues(alpha: 0.7);
              return Colors.grey;
            }
            return effectiveForeground;
          }),
        ),
        onPressed: widget.onPressed,
      );
    }

    final enabled = widget.onPressed != null;
    final Color bg;
    if (!enabled) {
      bg = customColors != null
          ? customColors.buttonNormal.withValues(alpha: 0.45)
          : (Theme.of(context).brightness == Brightness.dark ? Colors.grey[800]! : Colors.grey[200]!);
    } else if (_pressed) {
      bg = Color.lerp(widget.color, Colors.black, 0.14) ?? widget.color;
    } else if (_hovered) {
      bg = Color.lerp(widget.color, Colors.white, 0.12) ?? widget.color;
    } else {
      bg = widget.color;
    }

    final Color fg = !enabled
        ? (customColors != null ? customColors.disabledText.withValues(alpha: 0.7) : Colors.grey)
        : effectiveForeground;
    final Color borderColor = !enabled
        ? (customColors?.outlineColor ?? Colors.grey[400]!).withValues(alpha: 0.45)
        : (customColors?.outlineColor ?? Colors.black45);

    final bevel = !enabled
        ? style.bevelStyle
        : (_pressed && style.bevelStyle == StyleBevelType.raised ? StyleBevelType.sunken : style.bevelStyle);

    final actionSpec = style.resolveRegion(ThemeRegionId.actionButton);
    final actionColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.actionButton);
    final resolvedBorder = !enabled
        ? actionSpec.border.copyWith(width: actionSpec.border.width)
        : (_pressed && actionSpec.border.type == RegionBorderType.bevelRaised
            ? actionSpec.border.copyWith(type: RegionBorderType.bevelSunken)
            : actionSpec.border);

    final hPad = (style.internalPadding * 1.4).clamp(10.0, 22.0);
    final vPad = (style.internalPadding * 0.72).clamp(5.0, 12.0);

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: enabled ? (_) => setState(() => _hovered = true) : null,
        onExit: (_) => setState(() {
          _hovered = false;
          _pressed = false;
        }),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: () => setState(() => _pressed = false),
          onTap: widget.onPressed,
          child: StyledSurface(
            color: bg,
            regionStyle: actionSpec.copyWith(border: resolvedBorder),
            regionColors: actionColors.copyWith(
              surface1: bg,
              surface2: Color.lerp(bg, Colors.white, 0.22) ?? bg,
              surface3: Color.lerp(bg, Colors.black, 0.14) ?? bg,
              borderTop: borderColor,
              borderRight: borderColor,
              borderBottom: borderColor,
              borderLeft: borderColor,
            ),
            radius: actionSpec.border.cornerRadius,
            allowPill: true,
            bevelOverride: bevel,
            showShadow: enabled && !_pressed,
            shadowScale: 0.75,
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(widget.icon, size: 19, color: fg),
                const SizedBox(width: 6),
                Text(
                  widget.label,
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
