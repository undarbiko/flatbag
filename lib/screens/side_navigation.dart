import 'package:flutter/material.dart';

import '../components/styled_surface.dart';
import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';
import '../../state/home_state.dart';

/// The main vertical navigation rail located on the left side of the application.
/// Renders its backdrop via `ThemeRegionId.sidebar` and each page button via
/// `ThemeRegionId.pageSelector` and [AppStyleTheme.pageSelectorStyle].
class SideNavigation extends StatelessWidget {
  final HomeState state;

  const SideNavigation({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final int activeTaskCount = state.taskQueue.length + (state.currentTask != null ? 1 : 0);
    final style = AppStyleThemeData.of(context);

    final navColumn = Column(
      children: [
        const SizedBox(height: 8),
        _SideNavigationItem(
          icon: Icons.apps,
          label: 'Installed',
          isSelected: state.currentView == AppView.installedApps,
          onTap: () => state.setView(AppView.installedApps),
        ),
        _SideNavigationItem(
          icon: Icons.public,
          label: 'Remote',
          isSelected: state.currentView == AppView.remoteApps,
          onTap: () => state.setView(AppView.remoteApps),
        ),
        _SideNavigationItem(
          icon: Icons.update,
          label: 'Updates',
          isSelected: state.currentView == AppView.updates,
          onTap: () => state.setView(AppView.updates),
        ),
        _SideNavigationItem(
          icon: Icons.sync,
          label: 'Processes',
          isSelected: state.currentView == AppView.processes,
          onTap: () => state.setView(AppView.processes),
          badgeCount: activeTaskCount,
        ),
        const Spacer(),
        _SideNavigationItem(
          icon: Icons.settings,
          label: 'Settings',
          isSelected: state.currentView == AppView.settings,
          onTap: () => state.setView(AppView.settings),
        ),
        const SizedBox(height: 8),
        _SideNavigationItem(
          icon: Icons.terminal,
          label: 'Logs',
          isSelected: state.currentView == AppView.messages,
          onTap: () => state.setView(AppView.messages),
        ),
        const SizedBox(height: 8),
      ],
    );

    if (style.isDefault &&
        Theme.of(context).extension<AppCustomThemeColors>()?.regionOverrides[ThemeRegionId.sidebar] == null) {
      return navColumn;
    }

    final sidebarSpec = style.resolveRegion(ThemeRegionId.sidebar);
    // Right divider is already painted by VerticalDivider in HomePage, so keep sidebar's own right border off unless customized.
    return StyledRegionBox(
      region: ThemeRegionId.sidebar,
      regionStyleOverride: style.regionStyles.containsKey(ThemeRegionId.sidebar)
          ? sidebarSpec
          : sidebarSpec.copyWith(border: sidebarSpec.border.copyWith(showRight: false)),
      showShadow: false,
      showGloss: false,
      child: navColumn,
    );
  }
}

/// An individual page selector item within the [SideNavigation] rail.
class _SideNavigationItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final int badgeCount;

  const _SideNavigationItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final style = AppStyleThemeData.of(context);
    final selectorSpec = style.resolveRegion(ThemeRegionId.pageSelector);
    final selectorColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.pageSelector);
    final sidebarColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.sidebar);
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    final iconColor = isSelected ? selectorColors.text : sidebarColors.subText;
    final labelColor = isSelected ? sidebarColors.text : sidebarColors.subText;
    final iconWidget = Icon(icon, color: iconColor, size: 24);

    Widget buildIndicator() {
      if (!isSelected) {
        return SizedBox(width: 56 * textScale, height: 32 * textScale, child: iconWidget);
      }

      if (style.isDefault && style.pageSelectorStyle == PageSelectorStyle.pill) {
        return Container(
          width: 56 * textScale,
          height: 32 * textScale,
          decoration: BoxDecoration(color: selectorColors.surface1, borderRadius: BorderRadius.circular(16)),
          child: iconWidget,
        );
      }

      switch (style.pageSelectorStyle) {
        case PageSelectorStyle.pill:
          return StyledSurface(
            width: 56 * textScale,
            height: 32 * textScale,
            color: selectorColors.surface1,
            regionStyle: selectorSpec,
            regionColors: selectorColors,
            shapeOverride: StyleComponentShape.pill,
            allowPill: true,
            radius: 16.0,
            shadowScale: 0.4,
            alignment: Alignment.center,
            child: iconWidget,
          );
        case PageSelectorStyle.box:
          return StyledSurface(
            width: 56 * textScale,
            height: 32 * textScale,
            color: selectorColors.surface1,
            regionStyle: selectorSpec,
            regionColors: selectorColors,
            shapeOverride: StyleComponentShape.rounded,
            radius: selectorSpec.border.cornerRadius.clamp(4.0, 10.0),
            shadowScale: 0.4,
            alignment: Alignment.center,
            child: iconWidget,
          );
        case PageSelectorStyle.tab:
          return StyledSurface(
            width: 64 * textScale,
            height: 34 * textScale,
            color: selectorColors.surface1,
            regionStyle: selectorSpec.copyWith(
              border: selectorSpec.border.copyWith(showRight: false),
            ),
            regionColors: selectorColors,
            shapeOverride: StyleComponentShape.rectangle,
            radius: 0.0,
            shadowScale: 0.3,
            alignment: Alignment.center,
            child: iconWidget,
          );
        case PageSelectorStyle.classicButton:
          return StyledSurface(
            width: 56 * textScale,
            height: 32 * textScale,
            color: selectorColors.surface1,
            regionStyle: selectorSpec.copyWith(
              border: selectorSpec.border.copyWith(
                showTop: true,
                showRight: true,
                showBottom: true,
                showLeft: true,
                type: RegionBorderType.bevelSunken,
                width: 1.5,
              ),
            ),
            regionColors: selectorColors,
            shapeOverride: StyleComponentShape.rectangle,
            radius: 0.0,
            showShadow: false,
            alignment: Alignment.center,
            child: iconWidget,
          );
        case PageSelectorStyle.underline:
          return Container(
            width: 56 * textScale,
            height: 32 * textScale,
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: selectorColors.auxiliary, width: 3.0),
              ),
              color: selectorColors.surface1.withValues(alpha: 0.45),
            ),
            alignment: Alignment.center,
            child: iconWidget,
          );
      }
    }

    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 72 * textScale,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Badge(
                isLabelVisible: badgeCount > 0,
                label: Text('$badgeCount'),
                child: buildIndicator(),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: labelColor,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
