import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../components/app_scrollbar.dart';
import '../components/dual_scroll_grid_viewport.dart';
import '../components/launching_item_overlay.dart';
import '../components/scroll_to_selected_list.dart';
import '../components/styled_surface.dart';
import '../l10n/l10n_helper.dart';
import '../main.dart'; // Import to access SemanticColors
import '../models/app_color_theme.dart';
import '../models/flatpak_remote_app.dart';
import '../models/theme_surface_spec.dart';
import '../state/home_state.dart';
import 'category_section_header.dart';

/// The main view responsible for rendering the list, grid, or icon layout of remote applications.
class RemoteAppsView extends StatelessWidget {
  final HomeState state;
  final ValueChanged<FlatpakRemoteApp>? onAppMainAction;

  const RemoteAppsView({super.key, required this.state, this.onAppMainAction});

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    if (state.remoteApps.isEmpty && state.isLoading) {
      return AppScrollbar(
        controller: state.scrollController,
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    if (state.remoteApps.isEmpty) {
      return AppScrollbar(
        controller: state.scrollController,
        child: Center(
          key: const Key('remote_apps_offline_state'),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
                const SizedBox(height: 16),
                Text(l10n.remoteUnableToLoad, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Text(
                  state.remoteAppsError ?? 'Flathub could not be reached. Check your internet connection and try again.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => state.retryConnection(),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(state.settings.offlineMode ? l10n.btnGoOnline : l10n.btnRetry),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final apps = state.filteredRemoteApps;

    if (apps.isEmpty) {
      return AppScrollbar(
        controller: state.scrollController,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.search_off, size: 48, color: Colors.grey),
              const SizedBox(height: 16),
              Text(
                state.searchQuery.isNotEmpty
                    ? 'No apps found matching "${state.searchQuery}"'
                    : 'No apps found in category "${state.selectedCategory}"',
              ),
            ],
          ),
        ),
      );
    }

    final Widget contentView;
    if (state.appsViewType == 2) {
      contentView = _RemoteIconsView(state: state, onAppMainAction: onAppMainAction);
    } else if (state.appsViewType == 1) {
      contentView = _RemoteGridView(state: state, onAppMainAction: onAppMainAction);
    } else {
      contentView = AppScrollbar(
        controller: state.scrollController,
        child: _RemoteListView(state: state, onAppMainAction: onAppMainAction),
      );
    }

    if (state.remoteAppsError != null && !state.remoteOfflineBannerDismissed) {
      return Column(
        children: [
          _RemoteOfflineBanner(
            message: state.remoteAppsError!,
            retryLabel: state.settings.offlineMode ? l10n.btnGoOnline : l10n.btnRetry,
            onRetry: () => state.retryConnection(),
            onDismiss: state.dismissRemoteOfflineBanner,
          ),
          Expanded(child: contentView),
        ],
      );
    }

    return contentView;
  }
}

/// Slim dismissible banner displayed above cached Flathub results when a refresh fails offline.
class _RemoteOfflineBanner extends StatelessWidget {
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  const _RemoteOfflineBanner({
    required this.message,
    this.retryLabel = 'Retry',
    required this.onRetry,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgColor = theme.colorScheme.secondaryContainer.withValues(alpha: theme.brightness == Brightness.dark ? 0.55 : 0.7);
    final fgColor = theme.colorScheme.onSecondaryContainer;

    return Container(
      key: const Key('remote_offline_banner'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(bottom: BorderSide(color: theme.dividerColor, width: 1.0)),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 16, color: fgColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${l10nOf(context).offlineBannerPrefix} ($message)',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: fgColor),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              minimumSize: const Size(0, 26),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(retryLabel, style: const TextStyle(fontSize: 12)),
          ),
          IconButton(
            key: const Key('remote_offline_banner_dismiss'),
            icon: Icon(Icons.close, size: 16, color: fgColor),
            tooltip: 'Dismiss',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

String? _formatReleaseDate(DateTime? date) {
  if (date == null) return null;
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

/// Resolves the opaque item background color for selected, installed, and default states.
/// Blending opaquely over the theme's base surface prevents card elevation shadows from bleeding through.
Color? _resolveItemBackgroundColor(
  BuildContext context, {
  required bool isSelected,
  required bool isInstalled,
  required bool isCard,
}) {
  final theme = Theme.of(context);
  final customColors = theme.extension<AppCustomThemeColors>();
  if (customColors != null) {
    if (isSelected) return customColors.selectedItemBackground;
    if (isInstalled) return customColors.installedItemTint;
    return isCard ? customColors.cardBackground : null;
  }

  final colorScheme = theme.colorScheme;
  if (isSelected) {
    return colorScheme.primaryContainer;
  }
  if (!isInstalled) {
    return null;
  }

  final tint =
      theme.extension<SemanticColors>()?.installedItemTint ??
      (theme.brightness == Brightness.dark ? const Color(0x245BAA6C) : const Color(0x1F4CAF50));
  final baseColor = isCard ? (theme.cardTheme.color ?? colorScheme.surfaceContainerLow) : theme.scaffoldBackgroundColor;
  return Color.alphaBlend(tint, baseColor);
}

/// Renders remote applications as a vertical list of tiles.
class _RemoteListView extends StatelessWidget {
  const _RemoteListView({required this.state, this.onAppMainAction});

  final HomeState state;
  final ValueChanged<FlatpakRemoteApp>? onAppMainAction;

  @override
  Widget build(BuildContext context) {
    if (state.isCategorySortActive) {
      final groups = state.groupedRemoteApps;
      int? selectedGroupIndex;
      int? selectedItemIndex;
      int? selectedFlatIndex;
      int runningFlatIndex = 0;

      for (int g = 0; g < groups.length; g++) {
        runningFlatIndex++;
        final group = groups[g];
        if (selectedGroupIndex == null && state.selectedAppId != null) {
          final idx = group.apps.indexWhere((a) => a.flatpakAppId == state.selectedAppId);
          if (idx != -1) {
            selectedGroupIndex = g;
            selectedItemIndex = idx;
            selectedFlatIndex = runningFlatIndex + idx;
          }
        }
        runningFlatIndex += group.apps.length;
      }

      return ScrollToSelectedList(
        controller: state.scrollController,
        scrollToSelectedListenable: state.scrollToSelectedRequest,
        animate: state.settings.animateScrollToSelected,
        selectedFlatIndex: selectedFlatIndex,
        totalItemCount: runningFlatIndex,
        builder: (context, selectedItemKey, onItemBuilt) {
          int groupStartFlatIndex = 0;
          final slivers = <Widget>[];
          for (int g = 0; g < groups.length; g++) {
            final group = groups[g];
            final int itemsStartIndex = groupStartFlatIndex + 1;
            slivers.add(
              SliverToBoxAdapter(child: CategorySectionHeader(category: group.category, count: group.apps.length)),
            );
            slivers.add(
              SliverList.builder(
                itemCount: group.apps.length,
                itemBuilder: (context, index) {
                  onItemBuilt(itemsStartIndex + index);
                  final isKeyTarget = g == selectedGroupIndex && index == selectedItemIndex;
                  return _RemoteListItem(
                    key: isKeyTarget ? selectedItemKey : null,
                    state: state,
                    app: group.apps[index],
                    onAppMainAction: onAppMainAction,
                  );
                },
              ),
            );
            groupStartFlatIndex += 1 + group.apps.length;
          }
          slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 16)));
          return CustomScrollView(controller: state.scrollController, slivers: slivers);
        },
      );
    }

    final apps = state.filteredRemoteApps;
    final int selectedIndex = state.selectedAppId == null
        ? -1
        : apps.indexWhere((a) => a.flatpakAppId == state.selectedAppId);

    return ScrollToSelectedList(
      controller: state.scrollController,
      scrollToSelectedListenable: state.scrollToSelectedRequest,
      animate: state.settings.animateScrollToSelected,
      selectedFlatIndex: selectedIndex >= 0 ? selectedIndex : null,
      totalItemCount: apps.length,
      builder: (context, selectedItemKey, onItemBuilt) {
        return ListView.builder(
          controller: state.scrollController,
          itemCount: apps.length,
          itemBuilder: (context, index) {
            onItemBuilt(index);
            return _RemoteListItem(
              key: index == selectedIndex ? selectedItemKey : null,
              state: state,
              app: apps[index],
              onAppMainAction: onAppMainAction,
            );
          },
        );
      },
    );
  }
}

class _RemoteListItem extends StatelessWidget {
  const _RemoteListItem({super.key, required this.state, required this.app, this.onAppMainAction});

  final HomeState state;
  final FlatpakRemoteApp app;
  final ValueChanged<FlatpakRemoteApp>? onAppMainAction;

  @override
  Widget build(BuildContext context) {
    final isSelected = state.selectedAppId == app.flatpakAppId;
    final bool isLaunching = app.isInstalled && state.isAppLaunching(app.flatpakAppId);
    final bool hasDetails = app.summary.isNotEmpty;
    final String? size = app.size;
    final String? dateStr = _formatReleaseDate(app.currentReleaseDate);
    final String? version = app.currentReleaseVersion;
    final customColors = Theme.of(context).extension<AppCustomThemeColors>();
    final itemBg = _resolveItemBackgroundColor(context, isSelected: isSelected, isInstalled: app.isInstalled, isCard: true);
    final itemSpec = ViewItemVisualSpec.resolve(
      context,
      region: isSelected ? ThemeRegionId.listItemSelected : ThemeRegionId.listItem,
      isSelected: isSelected,
      installedTintOverride: app.isInstalled ? itemBg : null,
    );
    final style = itemSpec.style;
    final Color titleColor = itemSpec.titleColor;
    final Color descColor = itemSpec.descColor;
    final Color metaColor = itemSpec.metaColor;

    final tileStack = Stack(
      children: [
        ListTile(
          selected: isSelected,
          leading: app.iconUrl != null
              ? CachedNetworkImage(
                  imageUrl: app.iconUrl!,
                  width: 40,
                  height: 40,
                  placeholder: (context, url) => SizedBox(
                    width: 40,
                    height: 40,
                    child: Center(child: Icon(Icons.downloading, size: 20, color: metaColor)),
                  ),
                  errorWidget: (context, url, error) {
                    debugPrint('Failed to load icon for ${app.name}: $error');
                    return const Icon(Icons.broken_image, size: 40, color: Colors.redAccent);
                  },
                )
              : Icon(Icons.public, size: 40, color: metaColor),
          title: Row(
            children: [
              Flexible(
                child: Text(
                  app.name,
                  style: TextStyle(fontWeight: FontWeight.bold, color: titleColor),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (version != null && state.settings.listViewShowVersion)
                Padding(
                  padding: const EdgeInsets.only(left: 8.0),
                  child: Text(version, style: TextStyle(fontSize: 12, color: metaColor)),
                ),
            ],
          ),
          subtitle: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (state.settings.listViewShowDescription)
                hasDetails
                    ? Text(app.summary, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: descColor))
                    : Text(
                        'Fetching details...',
                        style: TextStyle(color: metaColor, fontStyle: FontStyle.italic),
                      ),
              if (state.settings.listViewShowAppId)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(app.flatpakAppId, style: TextStyle(fontSize: 12, color: metaColor)),
                ),
            ],
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (app.categories.isNotEmpty && state.settings.listViewShowCategory)
                Text(app.categories.first, style: TextStyle(fontSize: 11, color: metaColor)),
              if (size != null && state.settings.listViewShowSize)
                Text('download size: $size', style: TextStyle(fontSize: 11, color: metaColor)),
              if (dateStr != null && state.settings.listViewShowDate) Text(dateStr, style: TextStyle(fontSize: 11, color: metaColor)),
            ],
          ),
          onTap: () {
            if (state.handleItemTap(app.flatpakAppId, toggleSelectionWhenDisabled: false)) {
              if (!app.isInstalled || !state.isAppLaunching(app.flatpakAppId)) {
                onAppMainAction?.call(app);
              }
            }
          },
        ),
        if (app.isInstalled) const Positioned(bottom: 4, left: 4, child: Icon(Icons.check_circle, size: 16, color: Colors.green)),
      ],
    );

    if (!itemSpec.useStyledSurface) {
      return LaunchingItemOverlay(
        isLaunching: isLaunching,
        borderRadius: 12.0,
        child: Card(
          color: itemBg,
          margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
            side: isSelected
                ? BorderSide(color: customColors?.accentColor ?? Theme.of(context).primaryColor, width: 1.0)
                : BorderSide(color: customColors?.outlineColor ?? const Color.fromARGB(100, 166, 166, 166), width: 1.0),
          ),
          child: tileStack,
        ),
      );
    }

    return LaunchingItemOverlay(
      isLaunching: isLaunching,
      borderRadius: itemSpec.resolvedRadius,
      child: StyledSurface(
        regionStyle: itemSpec.regionStyle,
        regionColors: itemSpec.regionColors,
        color: itemSpec.regionColors.surface1,
        radius: itemSpec.regionStyle.border.cornerRadius,
        margin: EdgeInsets.symmetric(
          horizontal: style.elementMargin,
          vertical: (style.elementMargin * 0.5).clamp(2.0, 10.0),
        ),
        shadowScale: isSelected ? 1.15 : 0.7,
        glossScale: 0.45,
        child: Material(type: MaterialType.transparency, child: tileStack),
      ),
    );
  }
}

/// Renders remote applications as a grid of compact icons.
class _RemoteIconsView extends StatelessWidget {
  const _RemoteIconsView({required this.state, this.onAppMainAction});

