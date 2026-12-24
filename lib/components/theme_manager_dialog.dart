import 'package:flutter/material.dart';
import '../l10n/l10n_helper.dart';
import '../main.dart';
import '../models/app_color_theme.dart';
import '../models/app_settings.dart';
import '../models/theme_surface_spec.dart';
import '../state/home_state.dart';
import 'app_dropdown.dart';
import 'app_scrollbar.dart';
import 'color_picker_dialog.dart';
import 'json_transfer_dialog.dart';
import 'styled_dialog_shell.dart';

/// Descriptor for one editable color slot in [AppColorTheme].
class _ColorSlotSpec {
  final String keyName;
  final String label;
  final String subtitle;
  final int Function(AppColorTheme theme) getter;
  final AppColorTheme Function(AppColorTheme theme, int argb) setter;

  const _ColorSlotSpec({
    required this.keyName,
    required this.label,
    required this.subtitle,
    required this.getter,
    required this.setter,
  });
}

/// Master-detail popup for browsing built-in themes and creating, copying, modifying,
/// and deleting user custom interface color themes.
class ThemeManagerDialog extends StatefulWidget {
  static const Key newThemeButtonKey = Key('theme_manager_new_button');
  static const Key copyThemeButtonKey = Key('theme_manager_copy_button');
  static const Key deleteThemeButtonKey = Key('theme_manager_delete_button');
  static const Key themeNameInputKey = Key('theme_manager_name_input');
  static const Key livePreviewToggleKey = Key('theme_manager_live_preview_toggle');
  static const Key livePreviewCardKey = Key('theme_manager_live_preview_card');
  static const Key saveThemeButtonKey = Key('theme_manager_save_button');
  static const Key useThemeButtonKey = Key('theme_manager_use_button');

  final HomeState state;

  const ThemeManagerDialog({super.key, required this.state});

  @override
  State<ThemeManagerDialog> createState() => _ThemeManagerDialogState();
}

