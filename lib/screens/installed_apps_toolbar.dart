import 'package:flutter/material.dart';
import '../l10n/l10n_helper.dart';
import '../components/app_dropdown.dart';
import '../components/app_search_field.dart';
import '../components/styled_surface.dart';
import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';
import '../../state/home_state.dart';

/// The top toolbar for filtering, sorting, and changing the view mode of installed applications.
class InstalledAppsToolbar extends StatelessWidget {
  final HomeState state;

  const InstalledAppsToolbar({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final style = AppStyleThemeData.of(context);
    final customColors = Theme.of(context).extension<AppCustomThemeColors>();
    final bool useRegionBox = !style.isDefault ||
        (customColors?.regionOverrides.containsKey(ThemeRegionId.subToolbar) ?? false);

    final row = Row(
        children: [
          PopupMenuButton<int>(
            icon: Icon(
              state.appsViewType == 0
                  ? Icons.view_list
                  : state.appsViewType == 1
                  ? Icons.grid_view
                  : Icons.apps,
              size: 21,
            ),
            tooltip: 'Change View',
            padding: const EdgeInsets.all(4),
            splashRadius: 20,
            initialValue: state.appsViewType,
            onSelected: (value) => state.setAppsViewType(value),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 0, child: Row(children: [Icon(Icons.view_list, size: 18), SizedBox(width: 8), Text('List')])),
              const PopupMenuItem(value: 1, child: Row(children: [Icon(Icons.grid_view, size: 18), SizedBox(width: 8), Text('Grid')])),
              const PopupMenuItem(value: 2, child: Row(children: [Icon(Icons.apps, size: 18), SizedBox(width: 8), Text('Icons')])),
            ],
          ),
          const SizedBox(width: 4),

          Expanded(
            flex: 2,
            child: AppSearchField(
              key: const Key('installed_toolbar_search_field'),
              controller: state.searchController,
              focusNode: state.searchFocusNode,
              labelText: l10nOf(context).toolbarSearch,
              hintText: l10nOf(context).toolbarFindApp,
              onChanged: state.updateSearch,
              onClear: state.clearSearch,
            ),
          ),
          const SizedBox(width: 8),

          Expanded(
            flex: 1,
            child: AppDropdown<String>(
              labelText: l10nOf(context).toolbarCategory,
              isExpanded: true,
              fontSize: 13.0,
              maxMenuHeight: 320.0,
              value: state.availableCategories.contains(state.selectedCategory) ? state.selectedCategory : 'All',
              items: state.availableCategories
                  .map((category) => AppDropdownOption<String>(value: category, label: category))
                  .toList(),
              onChanged: state.setCategory,
            ),
          ),
          const SizedBox(width: 8),

          Expanded(
            flex: 1,
            child: AppDropdown<String>(
              labelText: l10nOf(context).toolbarSortBy,
              isExpanded: true,
              fontSize: 13.0,
              maxMenuHeight: 320.0,
              value: state.availableSortOptions.contains(state.sortBy) ? state.sortBy : 'Alphabet',
              items: state.availableSortOptions
                  .map((s) => AppDropdownOption<String>(value: s, label: s))
                  .toList(),
              onChanged: state.setSort,
            ),
          ),

          IconButton(
            iconSize: 20,
            padding: const EdgeInsets.all(4),
            splashRadius: 20,
            icon: Icon(state.isAscending ? Icons.arrow_upward : Icons.arrow_downward),
            onPressed: () => state.toggleSortOrder(),
          ),
          SizedBox(height: 24, child: VerticalDivider(indent: 2, endIndent: 2, color: Theme.of(context).dividerColor)),
          IconButton(
            iconSize: 20,
            padding: const EdgeInsets.all(4),
            splashRadius: 20,
            icon: const Icon(Icons.refresh),
            tooltip: 'Re-scan Applications',
            onPressed: () {
              state.setLoading(true);
              state.fetchFlatpakList();
            },
          ),
        ],
      );

    if (!useRegionBox) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor, width: 1.0)),
        ),
        child: row,
      );
    }

    return StyledRegionBox(
      region: ThemeRegionId.subToolbar,
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
      showShadow: false,
      showGloss: false,
      child: row,
    );
  }
}