  final HomeState state;
  final ValueChanged<FlatpakRemoteApp>? onAppMainAction;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final groups = state.isCategorySortActive ? state.groupedRemoteApps : null;
    final apps = state.filteredRemoteApps;
    final int maxRowItemCount = groups != null
        ? groups.fold(0, (maxCount, group) => math.max(maxCount, group.apps.length))
        : apps.length;

    int? selectedGroupIndex;
    int? selectedItemIndex;
    GridSelectedTarget? selectedTarget;
    if (state.selectedAppId != null) {
      if (groups != null) {
        final precedingCounts = <int>[];
        for (int g = 0; g < groups.length; g++) {
          final idx = groups[g].apps.indexWhere((a) => a.flatpakAppId == state.selectedAppId);
          if (idx != -1) {
            selectedGroupIndex = g;
            selectedItemIndex = idx;
            selectedTarget = GridSelectedTarget(
              itemIndex: idx,
              precedingGroupItemCounts: precedingCounts,
              hasCategoryHeaders: true,
              topPadding: 0.0,
            );
            break;
          }
          precedingCounts.add(groups[g].apps.length);
        }
      } else {
        final idx = apps.indexWhere((a) => a.flatpakAppId == state.selectedAppId);
        if (idx != -1) {
          selectedItemIndex = idx;
          selectedTarget = GridSelectedTarget(itemIndex: idx, topPadding: 16.0);
        }
      }
    }