class _ThemeManagerDialogState extends State<ThemeManagerDialog> {
  static final List<({String title, List<_ColorSlotSpec> slots})> _slotGroups = [
    (
      title: 'Window Frame & Bars',
      slots: [
        _ColorSlotSpec(
          keyName: 'titleBarBackground',
          label: 'Window Title Bar Background',
          subtitle: 'Primary / start color of the top window frame bar',
          getter: (t) => t.titleBarBackground,
          setter: (t, c) => t.copyWith(titleBarBackground: c),
        ),
        _ColorSlotSpec(
          keyName: 'titleBarEndBackground',
          label: 'Window Title Bar End Color',
          subtitle: 'Secondary gradient color for Gradient / Glossy title bar styles',
          getter: (t) => t.titleBarEndBackground,
          setter: (t, c) => t.copyWith(titleBarEndBackground: c),
        ),
        _ColorSlotSpec(
          keyName: 'actionBarBackground',
          label: 'Action Buttons Bar Background',
          subtitle: 'Contextual action bar below the window title bar',
          getter: (t) => t.actionBarBackground,
          setter: (t, c) => t.copyWith(actionBarBackground: c),
        ),
        _ColorSlotSpec(
          keyName: 'windowBorderColor',
          label: 'Application Window Border',
          subtitle: 'Thin 1px border drawn around the outer window edge',
          getter: (t) => t.windowBorderColor,
          setter: (t, c) => t.copyWith(windowBorderColor: c),
        ),
        _ColorSlotSpec(
          keyName: 'statusBarBackground',
          label: 'Status Bar Background',
          subtitle: 'Bottom status bar background',
          getter: (t) => t.statusBarBackground,
          setter: (t, c) => t.copyWith(statusBarBackground: c),
        ),
      ],
    ),
    (
      title: 'Window Frame Buttons',
      slots: [
        _ColorSlotSpec(
          keyName: 'windowMinimizeBackground',
          label: 'Minimize Button Background',
          subtitle: 'Normal background of the Minimize frame button',
          getter: (t) => t.windowMinimizeBackground,
          setter: (t, c) => t.copyWith(windowMinimizeBackground: c),
        ),
        _ColorSlotSpec(
          keyName: 'windowMinimizeIcon',
          label: 'Minimize Button Icon',
          subtitle: 'Icon color for the Minimize frame button',
          getter: (t) => t.windowMinimizeIcon,
          setter: (t, c) => t.copyWith(windowMinimizeIcon: c),
        ),
        _ColorSlotSpec(
          keyName: 'windowMinimizeHover',
          label: 'Minimize Button Hover',
          subtitle: 'Hover background for the Minimize frame button',
          getter: (t) => t.windowMinimizeHover,
          setter: (t, c) => t.copyWith(windowMinimizeHover: c),
        ),
        _ColorSlotSpec(
          keyName: 'windowMaximizeBackground',
          label: 'Maximize Button Background',
          subtitle: 'Normal background of the Maximize frame button',
          getter: (t) => t.windowMaximizeBackground,
          setter: (t, c) => t.copyWith(windowMaximizeBackground: c),
        ),
        _ColorSlotSpec(
          keyName: 'windowMaximizeIcon',
          label: 'Maximize Button Icon',
          subtitle: 'Icon color for the Maximize frame button',
          getter: (t) => t.windowMaximizeIcon,
          setter: (t, c) => t.copyWith(windowMaximizeIcon: c),
        ),
        _ColorSlotSpec(
          keyName: 'windowMaximizeHover',
          label: 'Maximize Button Hover',
          subtitle: 'Hover background for the Maximize frame button',
          getter: (t) => t.windowMaximizeHover,
          setter: (t, c) => t.copyWith(windowMaximizeHover: c),
        ),
        _ColorSlotSpec(
          keyName: 'windowCloseBackground',
          label: 'Close Button Background',
          subtitle: 'Normal background of the Close frame button',
          getter: (t) => t.windowCloseBackground,
          setter: (t, c) => t.copyWith(windowCloseBackground: c),
        ),
        _ColorSlotSpec(
          keyName: 'windowCloseIcon',
          label: 'Close Button Icon',
          subtitle: 'Icon color for the Close frame button',
          getter: (t) => t.windowCloseIcon,
          setter: (t, c) => t.copyWith(windowCloseIcon: c),
        ),
        _ColorSlotSpec(
          keyName: 'windowCloseHover',
          label: 'Close Button Hover',
          subtitle: 'Hover background for the Close frame button',
          getter: (t) => t.windowCloseHover,
          setter: (t, c) => t.copyWith(windowCloseHover: c),
        ),
      ],
    ),
    (
      title: 'Surfaces & Backgrounds',
      slots: [
        _ColorSlotSpec(
          keyName: 'pageBackground',
          label: 'Page Background',
          subtitle: 'Main window and content area background',
          getter: (t) => t.pageBackground,
          setter: (t, c) => t.copyWith(pageBackground: c),
        ),
        _ColorSlotSpec(
          keyName: 'cardBackground',
          label: 'Card & Dialog Background',
          subtitle: 'App cards, list tiles, dialogs, and popup menus',
          getter: (t) => t.cardBackground,
          setter: (t, c) => t.copyWith(cardBackground: c),
        ),
        _ColorSlotSpec(
          keyName: 'fieldBackground',
          label: 'Field Background',
          subtitle: 'Text inputs, search boxes, and dropdown triggers',
          getter: (t) => t.fieldBackground,
          setter: (t, c) => t.copyWith(fieldBackground: c),
        ),
      ],
    ),
    (
      title: 'Text & Sub-Text',
      slots: [
        _ColorSlotSpec(
          keyName: 'primaryText',
          label: 'Primary Text',
          subtitle: 'Headings, labels, and general body text',
          getter: (t) => t.primaryText,
          setter: (t, c) => t.copyWith(primaryText: c),
        ),
        _ColorSlotSpec(
          keyName: 'secondaryText',
          label: 'Secondary Text',
          subtitle: 'General subtitles, hints, and inactive icons',
          getter: (t) => t.secondaryText,
          setter: (t, c) => t.copyWith(secondaryText: c),
        ),
        _ColorSlotSpec(
          keyName: 'titleBarText',
          label: 'Window Title Bar Text',
          subtitle: 'Application title text rendered in the window frame bar',
          getter: (t) => t.titleBarText,
          setter: (t, c) => t.copyWith(titleBarText: c),
        ),
        _ColorSlotSpec(
          keyName: 'actionBarTitleText',
          label: 'Action Bar Title Text',
          subtitle: 'Selected app name or view title in the top actions panel',
          getter: (t) => t.actionBarTitleText,
          setter: (t, c) => t.copyWith(actionBarTitleText: c),
        ),
        _ColorSlotSpec(
          keyName: 'actionBarSubtitleText',
          label: 'Action Bar Subtitle Text',
          subtitle: 'Category / summary subtitle in the top actions panel',
          getter: (t) => t.actionBarSubtitleText,
          setter: (t, c) => t.copyWith(actionBarSubtitleText: c),
        ),
        _ColorSlotSpec(
          keyName: 'statusBarText',
          label: 'Status Bar Text',
          subtitle: 'Status message text along the bottom window bar',
          getter: (t) => t.statusBarText,
          setter: (t, c) => t.copyWith(statusBarText: c),
        ),
        _ColorSlotSpec(
          keyName: 'itemTitleText',
          label: 'Item Title Text',
          subtitle: 'Application names on unselected list, grid, and icon items',
          getter: (t) => t.itemTitleText,
          setter: (t, c) => t.copyWith(itemTitleText: c),
        ),
        _ColorSlotSpec(
          keyName: 'itemDescriptionText',
          label: 'Item Description Text',
          subtitle: 'Summary / description text on unselected items',
          getter: (t) => t.itemDescriptionText,
          setter: (t, c) => t.copyWith(itemDescriptionText: c),
        ),
        _ColorSlotSpec(
          keyName: 'itemMetaText',
          label: 'Item Metadata & Sub-Text',
          subtitle: 'Version, App ID, category, install date, and size on unselected items',
          getter: (t) => t.itemMetaText,
          setter: (t, c) => t.copyWith(itemMetaText: c),
        ),
        _ColorSlotSpec(
          keyName: 'disabledText',
          label: 'Disabled Text',
          subtitle: 'Labels and icons on disabled controls and buttons',
          getter: (t) => t.disabledText,
          setter: (t, c) => t.copyWith(disabledText: c),
        ),
      ],
    ),
    (
      title: 'Borders & Bevels',
      slots: [
        _ColorSlotSpec(
          keyName: 'outlineColor',
          label: 'Outline & Divider Color',
          subtitle: 'Borders around cards, fields, buttons, and section dividers',
          getter: (t) => t.outlineColor,
          setter: (t, c) => t.copyWith(outlineColor: c),
        ),
        _ColorSlotSpec(
          keyName: 'bevelHighlightColor',
          label: 'Bevel Highlight Color',
          subtitle: 'Lit edge color for 3D Raised, Sunken, Etched, and Soft bevels',
          getter: (t) => t.bevelHighlightColor,
          setter: (t, c) => t.copyWith(bevelHighlightColor: c),
        ),
        _ColorSlotSpec(
          keyName: 'bevelShadowColor',
          label: 'Bevel Shadow Color',
          subtitle: 'Shaded edge color for 3D Raised, Sunken, Etched, and Soft bevels',
          getter: (t) => t.bevelShadowColor,
          setter: (t, c) => t.copyWith(bevelShadowColor: c),
        ),
      ],
    ),
    (
      title: 'Selection, Scrollbar & Accents',
      slots: [
        _ColorSlotSpec(
          keyName: 'accentColor',
          label: 'Accent / Focus Color',
          subtitle: 'Focused outlines, active tab indicator, and highlights',
          getter: (t) => t.accentColor,
          setter: (t, c) => t.copyWith(accentColor: c),
        ),
        _ColorSlotSpec(
          keyName: 'selectedItemBackground',
          label: 'Selected Item Background',
          subtitle: 'Highlighted app card, row, icon, or dropdown item',
          getter: (t) => t.selectedItemBackground,
          setter: (t, c) => t.copyWith(selectedItemBackground: c),
        ),
        _ColorSlotSpec(
          keyName: 'selectedItemText',
          label: 'Selected Item Primary Text',
          subtitle: 'Main title text and checkmarks rendered on selected items',
          getter: (t) => t.selectedItemText,
          setter: (t, c) => t.copyWith(selectedItemText: c),
        ),
        _ColorSlotSpec(
          keyName: 'selectedItemSecondaryText',
          label: 'Selected Item Sub-Text & Metadata',
          subtitle: 'Description, version, App ID, category, date, and size on selected items',
          getter: (t) => t.selectedItemSecondaryText,
          setter: (t, c) => t.copyWith(selectedItemSecondaryText: c),
        ),
        _ColorSlotSpec(
          keyName: 'installedItemTint',
          label: 'Installed Item Highlight (Remote View)',
          subtitle: 'Background fill for already-installed apps in Remote Apps',
          getter: (t) => t.installedItemTint,
          setter: (t, c) => t.copyWith(installedItemTint: c),
        ),
        _ColorSlotSpec(
          keyName: 'scrollbarThumb',
          label: 'Scrollbar Thumb Color',
          subtitle: 'Custom scrollbar drag handle color',
          getter: (t) => t.scrollbarThumb,
          setter: (t, c) => t.copyWith(scrollbarThumb: c),
        ),
      ],
    ),
    (
      title: 'Buttons',
      slots: [
        _ColorSlotSpec(
          keyName: 'buttonNormal',
          label: 'Button Normal',
          subtitle: 'Default background for standard buttons and chips',
          getter: (t) => t.buttonNormal,
          setter: (t, c) => t.copyWith(buttonNormal: c),
        ),
        _ColorSlotSpec(
          keyName: 'buttonHover',
          label: 'Button Hover',
          subtitle: 'Background when hovering buttons or dropdown rows',
          getter: (t) => t.buttonHover,
          setter: (t, c) => t.copyWith(buttonHover: c),
        ),
        _ColorSlotSpec(
          keyName: 'buttonPressed',
          label: 'Button Pressed',
          subtitle: 'Background while pressing a button',
          getter: (t) => t.buttonPressed,
          setter: (t, c) => t.copyWith(buttonPressed: c),
        ),
        _ColorSlotSpec(
          keyName: 'buttonToggled',
          label: 'Button / Control Toggled',
          subtitle: 'Checked checkboxes, active navigation pill, and toggled controls',
          getter: (t) => t.buttonToggled,
          setter: (t, c) => t.copyWith(buttonToggled: c),
        ),
        _ColorSlotSpec(
          keyName: 'buttonText',
          label: 'Button Text & Icon',
          subtitle: 'Foreground label and icon color on standard buttons',
          getter: (t) => t.buttonText,
          setter: (t, c) => t.copyWith(buttonText: c),
        ),
      ],
    ),
    (
      title: 'Action Buttons',
      slots: [
        _ColorSlotSpec(
          keyName: 'actionExecuteColor',
          label: 'Execute / Install / Apply',
          subtitle: 'Primary positive action buttons',
          getter: (t) => t.actionExecuteColor,
          setter: (t, c) => t.copyWith(actionExecuteColor: c),
        ),
        _ColorSlotSpec(
          keyName: 'actionInfoColor',
          label: 'Details / Research / Info',
          subtitle: 'Informational action buttons',
          getter: (t) => t.actionInfoColor,
          setter: (t, c) => t.copyWith(actionInfoColor: c),
        ),
        _ColorSlotSpec(
          keyName: 'actionDangerColor',
          label: 'Uninstall / Warning / Restore',
          subtitle: 'Destructive or warning action buttons',
          getter: (t) => t.actionDangerColor,
          setter: (t, c) => t.copyWith(actionDangerColor: c),
        ),
      ],
    ),
  ];

