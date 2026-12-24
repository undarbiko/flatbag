import 'package:flutter/material.dart';
import '../components/styled_surface.dart';
import '../l10n/l10n_helper.dart';
import '../main.dart';
import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';
import '../state/home_state.dart';
import 'custom_action_button.dart';

/// A contextual action panel that provides options to apply, cancel, or restore application settings.
class SettingsActionPanel extends StatelessWidget {
  final HomeState state;
  final VoidCallback onCancel;
  final VoidCallback onApply;
  final VoidCallback onRestore;
  final VoidCallback onAbout;

  const SettingsActionPanel({
    super.key,
    required this.state,
    required this.onCancel,
    required this.onApply,
    required this.onRestore,
    required this.onAbout,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final bool hasChanges = state.settingsHasChanges;
    final theme = Theme.of(context);
    final semanticColors = theme.extension<SemanticColors>();
    final customColors = theme.extension<AppCustomThemeColors>();
    final style = AppStyleThemeData.of(context);
    final vPad = style.isDefault ? 8.0 : (style.internalPadding * 0.75).clamp(4.0, 14.0);
    final gap = style.isDefault ? 8.0 : style.elementMargin.clamp(4.0, 14.0);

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
                  l10n.settingsHeaderTitle,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: customColors?.actionBarTitleText ?? theme.colorScheme.onSurface,
                  ),
                ),
                Text(
                  l10n.settingsHeaderSubtitle,
                  style: TextStyle(fontSize: 12, color: customColors?.actionBarSubtitleText ?? theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          CustomActionButton(
            icon: Icons.info_outline,
            label: l10n.btnAbout,
            color: semanticColors?.infoButton ?? const Color(0xFF86B0FF),
            onPressed: onAbout,
          ),
          SizedBox(width: gap),
          CustomActionButton(
            icon: Icons.restore,
            label: l10n.btnRestoreDefaults,
            color: semanticColors?.warningButton ?? const Color(0xFFFF994A),
            onPressed: onRestore,
          ),
          SizedBox(width: gap),
          CustomActionButton(
            icon: Icons.cancel_outlined,
            label: l10n.btnCancel,
            color: customColors?.buttonNormal ?? (theme.brightness == Brightness.dark ? Colors.grey[800]! : Colors.grey[300]!),
            textColor: customColors?.buttonText ?? theme.colorScheme.onSurface,
            onPressed: hasChanges ? onCancel : null,
          ),
          SizedBox(width: gap),
          CustomActionButton(
            icon: Icons.check,
            label: l10n.btnApply,
            color: semanticColors?.successButton ?? const Color(0xFF7AE190),
            onPressed: hasChanges ? onApply : null,
          ),
        ],
      ),
    );
  }
}