    return DualScrollGridViewport(
      verticalController: state.scrollController,
      minColumnsEnabled: state.settings.iconViewFixedColumnsEnabled,
      minColumns: state.settings.iconViewFixedColumns,
      maxRowItemCount: maxRowItemCount,
      minItemWidth: 100 * textScale,
      maxCrossAxisExtent: 110 * textScale,
      childAspectRatio: 0.75,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      horizontalPadding: 16.0,
      scrollToSelectedListenable: state.scrollToSelectedRequest,
      animateScrollToSelected: state.settings.animateScrollToSelected,
      selectedTarget: selectedTarget,
      builder: (context, gridDelegate, selectedItemKey) {
        if (groups != null) {
          return CustomScrollView(
            controller: state.scrollController,
            slivers: [
              for (int g = 0; g < groups.length; g++) ...[
                SliverToBoxAdapter(
                  child: CategorySectionHeader(category: groups[g].category, count: groups[g].apps.length),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  sliver: SliverGrid.builder(
                    gridDelegate: gridDelegate,
                    itemCount: groups[g].apps.length,
                    itemBuilder: (context, index) => _RemoteIconItem(
                      key: (g == selectedGroupIndex && index == selectedItemIndex) ? selectedItemKey : null,
                      state: state,
                      app: groups[g].apps[index],
                      textScale: textScale,
                      onAppMainAction: onAppMainAction,
                    ),
                  ),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
            ],
          );
        }

        return GridView.builder(
          controller: state.scrollController,
          padding: const EdgeInsets.all(16.0),
          gridDelegate: gridDelegate,
          itemCount: apps.length,
          itemBuilder: (context, index) => _RemoteIconItem(
            key: index == selectedItemIndex ? selectedItemKey : null,
            state: state,
            app: apps[index],
            textScale: textScale,
            onAppMainAction: onAppMainAction,
          ),
        );
      },
    );
  }
}

class _RemoteIconItem extends StatelessWidget {
  const _RemoteIconItem({super.key, required this.state, required this.app, required this.textScale, this.onAppMainAction});

