import 'package:flutter/material.dart';
import '../components/app_dropdown.dart';
import '../components/json_transfer_dialog.dart';
import '../components/remote_management_dialog.dart';
import '../components/style_theme_manager_dialog.dart';
import '../components/styled_surface.dart';
import '../components/theme_manager_dialog.dart';
import '../l10n/l10n_helper.dart';
import '../models/app_color_theme.dart';
import '../models/app_settings.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';
import '../state/home_state.dart';
import '../utils/app_research_launcher.dart';

/// The main view for configuring application preferences, layout defaults, and appearance.
class SettingsView extends StatelessWidget {
  final HomeState state;
  const SettingsView({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final style = AppStyleThemeData.of(context);
    final customColors = Theme.of(context).extension<AppCustomThemeColors>();
    final settingsColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.settingsPage);
    final bool hasCustomSettingsPage = !style.isDefault ||
        (customColors?.regionOverrides.containsKey(ThemeRegionId.settingsPage) ?? false);
    final sectionDivider = Divider(
      height: 32,
      thickness: 1.0,
      color: hasCustomSettingsPage ? settingsColors.borderBottom : Theme.of(context).dividerColor,
    );

    final scrollView = SingleChildScrollView(
      controller: state.scrollController,
      padding: EdgeInsets.all(style.isDefault ? 32.0 : (style.internalPadding * 2.4).clamp(16.0, 36.0)),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.settingsTitle,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: settingsColors.text),
            ),
            const SizedBox(height: 24),

            // --- General Settings ---
            _SettingsSection(
              children: [
                _SettingsDropdownRow<String>(
                  dropdownKey: const Key('settings_language_dropdown'),
                  title: l10n.settingsLanguage,
                  subtitle: l10n.settingsLanguageDesc,
                  value: state.draftSettings.language,
                  items: [
                    AppDropdownOption(value: 'system', label: l10n.settingsLanguageSystem),
                    const AppDropdownOption(value: 'en', label: 'English'),
                    const AppDropdownOption(value: 'he', label: 'עברית (Hebrew)'),
                    const AppDropdownOption(value: 'ar', label: 'العربية (Arabic)'),
                    const AppDropdownOption(value: 'ru', label: 'Русский (Russian)'),
                    const AppDropdownOption(value: 'uk', label: 'Українська (Ukrainian)'),
                    const AppDropdownOption(value: 'it', label: 'Italiano (Italian)'),
                    const AppDropdownOption(value: 'es', label: 'Español (Spanish)'),
                    const AppDropdownOption(value: 'de', label: 'Deutsch (German)'),
                    const AppDropdownOption(value: 'fr', label: 'Français (French)'),
                    const AppDropdownOption(value: 'pt', label: 'Português (Portuguese)'),
                    const AppDropdownOption(value: 'ja', label: '日本語 (Japanese)'),
                    const AppDropdownOption(value: 'zh', label: '中文 (Chinese)'),
                  ],
                  onChanged: (value) => state.updateDraftSettings(language: value),
                ),
                _SettingsCheckboxRow(
                  title: l10n.settingsPersistWindowSize,
                  subtitle: l10n.settingsPersistWindowSizeDesc,
                  value: state.draftSettings.persistWindowSize,
                  onChanged: (value) => state.updateDraftSettings(persistWindowSize: value),
                ),
                _SettingsCheckboxRow(
                  title: l10n.settingsAutoCheckUpdates,
                  subtitle: l10n.settingsAutoCheckUpdatesDesc,
                  value: state.draftSettings.autoCheckUpdates,
                  onChanged: (value) => state.updateDraftSettings(autoCheckUpdates: value),
                ),
                _SettingsCheckboxRow(
                  key: const Key('settings_offline_mode_toggle'),
                  title: l10n.settingsOfflineMode,
                  subtitle: l10n.settingsOfflineModeDesc,
                  value: state.draftSettings.offlineMode,
                  onChanged: (value) => state.updateDraftSettings(offlineMode: value),
                ),
                _SettingsCheckboxRow(
                  title: l10n.settingsDoubleClickAction,
                  subtitle: l10n.settingsDoubleClickActionDesc,
                  value: state.draftSettings.doubleClickMainAction,
                  onChanged: (value) => state.updateDraftSettings(doubleClickMainAction: value),
                ),
                _SettingsCheckboxRow(
                  key: const Key('settings_animate_scroll_to_selected_toggle'),
                  title: l10n.settingsAnimateScroll,
                  subtitle: l10n.settingsAnimateScrollDesc,
                  value: state.draftSettings.animateScrollToSelected,
                  onChanged: (value) => state.updateDraftSettings(animateScrollToSelected: value),
                ),
                _SettingsDropdownRow<String>(
                  title: l10n.settingsDefaultInstallScope,
                  subtitle: l10n.settingsDefaultInstallScopeDesc,
                  value: state.draftSettings.defaultInstallScope,
                  items: [
                    AppDropdownOption(value: 'ask', label: l10n.settingsScopeAsk),
                    AppDropdownOption(value: 'user', label: l10n.settingsScopeUser),
                    AppDropdownOption(value: 'system', label: l10n.settingsScopeSystem),
                  ],
                  onChanged: (value) => state.updateDraftSettings(defaultInstallScope: value),
                ),
                _SettingsDropdownRow<int>(
                  title: l10n.settingsDefaultInstalledView,
                  subtitle: l10n.settingsDefaultInstalledViewDesc,
                  value: state.draftSettings.defaultInstalledAppsView,
                  items: [
                    AppDropdownOption(value: -1, label: l10n.settingsViewRememberLast),
                    AppDropdownOption(value: 0, label: l10n.toolbarViewList),
                    AppDropdownOption(value: 1, label: l10n.toolbarViewGrid),
                    AppDropdownOption(value: 2, label: l10n.toolbarViewIcons),
                  ],
                  onChanged: (value) => state.updateDraftSettings(defaultInstalledAppsView: value),
                ),
                _SettingsDropdownRow<int>(
                  title: l10n.settingsDefaultRemoteView,
                  subtitle: l10n.settingsDefaultRemoteViewDesc,
                  value: state.draftSettings.defaultRemoteAppsView,
                  items: [
                    AppDropdownOption(value: -1, label: l10n.settingsViewRememberLast),
                    AppDropdownOption(value: 0, label: l10n.toolbarViewList),
                    AppDropdownOption(value: 1, label: l10n.toolbarViewGrid),
                    AppDropdownOption(value: 2, label: l10n.toolbarViewIcons),
                  ],
                  onChanged: (value) => state.updateDraftSettings(defaultRemoteAppsView: value),
                ),
              ],
            ),
            sectionDivider,

