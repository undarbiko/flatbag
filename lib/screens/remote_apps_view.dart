import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../components/app_scrollbar.dart';
import '../components/dual_scroll_grid_viewport.dart';
import '../components/launching_item_overlay.dart';
import '../components/scroll_to_selected_list.dart';
import '../main.dart'; // Import to access SemanticColors
import '../models/flatpak_remote_app.dart';
import '../state/home_state.dart';
import 'category_section_header.dart';

/// The main view responsible for rendering the list, grid, or icon layout of remote applications.
class RemoteAppsView extends StatelessWidget {
  final HomeState state;
  final ValueChanged<FlatpakRemoteApp>? onAppMainAction;

  const RemoteAppsView({super.key, required this.state, this.onAppMainAction});

  @override
  Widget build(BuildContext context) {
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
                const Text('Unable to load Flathub catalog', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Text(
                  state.remoteAppsError ?? 'Flathub could not be reached. Check your internet connection and try again.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => state.runBackgroundUpdate(force: true),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Retry'),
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
            onRetry: () => state.runBackgroundUpdate(force: true),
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
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  const _RemoteOfflineBanner({
    required this.message,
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
              'Offline: showing cached Flathub catalog. ($message)',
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
            child: const Text('Retry', style: TextStyle(fontSize: 12)),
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

    return LaunchingItemOverlay(
      isLaunching: isLaunching,
      borderRadius: 12.0,
      child: Card(
        color: _resolveItemBackgroundColor(context, isSelected: isSelected, isInstalled: app.isInstalled, isCard: true),
        margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
          side: isSelected
              ? BorderSide(color: Theme.of(context).primaryColor, width: 1.0)
              : const BorderSide(color: Color.fromARGB(100, 166, 166, 166), width: 1.0),
        ),
        child: Stack(
          children: [
            ListTile(
              selected: isSelected,
              leading: app.iconUrl != null
                  ? CachedNetworkImage(
                      imageUrl: app.iconUrl!,
                      width: 40,
                      height: 40,
                      placeholder: (context, url) => const SizedBox(
                        width: 40,
                        height: 40,
                        child: Center(child: Icon(Icons.downloading, size: 20, color: Colors.grey)),
                      ),
                      errorWidget: (context, url, error) {
                        debugPrint('Failed to load icon for ${app.name}: $error');
                        return const Icon(Icons.broken_image, size: 40, color: Colors.redAccent);
                      },
                    )
                  : const Icon(Icons.public, size: 40),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      app.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (version != null && state.settings.listViewShowVersion)
                    Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Text(version, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ),
                ],
              ),
              subtitle: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (state.settings.listViewShowDescription)
                    hasDetails
                        ? Text(app.summary, maxLines: 2, overflow: TextOverflow.ellipsis)
                        : const Text(
                            'Fetching details...',
                            style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                          ),
                  if (state.settings.listViewShowAppId)
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(app.flatpakAppId, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ),
                ],
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (app.categories.isNotEmpty && state.settings.listViewShowCategory)
                    Text(app.categories.first, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  if (size != null && state.settings.listViewShowSize)
                    Text('download size: $size', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  if (dateStr != null && state.settings.listViewShowDate) Text(dateStr, style: const TextStyle(fontSize: 11, color: Colors.grey)),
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
        ),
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

    final backgroundColor = _resolveItemBackgroundColor(
      context,
      isSelected: isSelected,
      isInstalled: app.isInstalled,
      isCard: false,
    );

    return LaunchingItemOverlay(
      isLaunching: isLaunching,
      borderRadius: 8.0,
      child: InkWell(
        onTap: () {
          if (state.handleItemTap(app.flatpakAppId)) {
            if (!app.isInstalled || !state.isAppLaunching(app.flatpakAppId)) {
              onAppMainAction?.call(app);
            }
          }
        },
        borderRadius: BorderRadius.circular(8.0),
        child: Ink(
          decoration: backgroundColor != null
              ? BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(8.0),
                  border: isSelected ? Border.all(color: Theme.of(context).colorScheme.primary, width: 1.0) : null,
                )
              : null,
          child: Stack(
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
                              style: const TextStyle(fontSize: 9, color: Colors.grey),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (version != null && state.settings.iconViewShowVersion)
                            Padding(
                              padding: const EdgeInsets.only(top: 2.0),
                              child: Text(
                                version,
                                style: const TextStyle(fontSize: 9, color: Colors.grey),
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
                        placeholder: (context, url) => const SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(child: Icon(Icons.downloading, size: 24, color: Colors.grey)),
                        ),
                        errorWidget: (context, url, error) => const Icon(Icons.broken_image, size: 48, color: Colors.grey),
                      )
                    else
                      const Icon(Icons.public, size: 48, color: Colors.grey),

                    const SizedBox(height: 8),

                    // Fill remaining space, aligning text to the top so multi-line wrapping doesn't shift the icon layout.
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Text(
                          app.name,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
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
          ),
        ),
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
          selectedTarget = GridSelectedTarget(itemIndex: idx, topPadding: 16.0);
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
          padding: const EdgeInsets.all(16),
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

    return LaunchingItemOverlay(
      isLaunching: isLaunching,
      borderRadius: 12.0,
      child: Card(
        elevation: isSelected ? 4 : 1,
        color: _resolveItemBackgroundColor(context, isSelected: isSelected, isInstalled: app.isInstalled, isCard: true),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: isSelected
              ? BorderSide(color: Theme.of(context).primaryColor, width: 1.0)
              : const BorderSide(color: Color.fromARGB(100, 166, 166, 166), width: 1.0),
        ),
        child: InkWell(
          onTap: () {
            if (state.handleItemTap(app.flatpakAppId)) {
              if (!app.isInstalled || !state.isAppLaunching(app.flatpakAppId)) {
                onAppMainAction?.call(app);
              }
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(12.0),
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
                            placeholder: (context, url) => const SizedBox(
                              width: 48,
                              height: 48,
                              child: Center(child: Icon(Icons.downloading, size: 24, color: Colors.grey)),
                            ),
                            errorWidget: (context, url, error) {
                              debugPrint('Failed to load icon for ${app.name} (${app.iconUrl}): $error');
                              return const Icon(Icons.broken_image, size: 48, color: Colors.redAccent);
                            },
                          )
                        else
                          const Icon(Icons.public, size: 48, color: Colors.grey),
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
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                                  textAlign: TextAlign.right,
                                ),
                              if (size != null && state.settings.gridViewShowSize)
                                Text(
                                  'Package size: $size',
                                  style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
                                  textAlign: TextAlign.right,
                                ),
                              if (dateStr != null && state.settings.gridViewShowDate)
                                Text(
                                  dateStr,
                                  style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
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
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (version != null && state.settings.gridViewShowVersion)
                          Padding(
                            padding: const EdgeInsets.only(left: 6.0),
                            child: Text(version, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          ),
                      ],
                    ),
                    if (state.settings.gridViewShowAppId)
                      Text(
                        app.flatpakAppId,
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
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
                          color: hasDetails ? Theme.of(context).colorScheme.onSurfaceVariant : Colors.grey,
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
        ),
      ),
    );
  }
}