  final HomeState state;
  final FlatpakRemoteApp app;
  final double textScale;
  final ValueChanged<FlatpakRemoteApp>? onAppMainAction;

  @override
  Widget build(BuildContext context) {
    final isSelected = state.selectedAppId == app.flatpakAppId;
    final bool isLaunching = app.isInstalled && state.isAppLaunching(app.flatpakAppId);
    final String? version = app.currentReleaseVersion;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final customColors = theme.extension<AppCustomThemeColors>();

    final backgroundColor = _resolveItemBackgroundColor(
      context,
      isSelected: isSelected,
      isInstalled: app.isInstalled,
      isCard: false,
    );
    final itemSpec = ViewItemVisualSpec.resolve(
      context,
      region: isSelected ? ThemeRegionId.iconItemSelected : ThemeRegionId.iconItem,
      isSelected: isSelected,
      installedTintOverride: app.isInstalled ? backgroundColor : null,
    );
    final iconRadius = itemSpec.useStyledSurface ? itemSpec.resolvedRadius : 8.0;
    final Color titleColor = itemSpec.titleColor;
    final Color metaColor = itemSpec.metaColor;

    final tileContent = Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start, // Align from top to bottom
            crossAxisAlignment: CrossAxisAlignment.center, // Force horizontal centering
            children: [
              // Fixed height container for top labels ensures the icon is always perfectly aligned vertically.
              SizedBox(
                height: 28 * textScale,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (app.categories.isNotEmpty && state.settings.iconViewShowCategory)
                      Text(
                        app.categories.first,
                        style: TextStyle(fontSize: 9, color: metaColor),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (version != null && state.settings.iconViewShowVersion)
                      Padding(
                        padding: const EdgeInsets.only(top: 2.0),
                        child: Text(
                          version,
                          style: TextStyle(fontSize: 9, color: metaColor),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 6),

              if (app.iconUrl != null)
                CachedNetworkImage(
                  imageUrl: app.iconUrl!,
                  width: 48,
                  height: 48,
                  placeholder: (context, url) => SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(child: Icon(Icons.downloading, size: 24, color: metaColor)),
                  ),
                  errorWidget: (context, url, error) => Icon(Icons.broken_image, size: 48, color: metaColor),
                )
              else
                Icon(Icons.public, size: 48, color: metaColor),

              const SizedBox(height: 8),

              // Fill remaining space, aligning text to the top so multi-line wrapping doesn't shift the icon layout.
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Text(
                    app.name,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: titleColor),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (app.isInstalled) const Positioned(bottom: 4, left: 4, child: Icon(Icons.check_circle, size: 16, color: Colors.green)),
      ],
    );

    final Widget decoratedTile = itemSpec.shouldDecorateIcon && itemSpec.useStyledSurface
        ? StyledSurface(
            regionStyle: itemSpec.regionStyle,
            regionColors: itemSpec.regionColors,
            color: itemSpec.regionColors.surface1,
            radius: itemSpec.regionStyle.border.cornerRadius,
            shadowScale: isSelected ? 0.55 : 0.25,
            glossScale: 0.45,
            child: tileContent,
          )
        : Ink(
            decoration: backgroundColor != null
                ? BoxDecoration(
                    color: backgroundColor,
                    borderRadius: BorderRadius.circular(iconRadius),
                    border: isSelected ? Border.all(color: customColors?.accentColor ?? cs.primary, width: 1.0) : null,
                  )
                : null,
            child: tileContent,
          );

    return LaunchingItemOverlay(
      isLaunching: isLaunching,
      borderRadius: iconRadius,
      child: InkWell(
        onTap: () {
          if (state.handleItemTap(app.flatpakAppId)) {
            if (!app.isInstalled || !state.isAppLaunching(app.flatpakAppId)) {
              onAppMainAction?.call(app);
            }
          }
        },
        borderRadius: BorderRadius.circular(iconRadius),
        child: decoratedTile,
      ),
    );
  }
}

/// Renders remote applications as a grid of detailed cards.
class _RemoteGridView extends StatelessWidget {
  const _RemoteGridView({required this.state, this.onAppMainAction});

