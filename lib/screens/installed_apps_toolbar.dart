import 'package:flutter/material.dart';
import '../components/app_dropdown.dart';
import '../../state/home_state.dart';

/// The top toolbar for filtering, sorting, and changing the view mode of installed applications.
class InstalledAppsToolbar extends StatelessWidget {
  final HomeState state;

  const InstalledAppsToolbar({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    const TextStyle smallTextStyle = TextStyle(fontSize: 13);

    const InputDecoration compactDecoration = InputDecoration(
      border: OutlineInputBorder(),
      isDense: true,
      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      labelStyle: TextStyle(fontSize: 14),
      floatingLabelBehavior: FloatingLabelBehavior.always,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor, width: 1.0)),
      ),
      child: Row(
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
            child: TextField(
              controller: state.searchController,
              style: smallTextStyle,
              textAlignVertical: TextAlignVertical.center, // Keeps the text perfectly centered
              decoration: compactDecoration.copyWith(
                labelText: 'Search',
                hintText: 'Find an app...',
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12.5),
                prefixIcon: const Icon(Icons.search, size: 18),
                prefixIconConstraints: const BoxConstraints(minWidth: 36),
                suffixIconConstraints: const BoxConstraints(minWidth: 36),
                suffixIcon: state.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 16),
                        splashRadius: 16,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        tooltip: 'Clear search',
                        onPressed: () {
                          state.clearSearch();
                        },
                      )
                    : const SizedBox(width: 36),
              ),
              onChanged: (value) {
                state.updateSearch(value);
              },
            ),
          ),
          const SizedBox(width: 8),

          Expanded(
            flex: 1,
            child: AppDropdown<String>(
              labelText: 'Category',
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
              labelText: 'Sort By',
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
      ),
    );
  }
}
