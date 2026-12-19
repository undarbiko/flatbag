import 'package:flutter/material.dart';

/// Overlays a dimmed appearance and centered hourglass badge over an app item while it is launching.
/// When [isLaunching] is false, [child] is returned directly without extra wrapper layers.
class LaunchingItemOverlay extends StatelessWidget {
  static const Key badgeKey = Key('launching_item_badge');

  final bool isLaunching;
  final double borderRadius;
  final Widget child;

  const LaunchingItemOverlay({
    super.key,
    required this.isLaunching,
    this.borderRadius = 12.0,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!isLaunching) {
      return child;
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Stack(
      fit: StackFit.passthrough,
      children: [
        Opacity(
          opacity: 0.45,
          // A transparent Material boundary keeps nested Ink decorations inside the opacity layer.
          child: Material(type: MaterialType.transparency, child: child),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(borderRadius),
              child: Center(
                child: Container(
                  key: badgeKey,
                  padding: const EdgeInsets.all(8.0),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.92),
                    shape: BoxShape.circle,
                    border: Border.all(color: colorScheme.outlineVariant, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: theme.brightness == Brightness.dark ? 0.4 : 0.18),
                        blurRadius: 6.0,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(Icons.hourglass_top, size: 20, color: colorScheme.primary),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