  final HomeState state;
  final ValueChanged<FlatpakRemoteApp>? onAppMainAction;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final groups = state.isCategorySortActive ? state.groupedRemoteApps : null;
    final apps = state.filteredRemoteApps;
    final int maxRowItemCount = groups != null
        ? groups.fold(0, (maxCount, group) => math.max(maxCount, group.apps.length))
        : apps.length;

    int? selectedGroupIndex;
    int? selectedItemIndex;
    GridSelectedTarget? selectedTarget;
    if (state.selectedAppId != null) {
      if (groups != null) {
        final precedingCounts = <int>[];
        for (int g = 0; g < groups.length; g++) {
          final idx = groups[g].apps.indexWhere((a) => a.flatpakAppId == state.selectedAppId);
          if (idx != -1) {
            selectedGroupIndex = g;
            selectedItemIndex = idx;
            selectedTarget = GridSelectedTarget(
              itemIndex: idx,
              precedingGroupItemCounts: precedingCounts,
              hasCategoryHeaders: true,
              topPadding: 0.0,
            );
            break;
          }
          precedingCounts.add(groups[g].apps.length);
        }
      } else {
        final idx = apps.indexWhere((a) => a.flatpakAppId == state.selectedAppId);
        if (idx != -1) {
          selectedItemIndex = idx;
          selectedTarget = GridSelectedTarget(itemIndex: idx, topPadding: 8.0);
        }
      }
    }