            // --- AI / Web Research Settings ---
            _SettingsSection(
              title: l10n.settingsSectionAiSearch,
              children: [
                _SettingsCheckboxRow(
                  key: const Key('settings_show_web_search_toggle'),
                  title: 'Show Web Search Button',
                  subtitle: 'Display the AI / web search button in Remote and Installed App Details dialogs.',
                  value: state.draftSettings.showWebSearch,
                  onChanged: (value) => state.updateDraftSettings(showWebSearch: value),
                ),
                _SettingsDropdownRow<String>(
                  dropdownKey: const Key('settings_ai_search_provider_dropdown'),
                  title: 'Default Research Provider',
                  subtitle: 'Choose which service opens when clicking the research button in App Details.',
                  enabled: state.draftSettings.showWebSearch,
                  value: state.draftSettings.aiSearchProvider,
                  items: [
                    for (final provider in AiSearchProvider.values)
                      AppDropdownOption<String>(value: provider.id, label: provider.displayName),
                  ],
                  onChanged: (value) => state.updateDraftSettings(aiSearchProvider: value),
                ),
                _SettingsTextFieldRow(
                  fieldKey: const Key('settings_ai_search_custom_url_field'),
                  title: 'Custom Provider URL',
                  subtitle: 'Include {prompt} where the URL-encoded query goes, or omit {prompt} to copy the prompt and open the page.',
                  hintText: 'https://duckduckgo.com/?q={prompt}',
                  enabled: state.draftSettings.showWebSearch,
                  value: state.draftSettings.aiSearchCustomUrl,
                  errorText: state.draftSettings.showWebSearch &&
                          (state.draftSettings.aiSearchProvider == AiSearchProvider.custom.id ||
                              state.draftSettings.aiSearchCustomUrl.trim().isNotEmpty)
                      ? AppResearchLauncher.validateCustomUrl(state.draftSettings.aiSearchCustomUrl)
                      : null,
                  onChanged: (value) => state.updateDraftSettings(aiSearchCustomUrl: value),
                ),
                _SettingsTextFieldRow(
                  fieldKey: const Key('settings_ai_search_prompt_template_field'),
                  title: 'Prompt Template',
                  subtitle: 'Customize the prompt sent to the provider. Placeholders: {name}, {appId}, {summary}, {categories}.',
                  hintText: AppSettings.defaultAiSearchPromptTemplate,
                  enabled: state.draftSettings.showWebSearch,
                  value: state.draftSettings.aiSearchPromptTemplate,
                  minLines: 2,
                  maxLines: 4,
                  trailingAction: TextButton(
                    key: const Key('settings_ai_search_prompt_reset_button'),
                    onPressed: state.draftSettings.showWebSearch &&
                            state.draftSettings.aiSearchPromptTemplate != AppSettings.defaultAiSearchPromptTemplate
                        ? () => state.updateDraftSettings(aiSearchPromptTemplate: AppSettings.defaultAiSearchPromptTemplate)
                        : null,
                    child: const Text('Reset'),
                  ),
                  onChanged: (value) => state.updateDraftSettings(aiSearchPromptTemplate: value),
                ),
              ],
            ),
            sectionDivider,