  final ScrollController _listScrollController = ScrollController();
  final ScrollController _editorScrollController = ScrollController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  late String _selectedThemeId;
  AppColorTheme? _editingDraft;
  AppColorTheme? _baselineTheme;
  bool _hasUnsavedEdits = false;
  bool _showLivePreview = false;
  bool _sortDescending = true;
  String _searchQuery = '';
  int _editorTabIndex = 0; // 0 = Base Palette, 1 = Region Overrides
  ThemeRegionId _selectedRegion = ThemeRegionId.header;
  int _idCounter = 0;

  @override
  void initState() {
    super.initState();
    _selectedThemeId = widget.state.draftSettings.themeMode;
    _syncEditorToSelection();
  }

  @override
  void dispose() {
    _listScrollController.dispose();
    _editorScrollController.dispose();
    _nameController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<AppColorTheme> _filterAndSort(List<AppColorTheme> items) {
    final query = _searchQuery.trim().toLowerCase();
    final filtered = query.isEmpty
        ? List<AppColorTheme>.of(items)
        : items.where((t) => t.name.toLowerCase().contains(query)).toList();
    filtered.sort((a, b) {
      final cmp = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      return _sortDescending ? -cmp : cmp;
    });
    return filtered;
  }

  bool get _isSelectedSystem => SystemThemeIds.isSystemTheme(_selectedThemeId);
  bool get _isSelectedPreset => BuiltInColorThemes.findById(_selectedThemeId) != null;
  bool get _isSelectedCustom => !_isSelectedSystem && !_isSelectedPreset;

  AppColorTheme _snapshotSystemTheme(String systemId, {required String newId, required String newName}) {
    final seed = Color(widget.state.draftSettings.accentColor);
    final mode = AppTheme.parseThemeMode(systemId);
    final (:light, :dark) = buildAppThemes(seedColor: seed, themeMode: mode);
    final isDark = systemId == SystemThemeIds.dark ||
        (systemId == SystemThemeIds.system && MediaQuery.platformBrightnessOf(context) == Brightness.dark);
    final resolved = isDark ? dark : light;
    final semantic = resolved.extension<SemanticColors>()!;
    return AppColorTheme.fromThemeData(
      id: newId,
      name: newName,
      themeData: resolved,
      executeColor: semantic.successButton,
      infoColor: semantic.infoButton,
      dangerColor: semantic.warningButton,
      installedTint: semantic.installedItemTint,
    );
  }

  AppColorTheme _resolveDisplayTheme() {
    if (_editingDraft != null) return _editingDraft!;
    final found = widget.state.findColorThemeById(_selectedThemeId);
    if (found != null) return found;
    return _snapshotSystemTheme(
      _selectedThemeId,
      newId: _selectedThemeId,
      newName: _systemDisplayName(_selectedThemeId),
    );
  }

  String _systemDisplayName(String id) {
    switch (id) {
      case SystemThemeIds.light:
        return 'Light Mode';
      case SystemThemeIds.dark:
        return 'Dark Mode';
      default:
        return 'Default';
    }
  }

  void _syncEditorToSelection() {
    final found = widget.state.findColorThemeById(_selectedThemeId);
    if (found != null && !found.isBuiltIn) {
      _editingDraft = found;
      _baselineTheme = found;
      _nameController.text = found.name;
    } else if (found != null) {
      _editingDraft = found;
      _baselineTheme = null;
      _nameController.text = found.name;
    } else {
      _editingDraft = null;
      _baselineTheme = null;
      _nameController.text = _systemDisplayName(_selectedThemeId);
    }
    _hasUnsavedEdits = false;
  }

  static Color? _contrastBackgroundForSlot(String keyName, AppColorTheme t) {
    switch (keyName) {
      case 'primaryText':
      case 'secondaryText':
        return Color(t.pageBackground);
      case 'titleBarText':
        return Color(t.titleBarBackground);
      case 'actionBarTitleText':
      case 'actionBarSubtitleText':
        return Color(t.actionBarBackground);
      case 'statusBarText':
        return Color(t.statusBarBackground);
      case 'itemTitleText':
      case 'itemDescriptionText':
      case 'itemMetaText':
      case 'disabledText':
        return Color(t.cardBackground);
      case 'selectedItemText':
      case 'selectedItemSecondaryText':
        return Color(t.selectedItemBackground);
      case 'buttonText':
        return Color(t.buttonNormal);
      case 'windowMinimizeIcon':
        return Color(t.windowMinimizeBackground);
      case 'windowMaximizeIcon':
        return Color(t.windowMaximizeBackground);
      case 'windowCloseIcon':
        return Color(t.windowCloseBackground);
      default:
        return null;
    }
  }

  static double _contrastRatio(Color a, Color b) {
    final l1 = a.computeLuminance();
    final l2 = b.computeLuminance();
    final lighter = l1 > l2 ? l1 : l2;
    final darker = l1 > l2 ? l2 : l1;
    return (lighter + 0.05) / (darker + 0.05);
  }

  void _resetSlotToBaseline(_ColorSlotSpec slot) {
    if (!_isSelectedCustom || _editingDraft == null || _baselineTheme == null) return;
    final savedValue = slot.getter(_baselineTheme!);
    setState(() {
      _editingDraft = slot.setter(_editingDraft!, savedValue);
      _hasUnsavedEdits = _editingDraft != _baselineTheme || _nameController.text.trim() != _baselineTheme!.name;
    });
  }

  String _generateCustomId() {
    _idCounter++;
    return 'custom_${DateTime.now().microsecondsSinceEpoch}_$_idCounter';
  }

  String _uniqueThemeName(String baseName) {
    final existing = {
      'Default',
      'Light Mode',
      'Dark Mode',
      ...BuiltInColorThemes.all.map((t) => t.name),
      ...widget.state.customThemes.map((t) => t.name),
    };
    if (!existing.contains(baseName)) return baseName;
    int suffix = 2;
    while (existing.contains('$baseName $suffix')) {
      suffix++;
    }
    return '$baseName $suffix';
  }

  void _selectTheme(String id) {
    if (id == _selectedThemeId) return;
    setState(() {
      _selectedThemeId = id;
      _syncEditorToSelection();
    });
  }

  Future<void> _handleCreateNew() async {
    final base = BuiltInColorThemes.lightPresets.first;
    final created = base.copyWith(
      id: _generateCustomId(),
      name: _uniqueThemeName('Custom Theme'),
      isBuiltIn: false,
      isDarkGroup: false,
    );
    await widget.state.saveCustomTheme(created);
    if (!mounted) return;
    setState(() {
      _selectedThemeId = created.id;
      _editingDraft = created;
      _nameController.text = created.name;
      _hasUnsavedEdits = false;
    });
  }

  Future<void> _handleCopySelected() async {
    final newId = _generateCustomId();
    final AppColorTheme copied;
    if (_isSelectedSystem) {
      final baseName = _systemDisplayName(_selectedThemeId);
      copied = _snapshotSystemTheme(
        _selectedThemeId,
        newId: newId,
        newName: _uniqueThemeName('$baseName Copy'),
      );
    } else {
      final source = _editingDraft ?? widget.state.findColorThemeById(_selectedThemeId) ?? BuiltInColorThemes.lightPresets.first;
      copied = source.copyWith(
        id: newId,
        name: _uniqueThemeName('${source.name} Copy'),
        isBuiltIn: false,
      );
    }

    await widget.state.saveCustomTheme(copied);
    if (!mounted) return;
    setState(() {
      _selectedThemeId = copied.id;
      _editingDraft = copied;
      _baselineTheme = copied;
      _nameController.text = copied.name;
      _hasUnsavedEdits = false;
    });
  }

  Future<void> _handleExportSelected() async {
    final current = _resolveDisplayTheme();
    final safeName = current.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '');
    await showDialog<void>(
      context: context,
      builder: (context) => JsonExportDialog(
        title: 'Export Color Theme',
        jsonData: current.toJson(),
        defaultFileName: '${safeName.isEmpty ? 'theme' : safeName}.json',
      ),
    );
  }