    return DualScrollGridViewport(
      verticalController: state.scrollController,
      minColumnsEnabled: state.settings.gridViewFixedColumnsEnabled,
      minColumns: state.settings.gridViewFixedColumns,
      maxRowItemCount: maxRowItemCount,
      minItemWidth: 250 * textScale,
      maxCrossAxisExtent: 300 * textScale,
      childAspectRatio: 3 / 2,
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      horizontalPadding: 8.0,
      scrollToSelectedListenable: state.scrollToSelectedRequest,
      animateScrollToSelected: state.settings.animateScrollToSelected,
      selectedTarget: selectedTarget,
      builder: (context, gridDelegate, selectedItemKey) {
        if (groups != null) {
          return CustomScrollView(
            controller: state.scrollController,
            slivers: [
              for (int g = 0; g < groups.length; g++) ...[
                SliverToBoxAdapter(
                  child: CategorySectionHeader(category: groups[g].category, count: groups[g].apps.length),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  sliver: SliverGrid.builder(
                    gridDelegate: gridDelegate,
                    itemCount: groups[g].apps.length,
                    itemBuilder: (context, index) => _RemoteGridCard(
                      key: (g == selectedGroupIndex && index == selectedItemIndex) ? selectedItemKey : null,
                      state: state,
                      app: groups[g].apps[index],
                      onAppMainAction: onAppMainAction,
                    ),
                  ),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
            ],
          );
        }

        return GridView.builder(
          controller: state.scrollController,
          padding: const EdgeInsets.all(8.0),
          gridDelegate: gridDelegate,
          itemCount: apps.length,
          itemBuilder: (context, index) => _RemoteGridCard(
            key: index == selectedItemIndex ? selectedItemKey : null,
            state: state,
            app: apps[index],
            onAppMainAction: onAppMainAction,
          ),
        );
      },
    );
  }
}

class _RemoteGridCard extends StatelessWidget {
  const _RemoteGridCard({super.key, required this.state, required this.app, this.onAppMainAction});

  final HomeState state;
  final FlatpakRemoteApp app;
  final ValueChanged<FlatpakRemoteApp>? onAppMainAction;