            // --- Appearance Settings ---
            _SettingsSection(
              title: l10n.settingsSectionAppearance,
              children: [
                _SettingsControlRow(
                  title: 'Interface Color Theme',
                  subtitle: 'Select a built-in system mode, preset theme, or one of your custom color themes.',
                  control: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppDropdown<String>(
                        key: const Key('settings_interface_theme_dropdown'),
                        width: 210,
                        triggerHeight: 34,
                        fontSize: 13.5,
                        borderRadius: 6.0,
                        triggerBackgroundColor: Theme.of(context).cardColor,
                        value: state.draftSettings.themeMode,
                        items: [
                          const AppDropdownOption(value: SystemThemeIds.system, label: 'Default', trailingText: 'System'),
                          const AppDropdownOption(value: SystemThemeIds.light, label: 'Light Mode', trailingText: 'System'),
                          const AppDropdownOption(value: SystemThemeIds.dark, label: 'Dark Mode', trailingText: 'System'),
                          ...([
                            for (final preset in BuiltInColorThemes.lightPresets)
                              AppDropdownOption(value: preset.id, label: preset.name, trailingText: 'Light'),
                            for (final preset in BuiltInColorThemes.darkPresets)
                              AppDropdownOption(value: preset.id, label: preset.name, trailingText: 'Dark'),
                            for (final preset in BuiltInColorThemes.classicPresets)
                              AppDropdownOption(value: preset.id, label: preset.name, trailingText: 'Classic'),
                            for (final custom in state.customThemes)
                              AppDropdownOption(value: custom.id, label: custom.name, trailingText: 'Custom'),
                          ]..sort((a, b) => b.label.toLowerCase().compareTo(a.label.toLowerCase()))),
                        ],
                        onChanged: (value) => state.updateDraftSettings(themeMode: value),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 156,
                        height: 34,
                        child: OutlinedButton.icon(
                          key: const Key('settings_manage_themes_button'),
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) => ThemeManagerDialog(state: state),
                            );
                          },
                          icon: const Icon(Icons.palette_outlined, size: 16),
                          label: const Text('Manage Themes', maxLines: 1, overflow: TextOverflow.ellipsis),
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _SettingsControlRow(
                  title: 'Interface Style Theme',
                  subtitle: 'Control component shapes, corner radii, borders, bevels, shadows, glossiness, and window chrome.',
                  control: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppDropdown<String>(
                        key: const Key('settings_interface_style_dropdown'),
                        width: 210,
                        triggerHeight: 34,
                        fontSize: 13.5,
                        borderRadius: 6.0,
                        triggerBackgroundColor: Theme.of(context).cardColor,
                        value: state.draftSettings.styleTheme,
                        items: [
                          const AppDropdownOption(
                            value: BuiltInStyleThemes.defaultId,
                            label: 'Default',
                            trailingText: 'Built-in',
                          ),
                          ...([
                            for (final preset in BuiltInStyleThemes.presets)
                              AppDropdownOption(value: preset.id, label: preset.name, trailingText: 'Preset'),
                            for (final custom in state.customStyleThemes)
                              AppDropdownOption(value: custom.id, label: custom.name, trailingText: 'Custom'),
                          ]..sort((a, b) => b.label.toLowerCase().compareTo(a.label.toLowerCase()))),
                        ],
                        onChanged: (value) => state.updateDraftSettings(styleTheme: value),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 156,
                        height: 34,
                        child: OutlinedButton.icon(
                          key: const Key('settings_manage_style_themes_button'),
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (context) => StyleThemeManagerDialog(state: state),
                            );
                          },
                          icon: const Icon(Icons.layers_outlined, size: 16),
                          label: const Text('Manage Styles', maxLines: 1, overflow: TextOverflow.ellipsis),
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _SettingsCheckboxRow(
                  key: const Key('settings_apply_linked_color_theme_toggle'),
                  title: 'Apply Linked Color Theme Automatically',
                  subtitle: 'When selecting a style theme with a linked color palette, automatically switch the Interface Color Theme.',
                  value: state.draftSettings.applyLinkedColorTheme,
                  onChanged: (value) => state.updateDraftSettings(applyLinkedColorTheme: value),
                ),
                _SettingsDropdownRow<double>(
                  title: 'Font Scale',
                  subtitle: 'Adjust the global font size of the application.',
                  value: state.draftSettings.textScale,
                  items: const [
                    AppDropdownOption(value: 0.8, label: 'Small'),
                    AppDropdownOption(value: 1.0, label: 'Normal'),
                    AppDropdownOption(value: 1.2, label: 'Large'),
                    AppDropdownOption(value: 1.4, label: 'Extra Large'),
                  ],
                  onChanged: (value) => state.updateDraftSettings(textScale: value),
                ),
                Builder(
                  builder: (context) {
                    final accentEnabled = SystemThemeIds.isSystemTheme(state.draftSettings.themeMode);
                    return _SettingsControlRow(
                      key: const Key('settings_accent_color_row'),
                      title: 'Accent Color',
                      subtitle: accentEnabled
                          ? 'Choose a primary accent color for the interface.'
                          : 'Applies only to Default, Light Mode, and Dark Mode themes.',
                      enabled: accentEnabled,
                      control: Opacity(
                        opacity: accentEnabled ? 1.0 : 0.4,
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            _AccentColorOption(colorValue: 0xFF9BA2FF, state: state, enabled: accentEnabled), // Purple
                            _AccentColorOption(colorValue: 0xFF7AE190, state: state, enabled: accentEnabled), // Green
                            _AccentColorOption(colorValue: 0xFF86B0FF, state: state, enabled: accentEnabled), // Blue
                            _AccentColorOption(colorValue: 0xFFFF994A, state: state, enabled: accentEnabled), // Orange
                            _AccentColorOption(colorValue: 0xFFF472B6, state: state, enabled: accentEnabled), // Pink
                            _AccentColorOption(colorValue: 0xFFEF4444, state: state, enabled: accentEnabled), // Red
                            _AccentColorOption(colorValue: 0xFF14B8A6, state: state, enabled: accentEnabled), // Teal
                            _AccentColorOption(colorValue: 0xFF6366F1, state: state, enabled: accentEnabled), // Indigo
                            _AccentColorOption(colorValue: 0xFF6B7280, state: state, enabled: accentEnabled), // Grey
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            sectionDivider,

            // --- Scrollbar Settings ---
            _SettingsSection(
              title: l10n.settingsSectionScrollbar,
              children: [
                _SettingsCheckboxRow(
                  title: 'Show Scrollbar Arrows',
                  subtitle: 'Display stepper arrow buttons at the ends of vertical and horizontal scrollbars.',
                  value: state.draftSettings.scrollbarShowArrows,
                  onChanged: (value) => state.updateDraftSettings(scrollbarShowArrows: value),
                ),
                _SettingsSliderRow(
                  title: 'Scrollbar Width',
                  subtitle: 'Adjust the thickness of vertical and horizontal scrollbars across the application.',
                  value: state.draftSettings.scrollbarWidth,
                  min: AppScrollbarConfig.minWidth,
                  max: AppScrollbarConfig.maxWidth,
                  divisions: (AppScrollbarConfig.maxWidth - AppScrollbarConfig.minWidth).round(),
                  valueLabel: '${state.draftSettings.scrollbarWidth.round()} px',
                  onChanged: (value) => state.updateDraftSettings(scrollbarWidth: value.roundToDouble()),
                ),
                _SettingsDropdownRow<String>(
                  title: 'Drag Handle Style',
                  subtitle: 'Choose the shape and visual style of the scrollbar drag handle.',
                  value: state.draftSettings.scrollbarHandleStyle,
                  items: const [
                    AppDropdownOption(value: 'pill', label: 'Pill'),
                    AppDropdownOption(value: 'rounded', label: 'Rounded'),
                    AppDropdownOption(value: 'square', label: 'Square'),
                    AppDropdownOption(value: 'beveled', label: 'Beveled'),
                    AppDropdownOption(value: 'classicGrip', label: 'Classic Grip'),
                  ],
                  onChanged: (value) => state.updateDraftSettings(scrollbarHandleStyle: value),
                ),
                _SettingsDropdownRow<String>(
                  title: 'Track Click Behavior',
                  subtitle: 'Choose what happens when clicking the empty track above or below the handle.',
                  value: state.draftSettings.scrollbarTrackClickBehavior,
                  items: const [
                    AppDropdownOption(value: 'page', label: 'Page Up / Down'),
                    AppDropdownOption(value: 'jump', label: 'Jump to Position'),
                  ],
                  onChanged: (value) => state.updateDraftSettings(scrollbarTrackClickBehavior: value),
                ),
              ],
            ),
            sectionDivider,

            // --- Icon View Settings ---
            _SettingsSection(
              title: l10n.settingsSectionIconView,
              children: [
                _SettingsCheckboxRow(
                  title: 'Show Main Category',
                  subtitle: 'Display the primary category of the application in the icon view.',
                  value: state.draftSettings.iconViewShowCategory,
                  onChanged: (value) => state.updateDraftSettings(iconViewShowCategory: value),
                ),
                _SettingsCheckboxRow(
                  title: 'Show Version',
                  subtitle: 'Display the application version in the icon view.',
                  value: state.draftSettings.iconViewShowVersion,
                  onChanged: (value) => state.updateDraftSettings(iconViewShowVersion: value),
                ),
                _SettingsCheckboxRow(
                  key: const Key('settings_icon_view_min_columns_toggle'),
                  title: 'Minimum Items per Row',
                  subtitle: 'Keep at least a set number of icons per full row, scrolling horizontally if the window is too narrow.',
                  value: state.draftSettings.iconViewFixedColumnsEnabled,
                  onChanged: (value) => state.updateDraftSettings(iconViewFixedColumnsEnabled: value),
                ),
                _SettingsDropdownRow<int>(
                  dropdownKey: const Key('settings_icon_view_min_columns_dropdown'),
                  title: 'Items per Row',
                  subtitle: 'Minimum number of icons displayed per full row when enabled.',
                  enabled: state.draftSettings.iconViewFixedColumnsEnabled,
                  value: state.draftSettings.iconViewFixedColumns,
                  items: [
                    for (int n = AppSettings.minIconViewColumns; n <= AppSettings.maxIconViewColumns; n++)
                      AppDropdownOption<int>(value: n, label: '$n ${n == 1 ? 'item' : 'items'}'),
                  ],
                  onChanged: (value) => state.updateDraftSettings(iconViewFixedColumns: value),
                ),
              ],
            ),
            sectionDivider,

            // --- Grid View Settings ---
            _SettingsSection(
              title: l10n.settingsSectionGridView,
              children: [
                _SettingsCheckboxRow(
                  title: 'Show Main Category',
                  subtitle: 'Display the primary category of the application in the grid view.',
                  value: state.draftSettings.gridViewShowCategory,
                  onChanged: (value) => state.updateDraftSettings(gridViewShowCategory: value),
                ),
                _SettingsCheckboxRow(
                  title: 'Show Version',
                  subtitle: 'Display the application version in the grid view.',
                  value: state.draftSettings.gridViewShowVersion,
                  onChanged: (value) => state.updateDraftSettings(gridViewShowVersion: value),
                ),
                _SettingsCheckboxRow(
                  title: 'Show AppId',
                  subtitle: 'Display the application ID in the grid view.',
                  value: state.draftSettings.gridViewShowAppId,
                  onChanged: (value) => state.updateDraftSettings(gridViewShowAppId: value),
                ),
                _SettingsCheckboxRow(
                  title: 'Show Size',
                  subtitle: 'Display the package size in the grid view.',
                  value: state.draftSettings.gridViewShowSize,
                  onChanged: (value) => state.updateDraftSettings(gridViewShowSize: value),
                ),
                _SettingsCheckboxRow(
                  title: 'Show Date',
                  subtitle: 'Display the date information in the grid view.',
                  value: state.draftSettings.gridViewShowDate,
                  onChanged: (value) => state.updateDraftSettings(gridViewShowDate: value),
                ),
                _SettingsCheckboxRow(
                  key: const Key('settings_grid_view_min_columns_toggle'),
                  title: 'Minimum Items per Row',
                  subtitle: 'Keep at least a set number of cards per full row, scrolling horizontally if the window is too narrow.',
                  value: state.draftSettings.gridViewFixedColumnsEnabled,
                  onChanged: (value) => state.updateDraftSettings(gridViewFixedColumnsEnabled: value),
                ),
                _SettingsDropdownRow<int>(
                  dropdownKey: const Key('settings_grid_view_min_columns_dropdown'),
                  title: 'Items per Row',
                  subtitle: 'Minimum number of cards displayed per full row when enabled.',
                  enabled: state.draftSettings.gridViewFixedColumnsEnabled,
                  value: state.draftSettings.gridViewFixedColumns,
                  items: [
                    for (int n = AppSettings.minGridViewColumns; n <= AppSettings.maxGridViewColumns; n++)
                      AppDropdownOption<int>(value: n, label: '$n ${n == 1 ? 'item' : 'items'}'),
                  ],
                  onChanged: (value) => state.updateDraftSettings(gridViewFixedColumns: value),
                ),
              ],
            ),
            sectionDivider,

            // --- List View Settings ---
            _SettingsSection(
              title: l10n.settingsSectionListView,
              children: [
                _SettingsCheckboxRow(
                  title: 'Show Main Category',
                  subtitle: 'Display the primary category of the application in the list view.',
                  value: state.draftSettings.listViewShowCategory,
                  onChanged: (value) => state.updateDraftSettings(listViewShowCategory: value),
                ),
                _SettingsCheckboxRow(
                  title: 'Show Version',
                  subtitle: 'Display the application version in the list view.',
                  value: state.draftSettings.listViewShowVersion,
                  onChanged: (value) => state.updateDraftSettings(listViewShowVersion: value),
                ),
                _SettingsCheckboxRow(
                  title: 'Show AppId',
                  subtitle: 'Display the application ID in the list view.',
                  value: state.draftSettings.listViewShowAppId,
                  onChanged: (value) => state.updateDraftSettings(listViewShowAppId: value),
                ),
                _SettingsCheckboxRow(
                  title: 'Show Size',
                  subtitle: 'Display the package size in the list view.',
                  value: state.draftSettings.listViewShowSize,
                  onChanged: (value) => state.updateDraftSettings(listViewShowSize: value),
                ),
                _SettingsCheckboxRow(
                  title: 'Show Date',
                  subtitle: 'Display the date information in the list view.',
                  value: state.draftSettings.listViewShowDate,
                  onChanged: (value) => state.updateDraftSettings(listViewShowDate: value),
                ),
                _SettingsCheckboxRow(
                  title: 'Show Description',
                  subtitle: 'Display the application description in the list view.',
                  value: state.draftSettings.listViewShowDescription,
                  onChanged: (value) => state.updateDraftSettings(listViewShowDescription: value),
                ),
              ],
            ),
            sectionDivider,

            // --- Repositories & Backup ---
            _SettingsSection(
              title: l10n.settingsSectionRepositories,
              children: [
                _SettingsControlRow(
                  title: 'Flatpak Remotes',
                  subtitle: 'View, add, enable, disable, or remove configured Flatpak remotes (e.g. flathub-beta).',
                  control: SizedBox(
                    width: 156,
                    height: 34,
                    child: OutlinedButton.icon(
                      key: const Key('settings_manage_remotes_button'),
                      onPressed: () {
                        showDialog<void>(
                          context: context,
                          builder: (_) => RemoteManagementDialog(
                            loadRemotes: state.listRemotes,
                            addRemote: state.addRemote,
                            setEnabled: state.setRemoteEnabled,
                            removeRemote: state.removeRemote,
                          ),
                        );
                      },
                      icon: const Icon(Icons.dns_outlined, size: 16),
                      label: const Text('Manage Remotes', style: TextStyle(fontSize: 12.5)),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10)),
                    ),
                  ),
                ),
                _SettingsControlRow(
                  title: 'Export Installed App List',
                  subtitle: 'Save installed Flatpak IDs and scopes (user/system) as JSON to migrate to another machine.',
                  control: SizedBox(
                    width: 156,
                    height: 34,
                    child: OutlinedButton.icon(
                      key: const Key('settings_export_apps_button'),
                      onPressed: () {
                        showDialog<void>(
                          context: context,
                          builder: (_) => JsonExportDialog(
                            title: 'Export Installed App List',
                            jsonData: state.exportInstalledAppsBackup(),
                            defaultFileName: 'flatbag-installed-apps.json',
                          ),
                        );
                      },
                      icon: const Icon(Icons.upload_outlined, size: 16),
                      label: const Text('Export List', style: TextStyle(fontSize: 12.5)),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10)),
                    ),
                  ),
                ),
                _SettingsControlRow(
                  title: 'Restore Installed App List',
                  subtitle: 'Import a previously exported JSON app list and queue any missing apps for installation.',
                  control: SizedBox(
                    width: 156,
                    height: 34,
                    child: OutlinedButton.icon(
                      key: const Key('settings_import_apps_button'),
                      onPressed: () async {
                        final data = await showDialog<Map<String, dynamic>>(
                          context: context,
                          builder: (_) => const JsonImportDialog(title: 'Restore Installed App List'),
                        );
                        if (data == null || !context.mounted) return;
                        try {
                          final summary = state.restoreInstalledAppsFromBackup(data);
                          final parts = <String>[
                            'Queued ${summary.queued}',
                            'skipped ${summary.skipped} already installed',
                            if (summary.invalid > 0) '${summary.invalid} invalid',
                          ];
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Restore backup: ${parts.join(', ')}.')),
                          );
                        } on FormatException catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Invalid backup file: ${e.message}')),
                          );
                        }
                      },
                      icon: const Icon(Icons.download_outlined, size: 16),
                      label: const Text('Restore List', style: TextStyle(fontSize: 12.5)),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10)),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );

    if (!hasCustomSettingsPage) {
      return scrollView;
    }

    return StyledRegionBox(
      region: ThemeRegionId.settingsPage,
      regionColorsOverride: settingsColors,
      showShadow: false,
      showGloss: false,
      child: scrollView,
    );
  }
}

/// Groups settings rows under an optional heading with alternating zebra fills and hairline dividers.
class _SettingsSection extends StatelessWidget {
  final String? title;
  final List<Widget> children;

