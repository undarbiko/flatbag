import 'package:flutter/material.dart';
import '../l10n/l10n_helper.dart';
import '../components/app_dropdown.dart';
import '../components/app_search_field.dart';
import '../components/styled_surface.dart';
import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';
import '../state/home_state.dart';

/// The top toolbar for filtering and searching available updates.
class UpdatesToolbar extends StatelessWidget {
  final HomeState state;

  const UpdatesToolbar({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final style = AppStyleThemeData.of(context);
    final customColors = Theme.of(context).extension<AppCustomThemeColors>();
    final bool useRegionBox = !style.isDefault ||
        (customColors?.regionOverrides.containsKey(ThemeRegionId.subToolbar) ?? false);

    final row = Row(
        children: [
          Expanded(
            flex: 2,
            child: AppSearchField(
              key: const Key('updates_toolbar_search_field'),
              controller: state.searchController,
              focusNode: state.searchFocusNode,
              labelText: l10nOf(context).toolbarSearch,
              hintText: l10nOf(context).toolbarFindUpdate,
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
          SizedBox(height: 24, child: VerticalDivider(indent: 2, endIndent: 2, color: Theme.of(context).dividerColor)),
          IconButton(
            iconSize: 20,
            padding: const EdgeInsets.all(4),
            splashRadius: 20,
            icon: const Icon(Icons.refresh),
            tooltip: 'Check for Updates',
            onPressed: () {
              state.fetchUpdates();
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