  Future<void> _handleImportTheme() async {
    final json = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const JsonImportDialog(title: 'Import Color Theme'),
    );
    if (json == null || !mounted) return;
    final parsed = AppColorTheme.fromJson(json);
    final imported = parsed.copyWith(
      id: _generateCustomId(),
      name: _uniqueThemeName(parsed.name),
      isBuiltIn: false,
    );
    await widget.state.saveCustomTheme(imported);
    if (!mounted) return;
    setState(() {
      _selectedThemeId = imported.id;
      _editingDraft = imported;
      _baselineTheme = imported;
      _nameController.text = imported.name;
      _hasUnsavedEdits = false;
    });
  }

  Future<void> _handleDeleteSelected() async {
    if (!_isSelectedCustom) return;
    final currentName = _editingDraft?.name ?? 'this theme';
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Custom Theme'),
        content: Text('Are you sure you want to permanently delete "$currentName"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: Text(l10nOf(context).btnDelete)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await widget.state.deleteCustomTheme(_selectedThemeId);
    if (!mounted) return;
    setState(() {
      _selectedThemeId = widget.state.draftSettings.themeMode;
      _syncEditorToSelection();
    });
  }

  Future<bool> _handleSaveEdits() async {
    if (!_isSelectedCustom || _editingDraft == null) return true;
    final trimmedName = _nameController.text.trim();
    if (trimmedName.isEmpty) return false;
    final updated = _editingDraft!.copyWith(
      name: trimmedName,
      isBuiltIn: false,
      isDarkGroup: _editingDraft!.effectiveBrightness == Brightness.dark,
    );
    await widget.state.saveCustomTheme(updated);
    if (!mounted) return true;
    setState(() {
      _editingDraft = updated;
      _hasUnsavedEdits = false;
    });
    return true;
  }

  Future<void> _handleUseSelectedTheme() async {
    if (_isSelectedCustom && _hasUnsavedEdits) {
      final saved = await _handleSaveEdits();
      if (!saved || !mounted) return;
    }
    widget.state.updateDraftSettings(themeMode: _selectedThemeId);
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _pickColorForRegionSlot({
    required String label,
    required Color currentColor,
    required RegionColorPalette Function(RegionColorPalette current, int colorValue) updater,
  }) async {
    if (!_isSelectedCustom || _editingDraft == null) return;
    final picked = await showDialog<Color>(
      context: context,
      builder: (context) => ColorPickerDialog(
        title: '${_selectedRegion.label} — $label',
        initialColor: currentColor,
      ),
    );
    if (picked == null || !mounted) return;
    final existing = _editingDraft!.regionOverrides[_selectedRegion] ?? const RegionColorPalette();
    final updatedPalette = updater(existing, picked.toARGB32());
    final nextOverrides = Map<ThemeRegionId, RegionColorPalette>.from(_editingDraft!.regionOverrides);
    if (updatedPalette.isEmpty) {
      nextOverrides.remove(_selectedRegion);
    } else {
      nextOverrides[_selectedRegion] = updatedPalette;
    }
    setState(() {
      _editingDraft = _editingDraft!.copyWith(regionOverrides: nextOverrides);
      _hasUnsavedEdits = true;
    });
  }

  void _clearRegionColorSlot(RegionColorPalette Function(RegionColorPalette current) clearer) {
    if (!_isSelectedCustom || _editingDraft == null) return;
    final existing = _editingDraft!.regionOverrides[_selectedRegion];
    if (existing == null) return;
    final updated = clearer(existing);
    final nextOverrides = Map<ThemeRegionId, RegionColorPalette>.from(_editingDraft!.regionOverrides);
    if (updated.isEmpty) {
      nextOverrides.remove(_selectedRegion);
    } else {
      nextOverrides[_selectedRegion] = updated;
    }
    setState(() {
      _editingDraft = _editingDraft!.copyWith(regionOverrides: nextOverrides);
      _hasUnsavedEdits = true;
    });
  }

  void _resetSelectedRegionColors() {
    if (!_isSelectedCustom || _editingDraft == null) return;
    if (!_editingDraft!.regionOverrides.containsKey(_selectedRegion)) return;
    final nextOverrides = Map<ThemeRegionId, RegionColorPalette>.from(_editingDraft!.regionOverrides)
      ..remove(_selectedRegion);
    setState(() {
      _editingDraft = _editingDraft!.copyWith(regionOverrides: nextOverrides);
      _hasUnsavedEdits = true;
    });
  }

  Widget _buildRegionOverridesEditor(ThemeData theme, AppColorTheme displayTheme) {
    final override = displayTheme.regionOverrides[_selectedRegion] ?? const RegionColorPalette();
    final resolved = displayTheme.resolveRegion(_selectedRegion);

    final slots = <({
      String keyName,
      String label,
      String subtitle,
      Color resolvedColor,
      bool isOverridden,
      RegionColorPalette Function(RegionColorPalette, int) updater,
      RegionColorPalette Function(RegionColorPalette) clearer,
    })>[
      (
        keyName: 'surface1',
        label: 'Surface Color 1 (Primary)',
        subtitle: 'Solid fill or 1st gradient/pattern base color',
        resolvedColor: resolved.surface1,
        isOverridden: override.surface1 != null,
        updater: (p, c) => p.copyWith(surface1: c),
        clearer: (p) => p.copyWith(clearSurface1: true),
      ),
      (
        keyName: 'surface2',
        label: 'Surface Color 2 (Gradient / Pattern)',
        subtitle: '2nd gradient stop or pattern accent color (ignored if spare)',
        resolvedColor: resolved.surface2,
        isOverridden: override.surface2 != null,
        updater: (p, c) => p.copyWith(surface2: c),
        clearer: (p) => p.copyWith(clearSurface2: true),
      ),
      (
        keyName: 'surface3',
        label: 'Surface Color 3 (Gradient End)',
        subtitle: '3rd gradient stop color (ignored if spare)',
        resolvedColor: resolved.surface3,
        isOverridden: override.surface3 != null,
        updater: (p, c) => p.copyWith(surface3: c),
        clearer: (p) => p.copyWith(clearSurface3: true),
      ),
      (
        keyName: 'borderTop',
        label: 'Border Top Color',
        subtitle: 'Top edge border color for this region',
        resolvedColor: resolved.borderTop,
        isOverridden: override.borderTop != null,
        updater: (p, c) => p.copyWith(borderTop: c),
        clearer: (p) => p.copyWith(clearBorderTop: true),
      ),
      (
        keyName: 'borderRight',
        label: 'Border Right Color',
        subtitle: 'Right edge border color for this region',
        resolvedColor: resolved.borderRight,
        isOverridden: override.borderRight != null,
        updater: (p, c) => p.copyWith(borderRight: c),
        clearer: (p) => p.copyWith(clearBorderRight: true),
      ),
      (
        keyName: 'borderBottom',
        label: 'Border Bottom Color',
        subtitle: 'Bottom edge border color for this region',
        resolvedColor: resolved.borderBottom,
        isOverridden: override.borderBottom != null,
        updater: (p, c) => p.copyWith(borderBottom: c),
        clearer: (p) => p.copyWith(clearBorderBottom: true),
      ),
      (
        keyName: 'borderLeft',
        label: 'Border Left Color',
        subtitle: 'Left edge border color for this region',
        resolvedColor: resolved.borderLeft,
        isOverridden: override.borderLeft != null,
        updater: (p, c) => p.copyWith(borderLeft: c),
        clearer: (p) => p.copyWith(clearBorderLeft: true),
      ),
      (
        keyName: 'auxiliary',
        label: 'Auxiliary / Separator / Accent Color',
        subtitle: 'Bottom separator outline (header), focus accent, or indicator bar',
        resolvedColor: resolved.auxiliary,
        isOverridden: override.auxiliary != null,
        updater: (p, c) => p.copyWith(auxiliary: c),
        clearer: (p) => p.copyWith(clearAuxiliary: true),
      ),
      (
        keyName: 'text',
        label: 'Region Primary Text Color',
        subtitle: 'Main title / label text inside this region',
        resolvedColor: resolved.text,
        isOverridden: override.text != null,
        updater: (p, c) => p.copyWith(text: c),
        clearer: (p) => p.copyWith(clearText: true),
      ),
      (
        keyName: 'subText',
        label: 'Region Secondary / Sub-Text Color',
        subtitle: 'Subtitles, hints, and secondary labels inside this region',
        resolvedColor: resolved.subText,
        isOverridden: override.subText != null,
        updater: (p, c) => p.copyWith(subText: c),
        clearer: (p) => p.copyWith(clearSubText: true),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Region:', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
            const SizedBox(width: 10),
            AppDropdown<ThemeRegionId>(
              key: const Key('theme_manager_region_dropdown'),
              width: 240,
              triggerHeight: 32,
              fontSize: 13,
              value: _selectedRegion,
              items: [
                for (final r in ThemeRegionId.values)
                  AppDropdownOption(
                    value: r,
                    label: r.label,
                    trailingText: displayTheme.regionOverrides.containsKey(r) ? 'Custom' : 'Base',
                  ),
              ],
              onChanged: (r) => setState(() => _selectedRegion = r),
            ),
            const Spacer(),
            if (_isSelectedCustom && !override.isEmpty)
              OutlinedButton.icon(
                key: const Key('theme_manager_reset_region_button'),
                onPressed: _resetSelectedRegionColors,
                icon: const Icon(Icons.restart_alt, size: 15),
                label: const Text('Reset to Inherited Base'),
                style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8.0),
            border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
          ),
          child: Column(
            children: [
              for (int i = 0; i < slots.length; i++) ...[
                InkWell(
                  key: Key('region_color_slot_${_selectedRegion.name}_${slots[i].keyName}'),
                  onTap: _isSelectedCustom
                      ? () => _pickColorForRegionSlot(
                            label: slots[i].label,
                            currentColor: slots[i].resolvedColor,
                            updater: slots[i].updater,
                          )
                      : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                    child: Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: slots[i].resolvedColor,
                            borderRadius: BorderRadius.circular(5.0),
                            border: Border.all(color: theme.dividerColor),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      slots[i].label,
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    slots[i].isOverridden ? '(Custom)' : '(Inherited)',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: slots[i].isOverridden
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                slots[i].subtitle,
                                style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '#${(slots[i].resolvedColor.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11.5,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (_isSelectedCustom && slots[i].isOverridden) ...[
                          const SizedBox(width: 6),
                          IconButton(
                            icon: const Icon(Icons.close, size: 15),
                            tooltip: 'Inherit from Base',
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                            onPressed: () => _clearRegionColorSlot(slots[i].clearer),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (i < slots.length - 1)
                  Divider(height: 1, thickness: 0.5, color: theme.dividerColor.withValues(alpha: 0.45)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickColorForSlot(_ColorSlotSpec slot) async {
    if (!_isSelectedCustom || _editingDraft == null) return;
    final initial = Color(slot.getter(_editingDraft!));
    final picked = await showDialog<Color>(
      context: context,
      builder: (context) => ColorPickerDialog(title: slot.label, initialColor: initial),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _editingDraft = slot.setter(_editingDraft!, picked.toARGB32());
      _hasUnsavedEdits = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final theme = Theme.of(context);
    final displayTheme = _resolveDisplayTheme();
    final canSave = _isSelectedCustom && _hasUnsavedEdits && _nameController.text.trim().isNotEmpty;

    return DraggableDialogFrame(
      child: Dialog(
        child: SizedBox(
          width: (size.width * 0.86).clamp(720.0, 1120.0),
          height: (size.height * 0.85).clamp(540.0, 840.0),
          child: Column(
            children: [
              // --- Header ---
              DraggableDialogHeader(
                child: Padding(
                  padding: const EdgeInsets.only(left: 16.0, right: 8.0, top: 8.0, bottom: 4.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(l10nOf(context).dialogManageColorThemesTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                    ],
                  ),
                ),
              ),
            const Divider(height: 1),

            // --- Master / Detail Body ---
            Expanded(
              child: Row(
                children: [
                  // --- Left Sidebar: Theme List & Actions ---
                  SizedBox(
                    width: 260,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Row(
                            children: [
                              for (final action in [
                                (
                                  key: ThemeManagerDialog.newThemeButtonKey,
                                  icon: Icons.add,
                                  tooltip: 'New custom theme',
                                  onPressed: _handleCreateNew,
                                ),
                                (
                                  key: ThemeManagerDialog.copyThemeButtonKey,
                                  icon: Icons.copy,
                                  tooltip: 'Copy selected theme',
                                  onPressed: _handleCopySelected,
                                ),
                                (
                                  key: ThemeManagerDialog.deleteThemeButtonKey,
                                  icon: Icons.delete_outline,
                                  tooltip: _isSelectedCustom ? 'Delete theme' : 'Built-in themes cannot be deleted',
                                  onPressed: _isSelectedCustom ? _handleDeleteSelected : null,
                                ),
                                (
                                  key: const Key('theme_manager_import_button'),
                                  icon: Icons.download_outlined,
                                  tooltip: 'Import theme JSON',
                                  onPressed: _handleImportTheme,
                                ),
                                (
                                  key: const Key('theme_manager_export_button'),
                                  icon: Icons.upload_outlined,
                                  tooltip: 'Export theme JSON',
                                  onPressed: _handleExportSelected,
                                ),
                              ]) ...[
                                Expanded(
                                  child: Tooltip(
                                    message: action.tooltip,
                                    child: SizedBox(
                                      height: 32,
                                      child: OutlinedButton(
                                        key: action.key,
                                        onPressed: action.onPressed,
                                        style: OutlinedButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          minimumSize: Size.zero,
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        child: Icon(action.icon, size: 17),
                                      ),
                                    ),
                                  ),
                                ),
                                if (action.key != const Key('theme_manager_export_button')) const SizedBox(width: 5),
                              ],
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10.0, 0.0, 6.0, 8.0),
                          child: Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 30,
                                  child: TextField(
                                    key: const Key('theme_manager_search_field'),
                                    controller: _searchController,
                                    style: const TextStyle(fontSize: 12),
                                    decoration: InputDecoration(
                                      hintText: 'Filter themes...',
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                      prefixIcon: const Icon(Icons.search, size: 15),
                                      prefixIconConstraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                                      suffixIcon: _searchQuery.isNotEmpty
                                          ? IconButton(
                                              icon: const Icon(Icons.clear, size: 14),
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                                              onPressed: () {
                                                _searchController.clear();
                                                setState(() => _searchQuery = '');
                                              },
                                            )
                                          : null,
                                    ),
                                    onChanged: (v) => setState(() => _searchQuery = v),
                                  ),
                                ),
                              ),
                              IconButton(
                                key: const Key('theme_manager_sort_toggle'),
                                tooltip: _sortDescending ? 'Sorted Z → A (click for A → Z)' : 'Sorted A → Z (click for Z → A)',
                                icon: Icon(_sortDescending ? Icons.arrow_downward : Icons.arrow_upward, size: 16),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => setState(() => _sortDescending = !_sortDescending),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: AppScrollbar(
                            controller: _listScrollController,
                            child: ListView(
                              controller: _listScrollController,
                              padding: const EdgeInsets.symmetric(vertical: 6.0),
                              children: () {
                                final q = _searchQuery.trim().toLowerCase();
                                final showDefault = q.isEmpty || 'default'.contains(q);
                                final showLight = q.isEmpty || 'light mode'.contains(q);
                                final showDark = q.isEmpty || 'dark mode'.contains(q);
                                final lightList = _filterAndSort(BuiltInColorThemes.lightPresets);
                                final darkList = _filterAndSort(BuiltInColorThemes.darkPresets);
                                final classicList = _filterAndSort(BuiltInColorThemes.classicPresets);
                                final customList = _filterAndSort(widget.state.customThemes);
                                return <Widget>[
                                  if (showDefault || showLight || showDark) ...[
                                    const _ThemeGroupHeader(title: 'System (Read-Only)'),
                                    if (showDefault)
                                      _ThemeListTile(
                                        id: SystemThemeIds.system,
                                        label: 'Default',
                                        isSelected: _selectedThemeId == SystemThemeIds.system,
                                        isReadOnly: true,
                                        onTap: () => _selectTheme(SystemThemeIds.system),
                                      ),
                                    if (showLight)
                                      _ThemeListTile(
                                        id: SystemThemeIds.light,
                                        label: 'Light Mode',
                                        isSelected: _selectedThemeId == SystemThemeIds.light,
                                        isReadOnly: true,
                                        onTap: () => _selectTheme(SystemThemeIds.light),
                                      ),
                                    if (showDark)
                                      _ThemeListTile(
                                        id: SystemThemeIds.dark,
                                        label: 'Dark Mode',
                                        isSelected: _selectedThemeId == SystemThemeIds.dark,
                                        isReadOnly: true,
                                        onTap: () => _selectTheme(SystemThemeIds.dark),
                                      ),
                                  ],
                                  if (lightList.isNotEmpty) ...[
                                    const _ThemeGroupHeader(title: 'Light Presets (Read-Only)'),
                                    for (final preset in lightList)
                                      _ThemeListTile(
                                        id: preset.id,
                                        label: preset.name,
                                        isSelected: _selectedThemeId == preset.id,
                                        isReadOnly: true,
                                        previewTheme: preset,
                                        onTap: () => _selectTheme(preset.id),
                                      ),
                                  ],
                                  if (darkList.isNotEmpty) ...[
                                    const _ThemeGroupHeader(title: 'Dark Presets (Read-Only)'),
                                    for (final preset in darkList)
                                      _ThemeListTile(
                                        id: preset.id,
                                        label: preset.name,
                                        isSelected: _selectedThemeId == preset.id,
                                        isReadOnly: true,
                                        previewTheme: preset,
                                        onTap: () => _selectTheme(preset.id),
                                      ),
                                  ],
                                  if (classicList.isNotEmpty) ...[
                                    const _ThemeGroupHeader(title: 'Classic & OS Presets (Read-Only)'),
                                    for (final preset in classicList)
                                      _ThemeListTile(
                                        id: preset.id,
                                        label: preset.name,
                                        isSelected: _selectedThemeId == preset.id,
                                        isReadOnly: true,
                                        previewTheme: preset,
                                        onTap: () => _selectTheme(preset.id),
                                      ),
                                  ],
                                  if (q.isEmpty || customList.isNotEmpty) ...[
                                    const _ThemeGroupHeader(title: 'My Custom Themes'),
                                    if (customList.isEmpty)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
                                        child: Text(
                                          'Click New or Copy any theme to create your own.',
                                          style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurfaceVariant),
                                        ),
                                      ),
                                    for (final custom in customList)
                                      _ThemeListTile(
                                        id: custom.id,
                                        label: custom.name,
                                        isSelected: _selectedThemeId == custom.id,
                                        isReadOnly: false,
                                        previewTheme: custom,
                                        onTap: () => _selectTheme(custom.id),
                                      ),
                                  ],
                                ];
                              }(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  VerticalDivider(width: 1, thickness: 1, color: theme.dividerColor),

                  // --- Right Pane: Theme Details, Preview Toggle & Color Slots ---
                  Expanded(
                    child: Column(
                      children: [
                        // Name & Live Preview Checkbox Bar
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  key: ThemeManagerDialog.themeNameInputKey,
                                  controller: _nameController,
                                  enabled: _isSelectedCustom,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    labelText: _isSelectedCustom ? 'Theme Name' : 'Theme Name (Read-Only)',
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6.0)),
                                  ),
                                  onChanged: (_) => setState(() => _hasUnsavedEdits = true),
                                ),
                              ),
                              const SizedBox(width: 16),
                              InkWell(
                                onTap: () => setState(() => _showLivePreview = !_showLivePreview),
                                borderRadius: BorderRadius.circular(6.0),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 4.0),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Checkbox(
                                        key: ThemeManagerDialog.livePreviewToggleKey,
                                        value: _showLivePreview,
                                        onChanged: (v) => setState(() => _showLivePreview = v ?? false),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      const Text('Compact Live Preview', style: TextStyle(fontSize: 13)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        if (!_isSelectedCustom)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 8.0),
                            padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(6.0),
                              border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
                            ),
                            child: Text(
                              _isSelectedSystem
                                  ? 'Built-in system theme (uses Settings Accent Color). Click Copy to create an editable exact-color copy.'
                                  : 'Built-in preset theme (read-only). Click Copy to create an editable custom copy.',
                              style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                            ),
                          ),

                        if (_showLivePreview)
                          Padding(
                            padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 10.0),
                            child: _CompactThemeLivePreview(
                              key: ThemeManagerDialog.livePreviewCardKey,
                              theme: displayTheme,
                            ),
                          ),

                        const Divider(height: 1),

                        // Section Mode Switcher: Base Palette vs Per-Region Overrides
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                ChoiceChip(
                                  key: const Key('theme_manager_tab_base'),
                                  label: Text(l10nOf(context).tabBasePalette),
                                  selected: _editorTabIndex == 0,
                                  onSelected: (_) => setState(() => _editorTabIndex = 0),
                                  visualDensity: VisualDensity.compact,
                                ),
                                ChoiceChip(
                                  key: const Key('theme_manager_tab_regions'),
                                  label: Text(
                                    displayTheme.regionOverrides.isEmpty
                                        ? '${l10nOf(context).tabRegionOverrides} (${ThemeRegionId.values.length})'
                                        : '${l10nOf(context).tabRegionOverrides} (${displayTheme.regionOverrides.length})',
                                  ),
                                  selected: _editorTabIndex == 1,
                                  onSelected: (_) => setState(() => _editorTabIndex = 1),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                            ),
                          ),
                        ),

                        const Divider(height: 1),

                        // Categorized Color Slots / Region Overrides
                        Expanded(
                          child: AppScrollbar(
                            controller: _editorScrollController,
                            child: SingleChildScrollView(
                              controller: _editorScrollController,
                              padding: const EdgeInsets.all(16.0),
                              child: _editorTabIndex == 1
                                  ? _buildRegionOverridesEditor(theme, displayTheme)
                                  : Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        for (final group in _slotGroups) ...[
                                          Text(group.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 8),
                                          Container(
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(8.0),
                                              border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
                                            ),
                                            child: Column(
                                              children: [
                                                for (int i = 0; i < group.slots.length; i++) ...[
                                                  () {
                                                    final slot = group.slots[i];
                                                    final fg = Color(slot.getter(displayTheme));
                                                    final bg = _contrastBackgroundForSlot(slot.keyName, displayTheme);
                                                    final ratio = bg != null ? _contrastRatio(fg, bg) : null;
                                                    final canReset = _isSelectedCustom &&
                                                        _baselineTheme != null &&
                                                        slot.getter(displayTheme) != slot.getter(_baselineTheme!);
                                                    return _ColorSlotRow(
                                                      slot: slot,
                                                      color: fg,
                                                      editable: _isSelectedCustom,
                                                      contrastRatio: ratio,
                                                      onReset: canReset ? () => _resetSlotToBaseline(slot) : null,
                                                      onTap: () => _pickColorForSlot(slot),
                                                    );
                                                  }(),
                                                  if (i < group.slots.length - 1)
                                                    Divider(height: 1, thickness: 0.5, color: theme.dividerColor.withValues(alpha: 0.45)),
                                                ],
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                        ],
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // --- Footer ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _hasUnsavedEdits
                          ? 'Unsaved changes to "${_nameController.text.trim()}"'
                          : 'Exact colors are applied without light/dark modification.',
                      style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_isSelectedCustom) ...[
                        OutlinedButton.icon(
                          key: ThemeManagerDialog.saveThemeButtonKey,
                          onPressed: canSave ? _handleSaveEdits : null,
                          icon: const Icon(Icons.save_outlined, size: 16),
                          label: Text(l10nOf(context).themeSave),
                        ),
                        const SizedBox(width: 8),
                      ],
                      ElevatedButton.icon(
                        key: ThemeManagerDialog.useThemeButtonKey,
                        onPressed: (!_isSelectedCustom || _nameController.text.trim().isNotEmpty)
                            ? _handleUseSelectedTheme
                            : null,
                        icon: const Icon(Icons.check, size: 16),
                        label: Text(_hasUnsavedEdits ? l10nOf(context).themeSaveAndUse : l10nOf(context).themeUseTheme),
                      ),
                      const SizedBox(width: 8),
                      TextButton(onPressed: () => Navigator.pop(context), child: Text(l10nOf(context).btnClose)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _ThemeGroupHeader extends StatelessWidget {
  final String title;
  const _ThemeGroupHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 12.0, right: 12.0, top: 10.0, bottom: 4.0),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.6,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _ThemeListTile extends StatelessWidget {
  final String id;
  final String label;
  final bool isSelected;
  final bool isReadOnly;
  final AppColorTheme? previewTheme;
  final VoidCallback onTap;

  const _ThemeListTile({
    required this.id,
    required this.label,
    required this.isSelected,
    required this.isReadOnly,
    this.previewTheme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = isSelected ? theme.colorScheme.primaryContainer : Colors.transparent;
    final fg = isSelected ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onSurface;

    return InkWell(
      key: Key('theme_list_item_$id'),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 7.0),
        color: bg,
        child: Row(
          children: [
            if (previewTheme != null) ...[
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: Color(previewTheme!.pageBackground),
                  borderRadius: const BorderRadius.horizontal(left: Radius.circular(3)),
                  border: Border.all(color: Color(previewTheme!.outlineColor), width: 0.8),
                ),
              ),
              Container(
                width: 10,
                height: 14,
                decoration: BoxDecoration(
                  color: Color(previewTheme!.accentColor),
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(3)),
                  border: Border.all(color: Color(previewTheme!.outlineColor), width: 0.8),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 13, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal, color: fg),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isReadOnly) Icon(Icons.lock_outline, size: 13, color: fg.withValues(alpha: 0.6)),
          ],
        ),
      ),
    );
  }
}

class _ColorSlotRow extends StatelessWidget {
  final _ColorSlotSpec slot;
  final Color color;
  final bool editable;
  final double? contrastRatio;
  final VoidCallback? onReset;
  final VoidCallback onTap;

  const _ColorSlotRow({
    required this.slot,
    required this.color,
    required this.editable,
    this.contrastRatio,
    this.onReset,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      key: Key('theme_color_slot_${slot.keyName}'),
      onTap: editable ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(slot.label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                      ),
                      if (contrastRatio != null) ...[
                        const SizedBox(width: 6),
                        _ContrastBadge(ratio: contrastRatio!),
                      ],
                    ],
                  ),
                  Text(slot.subtitle, style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            if (onReset != null) ...[
              IconButton(
                key: Key('theme_color_slot_reset_${slot.keyName}'),
                tooltip: 'Reset ${slot.label} to saved color',
                icon: const Icon(Icons.undo, size: 15),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                onPressed: onReset,
              ),
              const SizedBox(width: 4),
            ],
            const SizedBox(width: 8),
            Text(
              ColorPickerDialog.formatHex(color),
              style: TextStyle(fontSize: 12, fontFamily: 'monospace', color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(width: 10),
            Tooltip(
              message: editable ? 'Pick color for ${slot.label}' : 'Copy theme to customize colors',
              child: Container(
                width: 28,
                height: 22,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4.0),
                  border: Border.all(color: theme.dividerColor, width: 1.0),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContrastBadge extends StatelessWidget {
  final double ratio;
  const _ContrastBadge({required this.ratio});

  @override
  Widget build(BuildContext context) {
    final Color fg;
    final Color bg;
    final String tip;
    if (ratio >= 4.5) {
      fg = const Color(0xFF166534);
      bg = const Color(0xFFDCFCE7);
      tip = 'Good contrast (${ratio.toStringAsFixed(1)}:1, WCAG AA)';
    } else if (ratio >= 3.0) {
      fg = const Color(0xFF92400E);
      bg = const Color(0xFFFEF3C7);
      tip = 'Moderate contrast (${ratio.toStringAsFixed(1)}:1, AA Large only)';
    } else {
      fg = const Color(0xFF991B1B);
      bg = const Color(0xFFFEE2E2);
      tip = 'Low contrast (${ratio.toStringAsFixed(1)}:1, may be hard to read)';
    }
    return Tooltip(
      message: tip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: fg.withValues(alpha: 0.3), width: 0.7),
        ),
        child: Text(
          '${ratio.toStringAsFixed(1)}:1',
          style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: fg),
        ),
      ),
    );
  }
}

/// Compact live UI preview inside the Theme Manager dialog using exact unmodified theme colors.
class _CompactThemeLivePreview extends StatelessWidget {
  final AppColorTheme theme;

  const _CompactThemeLivePreview({super.key, required this.theme});

  @override
  Widget build(BuildContext context) {
    final titleBarBg = Color(theme.titleBarBackground);
    final actionBarBg = Color(theme.actionBarBackground);
    final windowBorder = Color(theme.windowBorderColor);
    final minBg = Color(theme.windowMinimizeBackground);
    final minIcon = Color(theme.windowMinimizeIcon);
    final maxBg = Color(theme.windowMaximizeBackground);
    final maxIcon = Color(theme.windowMaximizeIcon);
    final closeBg = Color(theme.windowCloseBackground);
    final closeIcon = Color(theme.windowCloseIcon);
    final pageBg = Color(theme.pageBackground);
    final cardBg = Color(theme.cardBackground);
    final fieldBg = Color(theme.fieldBackground);
    final statusBg = Color(theme.statusBarBackground);
    final primaryText = Color(theme.primaryText);
    final secondaryText = Color(theme.secondaryText);
    final outline = Color(theme.outlineColor);
    final accent = Color(theme.accentColor);
    final selectedBg = Color(theme.selectedItemBackground);
    final selectedText = Color(theme.selectedItemText);
    final installedTint = Color(theme.installedItemTint);
    final thumb = Color(theme.scrollbarThumb);
    final btnNormal = Color(theme.buttonNormal);
    final btnHover = Color(theme.buttonHover);
    final btnPressed = Color(theme.buttonPressed);
    final btnToggled = Color(theme.buttonToggled);
    final btnText = Color(theme.buttonText);

    Widget miniBtn(String text, Color bg, Color fg) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: outline, width: 0.9),
        ),
        child: Text(text, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: fg)),
      );
    }

    Widget frameBtn(IconData icon, Color bg, Color fg) {
      return Container(
        width: 20,
        height: 18,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Icon(icon, size: 11, color: fg),
      );
    }

    Color contrastOn(Color bg) => bg.computeLuminance() > 0.5 ? Colors.black : Colors.white;

    return Container(
      decoration: BoxDecoration(
        color: pageBg,
        borderRadius: BorderRadius.circular(6.0),
        border: Border.all(color: windowBorder, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Mock Window Title Bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: titleBarBg,
              border: Border(bottom: BorderSide(color: outline, width: 0.8)),
            ),
            child: Row(
              children: [
                Text('FlatBag', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: primaryText)),
                const Spacer(),
                frameBtn(Icons.minimize, minBg, minIcon),
                const SizedBox(width: 3),
                frameBtn(Icons.crop_square, maxBg, maxIcon),
                const SizedBox(width: 3),
                frameBtn(Icons.close, closeBg, closeIcon),
              ],
            ),
          ),

          // Mock Action Buttons Bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: actionBarBg,
              border: Border(bottom: BorderSide(color: outline, width: 0.8)),
            ),
            child: Row(
              children: [
                Text(
                  'Selected App',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(theme.actionBarTitleText)),
                ),
                const Spacer(),
                miniBtn('Execute', Color(theme.actionExecuteColor), contrastOn(Color(theme.actionExecuteColor))),
                const SizedBox(width: 4),
                miniBtn('Details', Color(theme.actionInfoColor), contrastOn(Color(theme.actionInfoColor))),
                const SizedBox(width: 4),
                miniBtn('Uninstall', Color(theme.actionDangerColor), contrastOn(Color(theme.actionDangerColor))),
              ],
            ),
          ),

          // Mock Body + Scrollbar
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Search Field + Button States
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            width: 130,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: fieldBg,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(color: accent, width: 1.2),
                            ),
                            child: Text('Search apps...', style: TextStyle(fontSize: 10.5, color: secondaryText)),
                          ),
                          miniBtn('Normal', btnNormal, btnText),
                          miniBtn('Hover', btnHover, btnText),
                          miniBtn('Pressed', btnPressed, btnText),
                          miniBtn('Toggled', btnToggled, selectedText),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Cards Row (Normal, Selected, Installed)
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: cardBg,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: outline),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('App Card', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(theme.itemTitleText))),
                                  Text('Subtitle', style: TextStyle(fontSize: 9.5, color: Color(theme.itemMetaText))),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: selectedBg,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: accent, width: 1.2),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Selected', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: selectedText)),
                                  Text(
                                    'Active item',
                                    style: TextStyle(fontSize: 9.5, color: Color(theme.selectedItemSecondaryText)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: installedTint,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: outline),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Installed', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(theme.itemTitleText))),
                                  Text('Remote tint', style: TextStyle(fontSize: 9.5, color: Color(theme.itemMetaText))),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Mock Scrollbar Track + Thumb
                Container(
                  width: 10,
                  height: 76,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: actionBarBg,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: outline, width: 0.7),
                  ),
                  alignment: Alignment.topCenter,
                  child: Container(
                    width: 6,
                    height: 36,
                    decoration: BoxDecoration(color: thumb, borderRadius: BorderRadius.circular(3)),
                  ),
                ),
              ],
            ),
          ),

          // Mock Status Bar
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: statusBg,
              border: Border(top: BorderSide(color: outline, width: 1)),
            ),
            child: Text('Status bar — Ready', style: TextStyle(fontSize: 10, color: Color(theme.statusBarText))),
          ),
        ],
      ),
    );
  }
}