  const _SettingsSection({this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = AppStyleThemeData.of(context);
    final settingsSpec = style.resolveRegion(ThemeRegionId.settingsPage);
    final settingsColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.settingsPage);
    final isDark = theme.brightness == Brightness.dark;
    final stripeColor = style.isDefault
        ? theme.colorScheme.onSurface.withValues(alpha: isDark ? 0.045 : 0.035)
        : settingsColors.surface2.withValues(alpha: 0.65);
    final hairlineColor = (style.isDefault ? theme.dividerColor : settingsColors.borderBottom).withValues(alpha: 0.45);
    final sectionRadius = style.isDefault ? 8.0 : style.resolveCornerRadius(settingsSpec.border.cornerRadius);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          Text(title!, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: settingsColors.text)),
          const SizedBox(height: 12),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(sectionRadius),
          child: Column(
            children: [
              for (int i = 0; i < children.length; i++) ...[
                Material(
                  color: i.isOdd ? stripeColor : Colors.transparent,
                  child: children[i],
                ),
                if (i < children.length - 1) Divider(height: 1, thickness: 0.5, color: hairlineColor),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingsCheckboxRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool?> onChanged;

  const _SettingsCheckboxRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;
    return CheckboxListTile(
      title: Text(title, style: const TextStyle(fontSize: 14)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: subtitleColor)),
      value: value,
      onChanged: onChanged,
      visualDensity: VisualDensity.compact,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 2.0),
      controlAffinity: ListTileControlAffinity.trailing,
    );
  }
}

class _SettingsControlRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget control;
  final bool enabled;

