import 'package:flutter/material.dart';
import '../components/styled_surface.dart';
import '../l10n/l10n_helper.dart';
import '../main.dart';
import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';
import 'custom_action_button.dart';

/// A contextual action panel that provides options for interacting with system logs.
class MessagesActionPanel extends StatelessWidget {
  final VoidCallback? onCopy;

  const MessagesActionPanel({super.key, required this.onCopy});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semanticColors = theme.extension<SemanticColors>();
    final customColors = theme.extension<AppCustomThemeColors>();
    final style = AppStyleThemeData.of(context);
    final vPad = style.isDefault ? 8.0 : (style.internalPadding * 0.75).clamp(4.0, 14.0);

    return StyledRegionBox(
      region: ThemeRegionId.actionsBar,
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: vPad),
      showShadow: false,
      showGloss: false,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'System Logs',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: customColors?.actionBarTitleText ?? theme.colorScheme.onSurface,
                  ),
                ),
                Text(
                  'View application and system activity',
                  style: TextStyle(fontSize: 12, color: customColors?.actionBarSubtitleText ?? theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          CustomActionButton(
            icon: Icons.copy,
            label: l10nOf(context).logsCopyAll,
            color: semanticColors?.infoButton ?? const Color(0xFF86B0FF),
            onPressed: onCopy,
          ),
        ],
      ),
    );
  }
}