  @override
  Widget build(BuildContext context) {
    final isSelected = state.selectedAppId == app.flatpakAppId;
    final bool isLaunching = app.isInstalled && state.isAppLaunching(app.flatpakAppId);
    final bool hasDetails = app.summary.isNotEmpty;
    final String? size = app.size;
    final String? dateStr = _formatReleaseDate(app.currentReleaseDate);
    final String? version = app.currentReleaseVersion;
    final customColors = Theme.of(context).extension<AppCustomThemeColors>();
    final itemBg = _resolveItemBackgroundColor(context, isSelected: isSelected, isInstalled: app.isInstalled, isCard: true);
    final itemSpec = ViewItemVisualSpec.resolve(
      context,
      region: isSelected ? ThemeRegionId.gridItemSelected : ThemeRegionId.gridItem,
      isSelected: isSelected,
      installedTintOverride: app.isInstalled ? itemBg : null,
    );
    final style = itemSpec.style;
    final Color titleColor = itemSpec.titleColor;
    final Color descColor = itemSpec.descColor;
    final Color metaColor = itemSpec.metaColor;
    final cardRadius = itemSpec.useStyledSurface ? itemSpec.resolvedRadius : 12.0;
    final cardPadding = style.isDefault ? 12.0 : style.internalPadding.clamp(6.0, 16.0);

    final cardBody = InkWell(
      onTap: () {
        if (state.handleItemTap(app.flatpakAppId)) {
          if (!app.isInstalled || !state.isAppLaunching(app.flatpakAppId)) {
            onAppMainAction?.call(app);
          }
        }
      },
      borderRadius: BorderRadius.circular(cardRadius),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.all(cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (app.iconUrl != null)
                      CachedNetworkImage(
                        imageUrl: app.iconUrl!,
                        width: 48,
                        height: 48,
                        placeholder: (context, url) => SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(child: Icon(Icons.downloading, size: 24, color: metaColor)),
                        ),
                        errorWidget: (context, url, error) {
                          debugPrint('Failed to load icon for ${app.name} (${app.iconUrl}): $error');
                          return const Icon(Icons.broken_image, size: 48, color: Colors.redAccent);
                        },
                      )
                    else
                      Icon(Icons.public, size: 48, color: metaColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (state.settings.gridViewShowCategory)
                            Text(
                              app.categories.isNotEmpty ? app.categories.first : 'Remote',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.normal,
                                color: metaColor,
                              ),
                              textAlign: TextAlign.right,
                            ),
                          if (size != null && state.settings.gridViewShowSize)
                            Text(
                              'Package size: $size',
                              style: TextStyle(fontSize: 10, color: metaColor),
                              textAlign: TextAlign.right,
                            ),
                          if (dateStr != null && state.settings.gridViewShowDate)
                            Text(
                              dateStr,
                              style: TextStyle(fontSize: 10, color: metaColor),
                              textAlign: TextAlign.right,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        app.name,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: titleColor),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (version != null && state.settings.gridViewShowVersion)
                      Padding(
                        padding: const EdgeInsets.only(left: 6.0),
                        child: Text(version, style: TextStyle(fontSize: 12, color: metaColor)),
                      ),
                  ],
                ),
                if (state.settings.gridViewShowAppId)
                  Text(
                    app.flatpakAppId,
                    style: TextStyle(fontSize: 11, color: metaColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 8),
                Expanded(
                  child: Text(
                    hasDetails ? app.summary : 'Fetching details...',
                    style: TextStyle(
                      fontStyle: FontStyle.italic,
                      fontSize: 12,
                      color: hasDetails ? descColor : metaColor,
                    ),
                    overflow: TextOverflow.fade,
                  ),
                ),
              ],
            ),
          ),
          if (app.isInstalled) const Positioned(bottom: 8, left: 8, child: Icon(Icons.check_circle, size: 16, color: Colors.green)),
        ],
      ),
    );

    if (!itemSpec.useStyledSurface) {
      return LaunchingItemOverlay(
        isLaunching: isLaunching,
        borderRadius: 12.0,
        child: Card(
          elevation: isSelected ? 4 : 1,
          color: itemBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: isSelected
                ? BorderSide(color: customColors?.accentColor ?? Theme.of(context).primaryColor, width: 1.0)
                : BorderSide(color: customColors?.outlineColor ?? const Color.fromARGB(100, 166, 166, 166), width: 1.0),
          ),
          child: cardBody,
        ),
      );
    }

    return LaunchingItemOverlay(
      isLaunching: isLaunching,
      borderRadius: cardRadius,
      child: StyledSurface(
        regionStyle: itemSpec.regionStyle,
        regionColors: itemSpec.regionColors,
        color: itemSpec.regionColors.surface1,
        radius: itemSpec.regionStyle.border.cornerRadius,
        shadowScale: isSelected ? 1.25 : 0.8,
        glossScale: 0.55,
        child: Material(type: MaterialType.transparency, child: cardBody),
      ),
    );
  }
}
