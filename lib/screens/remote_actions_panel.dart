import 'package:flutter/material.dart';
import '../components/selected_app_header_title.dart';
import '../components/styled_surface.dart';
import '../l10n/l10n_helper.dart';
import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/flatpak_remote_app.dart';
import '../models/theme_surface_spec.dart';
import 'custom_action_button.dart';
import '../main.dart'; // Import to access SemanticColors

/// A contextual action panel that displays the selected remote app's name and provides install, execute, and details actions.
class RemoteActionsPanel extends StatelessWidget {
  final FlatpakRemoteApp? selectedApp;
  final VoidCallback? onAppNameTap;
  final VoidCallback? onInstall;
  final VoidCallback? onExecute;
  final VoidCallback? onDetails;

  const RemoteActionsPanel({
    super.key,
    required this.selectedApp,
    this.onAppNameTap,
    required this.onInstall,
    required this.onExecute,
    required this.onDetails,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final bool isInstalled = selectedApp?.isInstalled ?? false;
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
                  selectedApp?.summary ?? l10n.actionSelectAppPrompt,
                  style: TextStyle(fontSize: 12, color: regionColors.subText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          CustomActionButton(
            icon: isInstalled ? Icons.play_arrow : Icons.download,
            label: isInstalled ? l10n.btnExecute : l10n.btnInstall,
            color: semanticColors.successButton,
            onPressed: isInstalled ? onExecute : onInstall,
          ),
          SizedBox(width: gap),
          CustomActionButton(icon: Icons.info_outline, label: l10n.btnDetails, color: semanticColors.infoButton, onPressed: onDetails),
        ],
      ),
    );
  }
}
