import 'package:flutter/material.dart';
import '../components/selected_app_header_title.dart';
import '../components/styled_surface.dart';
import '../l10n/l10n_helper.dart';
import '../main.dart';
import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/flatpak_app.dart';
import '../models/theme_surface_spec.dart';
import '../state/home_state.dart';
import 'custom_action_button.dart';

/// A contextual action panel for the updates view, allowing users to process individual or all available updates.
class UpdatesActionPanel extends StatelessWidget {
  final HomeState state;
  final VoidCallback? onAppNameTap;

  const UpdatesActionPanel({super.key, required this.state, this.onAppNameTap});

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    FlatpakApp? selectedUpdate;
    if (state.selectedAppId != null) {
      selectedUpdate = state.flatpakUpdates.where((a) => a.uniqueId == state.selectedAppId).firstOrNull;
    }

    final bool hasSelection = selectedUpdate != null;
    final bool hasUpdates = state.filteredUpdates.isNotEmpty;
    final theme = Theme.of(context);
    final semanticColors = theme.extension<SemanticColors>();
    final customColors = theme.extension<AppCustomThemeColors>();
    final style = AppStyleThemeData.of(context);
    final regionColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.actionsBar);
    final effectiveRegionColors = (customColors == null && !hasSelection)
        ? regionColors.copyWith(
            surface1: theme.brightness == Brightness.dark ? Colors.grey[800]! : Colors.grey[300]!,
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
                  title: hasSelection ? selectedUpdate.name : l10n.updatesNoneSelected,
                  color: hasSelection
                      ? (customColors?.actionBarTitleText ?? theme.colorScheme.onSurface)
                      : (customColors?.actionBarSubtitleText ?? theme.colorScheme.onSurfaceVariant),
                  onTap: hasSelection
                      ? (onAppNameTap ??
                            () {
                              final isVisible = state.filteredUpdates.any((a) => a.uniqueId == selectedUpdate!.uniqueId);
                              if (!isVisible) {
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    const SnackBar(content: Text('Selected app is hidden by the current filter.')),
                                  );
                                return;
                              }
                              state.requestScrollToSelected();
                            })
                      : null,
                ),
                Text(
                  hasSelection
                      ? (selectedUpdate.eolMessage != null ? 'End of Life / Migration' : 'New Version: ${selectedUpdate.version}')
                      : 'Select an update from the list or process all',
                  style: TextStyle(fontSize: 12, color: customColors?.actionBarSubtitleText ?? theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          CustomActionButton(
            icon: Icons.update,
            label: l10n.updatesProcessSelected,
            color: semanticColors?.infoButton ?? const Color(0xFF86B0FF),
            onPressed: hasSelection
                ? () async {
                    final target = selectedUpdate!;
                    if (target.eolMessage != null && target.eolRebaseId == null) {
                      state.uninstallApp(target.name, target.application, target.installation);
                      return;
                    }
                    if (state.isEffectivelyOffline) {
                      final proceed = await _confirmProceedOffline(context, 'update "${target.name}"');
                      if (!proceed) return;
                    }
                    if (target.eolMessage != null && target.eolRebaseId != null) {
                      state.migrateApp(target);
                    } else {
                      state.updateApp(target);
                    }
                  }
                : null,
          ),
          SizedBox(width: gap),
          CustomActionButton(
            icon: Icons.system_update_alt,
            label: l10n.updatesProcessAll,
            color: semanticColors?.successButton ?? const Color(0xFF7AE190),
            onPressed: hasUpdates
                ? () async {
                    if (state.isEffectivelyOffline) {
                      final proceed = await _confirmProceedOffline(context, 'process all updates');
                      if (!proceed) return;
                    }
                    state.updateAllApps();
                  }
                : null,
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmProceedOffline(BuildContext context, String actionLabel) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('offline_update_warning_dialog'),
        title: Text(l10nOf(context).offlineWarningTitle),
        content: Text('Attempting to $actionLabel while offline may fail. Proceed anyway?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10nOf(context).btnCancel)),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: Text(l10nOf(context).offlineProceedAnyway)),
        ],
      ),
    );
    return result == true;
  }
}