  const _SettingsControlRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.control,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleColor = enabled ? theme.colorScheme.onSurface : theme.colorScheme.onSurface.withValues(alpha: 0.45);
    final subtitleColor = enabled
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.45);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 14, color: titleColor)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 12, color: subtitleColor)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          control,
        ],
      ),
    );
  }
}

class _SettingsDropdownRow<T> extends StatelessWidget {
  final Key? dropdownKey;
  final String title;
  final String subtitle;
  final T value;
  final List<AppDropdownOption<T>> items;
  final ValueChanged<T> onChanged;
  final bool enabled;

  const _SettingsDropdownRow({
    this.dropdownKey,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.items,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _SettingsControlRow(
      title: title,
      subtitle: subtitle,
      enabled: enabled,
      control: AppDropdown<T>(
        key: dropdownKey,
        enabled: enabled,
        width: 210,
        triggerHeight: 34,
        fontSize: 13.5,
        borderRadius: 6.0,
        triggerBackgroundColor: theme.cardColor,
        value: value,
        items: items,
        onChanged: onChanged,
      ),
    );
  }
}

class _SettingsSliderRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String valueLabel;
  final ValueChanged<double> onChanged;

  const _SettingsSliderRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.valueLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _SettingsControlRow(
      title: title,
      subtitle: subtitle,
      control: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 170,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4.0,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7.0),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14.0),
              ),
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                divisions: divisions,
                label: valueLabel,
                onChanged: onChanged,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 44,
            child: Text(
              valueLabel,
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: theme.colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTextFieldRow extends StatefulWidget {
  final Key? fieldKey;
  final String title;
  final String subtitle;
  final String hintText;
  final String value;
  final String? errorText;
  final int minLines;
  final int maxLines;
  final Widget? trailingAction;
  final ValueChanged<String> onChanged;
  final bool enabled;

  const _SettingsTextFieldRow({
    this.fieldKey,
    required this.title,
    required this.subtitle,
    required this.hintText,
    required this.value,
    this.errorText,
    this.minLines = 1,
    this.maxLines = 1,
    this.trailingAction,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  State<_SettingsTextFieldRow> createState() => _SettingsTextFieldRowState();
}

class _SettingsTextFieldRowState extends State<_SettingsTextFieldRow> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant _SettingsTextFieldRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleColor = widget.enabled ? theme.colorScheme.onSurface : theme.colorScheme.onSurface.withValues(alpha: 0.45);
    final subtitleColor = widget.enabled
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.45);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title, style: TextStyle(fontSize: 14, color: titleColor)),
                    const SizedBox(height: 2),
                    Text(widget.subtitle, style: TextStyle(fontSize: 12, color: subtitleColor)),
                  ],
                ),
              ),
              if (widget.trailingAction != null) ...[
                const SizedBox(width: 12),
                widget.trailingAction!,
              ],
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            key: widget.fieldKey,
            controller: _controller,
            enabled: widget.enabled,
            minLines: widget.minLines,
            maxLines: widget.maxLines,
            style: const TextStyle(fontSize: 13.5),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: theme.cardColor,
              hintText: widget.hintText,
              errorText: widget.errorText,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 10.0),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(6.0)),
            ),
            onChanged: widget.onChanged,
          ),
        ],
      ),
    );
  }
}

class _AccentColorOption extends StatelessWidget {
  final int colorValue;
  final HomeState state;
  final bool enabled;

  const _AccentColorOption({required this.colorValue, required this.state, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    final isSelected = state.draftSettings.accentColor == colorValue;
    return InkWell(
      onTap: enabled ? () => state.updateDraftSettings(accentColor: colorValue) : null,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Color(colorValue),
          shape: BoxShape.circle,
          border: Border.all(color: isSelected ? Theme.of(context).colorScheme.primary : Colors.transparent, width: 3),
          boxShadow: isSelected ? [BoxShadow(color: Color(colorValue).withValues(alpha: 0.6), blurRadius: 8)] : [],
        ),
        child: isSelected ? const Icon(Icons.check, color: Colors.black54, size: 20) : null,
      ),
    );
  }
}
