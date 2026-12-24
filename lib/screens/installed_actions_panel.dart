import 'package:flutter/material.dart';
import '../components/selected_app_header_title.dart';
import '../components/styled_surface.dart';
import '../l10n/l10n_helper.dart';
import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';
import '../../models/flatpak_app.dart';
import 'custom_action_button.dart';
import '../main.dart'; // Import to access SemanticColors

/// A contextual action panel that displays the selected app's name and provides execution, details, and uninstallation actions.
class ActionsPanel extends StatelessWidget {
  final FlatpakApp? selectedApp;
  final VoidCallback? onAppNameTap;
  final VoidCallback? onExecute;
  final VoidCallback? onDetails;
  final VoidCallback? onUninstall;

  const ActionsPanel({
    super.key,
    required this.selectedApp,
    this.onAppNameTap,
    required this.onExecute,
    required this.onDetails,
    required this.onUninstall,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final semanticColors = Theme.of(context).extension<SemanticColors>()!;
    final customColors = Theme.of(context).extension<AppCustomThemeColors>();
    final style = AppStyleThemeData.of(context);
    final regionColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.actionsBar);
    final effectiveRegionColors = (customColors == null && selectedApp == null)
        ? regionColors.copyWith(
            surface1: Theme.of(context).brightness == Brightness.dark ? Colors.grey[800]! : Colors.grey[300]!,
          )
        : regionColors;
    final vPad = style.isDefault ? 8.0 : (style.internalPadding * 0.75).clamp(4.0, 14.0);
    final gap = style.isDefault ? 8.0 : style.elementMargin.clamp(4.0, 14.0);

    return StyledRegionBox(
      region: ThemeRegionId.actionsBar,
      regionColorsOverride: effectiveRegionColors,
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
                SelectedAppHeaderTitle(
                  title: selectedApp?.name ?? l10n.actionNoAppSelected,
                  color: selectedApp != null ? regionColors.text : regionColors.subText,
                  onTap: selectedApp != null ? onAppNameTap : null,
                ),
                Text(
                  selectedApp?.categories.join(' • ') ?? l10n.actionSelectAppPrompt,
                  style: TextStyle(fontSize: 12, color: regionColors.subText),
                ),
              ],
            ),
          ),
          CustomActionButton(icon: Icons.play_arrow, label: l10n.btnExecute, color: semanticColors.successButton, onPressed: onExecute),
          SizedBox(width: gap),
          CustomActionButton(icon: Icons.info_outline, label: l10n.btnDetails, color: semanticColors.infoButton, onPressed: onDetails),
          SizedBox(width: gap),
          CustomActionButton(icon: Icons.delete_outline, label: l10n.btnUninstall, color: semanticColors.warningButton, onPressed: onUninstall),
        ],
      ),
    );
  }
}
