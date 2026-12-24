import 'package:flutter/material.dart';
import '../components/scroll_to_selected_list.dart';
import '../components/styled_surface.dart';
import '../l10n/l10n_helper.dart';
import '../models/app_color_theme.dart';
import '../models/theme_surface_spec.dart';
import '../state/home_state.dart';
import '../screens/app_icon.dart';

/// The main view displaying a list of available Flatpak updates and End-Of-Life (EOL) migrations.
class UpdatesView extends StatelessWidget {
  final HomeState state;
  const UpdatesView({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    if (state.isCheckingUpdates) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [const CircularProgressIndicator(), const SizedBox(height: 16), Text(l10n.updatesChecking)],
        ),
      );
    }

    if (state.updatesError != null && state.flatpakUpdates.isEmpty) {
      return Center(
        key: const Key('updates_error_state'),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off, size: 56, color: Colors.orange),
              const SizedBox(height: 16),
              Text(l10n.updatesUnableToCheck, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text(state.updatesError!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: state.retryConnection,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(state.settings.offlineMode ? l10n.btnGoOnline : l10n.btnRetry),
              ),
            ],
          ),
        ),
      );
    }

    if (state.flatpakUpdates.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_outline, size: 64, color: Colors.green),
            const SizedBox(height: 16),
            Text(l10n.updatesNoneAvailable, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: state.fetchUpdates, child: Text(l10n.updatesCheckAgain)),
          ],
        ),
      );
    }

    final updates = state.filteredUpdates;

    if (updates.isEmpty) {
      String message;
      final bool hasSearchFilter = state.searchQuery.isNotEmpty;
      final bool hasCategoryFilter = state.selectedCategory != 'All' && state.selectedCategory != 'All (show uncategorized)';

      if (hasSearchFilter) {
        message = 'No updates found matching "${state.searchQuery}"';
        if (hasCategoryFilter) {
          message += ' in category "${state.selectedCategory}"';
        }
      } else if (hasCategoryFilter) {
        message = 'No updates found in category "${state.selectedCategory}"';
      } else {
        message = 'No updates found.';
      }

      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      );
    }

    final int selectedIndex = state.selectedAppId == null
        ? -1
        : updates.indexWhere((a) => a.uniqueId == state.selectedAppId);

    return ScrollToSelectedList(
      controller: state.scrollController,
      scrollToSelectedListenable: state.scrollToSelectedRequest,
      animate: state.settings.animateScrollToSelected,
      selectedFlatIndex: selectedIndex >= 0 ? selectedIndex : null,
      totalItemCount: updates.length,
      builder: (context, selectedItemKey, onItemBuilt) {
        return ListView.builder(
          controller: state.scrollController,
          itemCount: updates.length,
          itemBuilder: (context, index) {
            onItemBuilt(index);
            final app = updates[index];
            final bool isEol = app.eolMessage != null;
            final bool isSelected = state.selectedAppId == app.uniqueId;
            final theme = Theme.of(context);
            final cs = theme.colorScheme;
            final customColors = theme.extension<AppCustomThemeColors>();
            final itemSpec = ViewItemVisualSpec.resolve(
              context,
              region: isSelected ? ThemeRegionId.listItemSelected : ThemeRegionId.listItem,
              isSelected: isSelected,
            );
            final style = itemSpec.style;
            final Color titleColor = itemSpec.titleColor;
            final Color subColor = itemSpec.metaColor;

            final String actionText;
            final Color actionColor;
            if (isEol) {
              if (app.eolRebaseId != null) {
                actionText = 'Migrate';
                actionColor = isSelected ? titleColor : Colors.orange;
              } else {
                actionText = 'Uninstall';
                actionColor = isSelected ? titleColor : Colors.red;
              }
            } else {
              actionText = 'Update';
              actionColor = isSelected ? titleColor : Colors.green;
            }

            final tile = ListTile(
              onTap: () => state.selectApp(app.uniqueId),
              selected: isSelected,
              leading: AppIcon(iconPath: app.iconPath, size: 40),
              title: Text(app.name, style: TextStyle(fontWeight: FontWeight.bold, color: titleColor)),
              subtitle: isEol
                  ? Text(
                      'EOL: ${app.eolMessage}',
                      style: TextStyle(color: isSelected ? titleColor : Colors.deepOrange),
                    )
                  : Text(
                      'New Version: ${app.version}\nBranch: ${app.branch}',
                      style: TextStyle(color: subColor),
                    ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text.rich(
                    TextSpan(
                      style: TextStyle(color: subColor),
                      children: [
                        const TextSpan(text: 'Action: '),
                        TextSpan(
                          text: actionText,
                          style: TextStyle(fontWeight: FontWeight.bold, color: actionColor),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              isThreeLine: true,
            );

            if (!itemSpec.useStyledSurface) {
              return Card(
                key: index == selectedIndex ? selectedItemKey : null,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: isSelected
                    ? (customColors?.selectedItemBackground ?? cs.primaryContainer)
                    : customColors?.cardBackground,
                child: tile,
              );
            }

            return StyledSurface(
              key: index == selectedIndex ? selectedItemKey : null,
              regionStyle: itemSpec.regionStyle,
              regionColors: itemSpec.regionColors,
              color: itemSpec.regionColors.surface1,
              radius: itemSpec.regionStyle.border.cornerRadius,
              margin: EdgeInsets.symmetric(
                horizontal: (style.elementMargin * 1.5).clamp(8.0, 20.0),
                vertical: style.elementMargin.clamp(4.0, 12.0),
              ),
              shadowScale: isSelected ? 1.1 : 0.7,
              glossScale: 0.45,
              child: Material(type: MaterialType.transparency, child: tile),
            );
          },
        );
      },
    );
  }
}
