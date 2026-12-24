import 'package:flutter/material.dart';

import '../l10n/l10n_helper.dart';
import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';
import '../state/home_state.dart';
import 'app_dropdown.dart';
import 'app_scrollbar.dart';
import 'json_transfer_dialog.dart';
import 'styled_dialog_shell.dart';
import 'styled_surface.dart';
import 'styled_window_title_bar.dart';

/// Popup dialog for browsing, copying, creating, editing, and deleting interface style themes.
/// Built-in style presets (Default + 10 OS/design styles) are read-only and copyable;
/// user-created/copied style themes are fully editable and deletable.
class StyleThemeManagerDialog extends StatefulWidget {
  final HomeState state;

  const StyleThemeManagerDialog({super.key, required this.state});

  @override
  State<StyleThemeManagerDialog> createState() => _StyleThemeManagerDialogState();
}

class _StyleThemeManagerDialogState extends State<StyleThemeManagerDialog> {
  static const String _noLinkedColorValue = '__none__';

  final ScrollController _sidebarScrollController = ScrollController();
  final ScrollController _editorScrollController = ScrollController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  late String _selectedId;
  late AppStyleTheme _draft;
  bool _isDirty = false;
  bool _isNewUnsaved = false;
  bool _showCompactPreview = false;
  bool _sortDescending = true;
  String _searchQuery = '';
  int _editorTabIndex = 0; // 0 = Global & Frame, 1 = Controls & Popups, 2 = Region Surface & Border
  ThemeRegionId _selectedRegion = ThemeRegionId.header;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.state.draftSettings.styleTheme;
    _loadSelection(_selectedId);
  }

  @override
  void dispose() {
    _sidebarScrollController.dispose();
    _editorScrollController.dispose();
    _nameController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<AppStyleTheme> _filterAndSort(List<AppStyleTheme> items) {
    final query = _searchQuery.trim().toLowerCase();
    final filtered = query.isEmpty
        ? List<AppStyleTheme>.of(items)
        : items.where((s) => s.name.toLowerCase().contains(query)).toList();
    filtered.sort((a, b) {
      final cmp = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      return _sortDescending ? -cmp : cmp;
    });
    return filtered;
  }

  bool get _isSelectedReadOnly => BuiltInStyleThemes.findById(_selectedId) != null;

  void _loadSelection(String styleId) {
    final resolved = widget.state.findStyleThemeById(styleId) ?? BuiltInStyleThemes.defaultStyle;
    _selectedId = resolved.id;
    _draft = resolved;
    _nameController.text = resolved.name;
    _isDirty = false;
    _isNewUnsaved = false;
  }

  void _selectStyle(String styleId) {
    setState(() {
      _loadSelection(styleId);
    });
  }

  Future<void> _exportSelectedStyle() async {
    final safeName = _draft.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '');
    await showDialog<void>(
      context: context,
      builder: (context) => JsonExportDialog(
        title: 'Export Style Theme',
        jsonData: _draft.toJson(),
        defaultFileName: '${safeName.isEmpty ? 'style' : safeName}.json',
      ),
    );
  }

  Future<void> _importStyle() async {
    final json = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const JsonImportDialog(title: 'Import Style Theme'),
    );
    if (json == null || !mounted) return;
    final parsed = AppStyleTheme.fromJson(json);
    final imported = parsed.copyWith(
      id: 'custom_style_${DateTime.now().microsecondsSinceEpoch}',
      name: parsed.name.trim().isEmpty ? 'Imported Style' : parsed.name.trim(),
      isBuiltIn: false,
    );
    await widget.state.saveCustomStyleTheme(imported);
    if (!mounted) return;
    setState(() {
      _loadSelection(imported.id);
    });
  }

  void _updateDraft(AppStyleTheme next) {
    if (_isSelectedReadOnly) return;
    setState(() {
      _draft = next;
      _isDirty = true;
    });
  }

  String _generateCustomId() => 'custom_style_${DateTime.now().microsecondsSinceEpoch}';

  void _updateRegionStyle(RegionStyleSpec nextSpec) {
    if (_isSelectedReadOnly) return;
    final nextMap = Map<ThemeRegionId, RegionStyleSpec>.from(_draft.regionStyles);
    nextMap[_selectedRegion] = nextSpec;
    _updateDraft(_draft.copyWith(regionStyles: nextMap));
  }

  void _resetSelectedRegionStyle() {
    if (_isSelectedReadOnly) return;
    if (!_draft.regionStyles.containsKey(_selectedRegion)) return;
    final nextMap = Map<ThemeRegionId, RegionStyleSpec>.from(_draft.regionStyles)..remove(_selectedRegion);
    _updateDraft(_draft.copyWith(regionStyles: nextMap));
  }

  List<Widget> _buildControlsAndPopupsTab() {
    return [
      _EditorGroupTitle('Input Controls'),
      _EnumDropdownRow<InputLabelPlacement>(
        dropdownKey: const Key('style_manager_input_label_placement'),
        label: 'Control Name Placement',
        subtitle: 'Place field labels on the border outline, above the field, or inline on the same line.',
        value: _draft.inputLabelPlacement,
        enabled: !_isSelectedReadOnly,
        items: [
          for (final p in InputLabelPlacement.values) AppDropdownOption(value: p, label: p.label),
        ],
        onChanged: (v) => _updateDraft(_draft.copyWith(inputLabelPlacement: v)),
      ),
      _EnumDropdownRow<InputSizeFactor>(
        dropdownKey: const Key('style_manager_input_size_factor'),
        label: 'Input Size Factor',
        subtitle: 'Controls height, vertical density, and font size for search and filter inputs.',
        value: _draft.inputSizeFactor,
        enabled: !_isSelectedReadOnly,
        items: [
          for (final s in InputSizeFactor.values) AppDropdownOption(value: s, label: s.label),
        ],
        onChanged: (v) => _updateDraft(_draft.copyWith(inputSizeFactor: v)),
      ),
      const SizedBox(height: 14),
      _EditorGroupTitle('Popups & Tabs'),
      _EnumDropdownRow<PopupTabStyle>(
        dropdownKey: const Key('style_manager_popup_tab_style'),
        label: 'Popup Tab Control Style',
        subtitle: 'Visual style for tabs inside App Details and modal dialogs.',
        value: _draft.popupTabStyle,
        enabled: !_isSelectedReadOnly,
        items: [
          for (final t in PopupTabStyle.values) AppDropdownOption(value: t, label: t.label),
        ],
        onChanged: (v) => _updateDraft(_draft.copyWith(popupTabStyle: v)),
      ),
      const SizedBox(height: 14),
      _EditorGroupTitle('Page Selector Control'),
      _EnumDropdownRow<PageSelectorStyle>(
        dropdownKey: const Key('style_manager_page_selector_style'),
        label: 'Sidebar Page Selector Style',
        subtitle: 'Visual style of the active view button in the left navigation rail.',
        value: _draft.pageSelectorStyle,
        enabled: !_isSelectedReadOnly,
        items: [
          for (final p in PageSelectorStyle.values) AppDropdownOption(value: p, label: p.label),
        ],
        onChanged: (v) => _updateDraft(_draft.copyWith(pageSelectorStyle: v)),
      ),
    ];
  }

  List<Widget> _buildRegionSurfaceAndBorderTab() {
    final spec = _draft.resolveRegion(_selectedRegion);
    final hasOverride = _draft.regionStyles.containsKey(_selectedRegion);
    final surface = spec.surface;
    final border = spec.border;
    const inheritShapeVal = '__inherit__';

    return [
      Row(
        children: [
          const Text('Region:', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
          const SizedBox(width: 10),
          AppDropdown<ThemeRegionId>(
            key: const Key('style_manager_region_dropdown'),
            width: 240,
            triggerHeight: 32,
            fontSize: 13,
            value: _selectedRegion,
            items: [
              for (final r in ThemeRegionId.values)
                AppDropdownOption(
                  value: r,
                  label: r.label,
                  trailingText: _draft.regionStyles.containsKey(r) ? 'Custom' : 'Auto',
                ),
            ],
            onChanged: (r) => setState(() => _selectedRegion = r),
          ),
          const Spacer(),
          if (!_isSelectedReadOnly && hasOverride)
            OutlinedButton.icon(
              key: const Key('style_manager_reset_region_button'),
              onPressed: _resetSelectedRegionStyle,
              icon: const Icon(Icons.restart_alt, size: 15),
              label: const Text('Reset Region'),
              style: OutlinedButton.styleFrom(visualDensity: VisualDensity.compact),
            ),
        ],
      ),
      const SizedBox(height: 14),
      _EditorGroupTitle('Surface Rendering'),
      _EnumDropdownRow<SurfaceFillType>(
        dropdownKey: const Key('style_manager_region_surface_type'),
        label: 'Surface Type',
        value: surface.type,
        enabled: !_isSelectedReadOnly,
        items: [
          for (final t in SurfaceFillType.values) AppDropdownOption(value: t, label: t.label),
        ],
        onChanged: (v) => _updateRegionStyle(spec.copyWith(surface: surface.copyWith(type: v))),
      ),
      if (surface.type == SurfaceFillType.linearGradient ||
          surface.type == SurfaceFillType.radialGradient ||
          surface.type == SurfaceFillType.glossy ||
          surface.type == SurfaceFillType.glass ||
          surface.type == SurfaceFillType.brushedMetal) ...[
        _EnumDropdownRow<SurfaceGradientDirection>(
          label: 'Gradient Direction',
          value: surface.direction,
          enabled: !_isSelectedReadOnly,
          items: [
            for (final d in SurfaceGradientDirection.values) AppDropdownOption(value: d, label: d.label),
          ],
          onChanged: (v) => _updateRegionStyle(spec.copyWith(surface: surface.copyWith(direction: v))),
        ),
        _CheckboxInlineRow(
          label: 'Use Surface Color 2 (Gradient Stop 2)',
          value: surface.useColor2,
          enabled: !_isSelectedReadOnly,
          onChanged: (v) => _updateRegionStyle(spec.copyWith(surface: surface.copyWith(useColor2: v))),
        ),
        _CheckboxInlineRow(
          label: 'Use Surface Color 3 (Gradient Stop 3)',
          value: surface.useColor3,
          enabled: !_isSelectedReadOnly,
          onChanged: (v) => _updateRegionStyle(spec.copyWith(surface: surface.copyWith(useColor3: v))),
        ),
        _SliderRow(
          label: 'Color 1 Station',
          value: surface.stop1,
          min: 0,
          max: 100,
          divisions: 20,
          unit: '%',
          enabled: !_isSelectedReadOnly,
          onChanged: (v) => _updateRegionStyle(spec.copyWith(surface: surface.copyWith(stop1: v))),
        ),
        if (surface.useColor2)
          _SliderRow(
            label: 'Color 2 Station',
            value: surface.stop2,
            min: 0,
            max: 100,
            divisions: 20,
            unit: '%',
            enabled: !_isSelectedReadOnly,
            onChanged: (v) => _updateRegionStyle(spec.copyWith(surface: surface.copyWith(stop2: v))),
          ),
        if (surface.useColor3)
          _SliderRow(
            label: 'Color 3 Station',
            value: surface.stop3,
            min: 0,
            max: 100,
            divisions: 20,
            unit: '%',
            enabled: !_isSelectedReadOnly,
            onChanged: (v) => _updateRegionStyle(spec.copyWith(surface: surface.copyWith(stop3: v))),
          ),
      ],
      if (surface.type == SurfaceFillType.stripedPattern ||
          surface.type == SurfaceFillType.dotsPattern ||
          surface.type == SurfaceFillType.gridPattern ||
          surface.type == SurfaceFillType.brushedMetal) ...[
        _SliderRow(
          label: 'Pattern Scale',
          value: surface.patternScale,
          min: 2,
          max: 32,
          divisions: 30,
          unit: 'px',
          enabled: !_isSelectedReadOnly,
          onChanged: (v) => _updateRegionStyle(spec.copyWith(surface: surface.copyWith(patternScale: v))),
        ),
        _SliderRow(
          label: 'Pattern Opacity',
          value: surface.patternOpacity * 100,
          min: 0,
          max: 100,
          divisions: 20,
          unit: '%',
          enabled: !_isSelectedReadOnly,
          onChanged: (v) => _updateRegionStyle(spec.copyWith(surface: surface.copyWith(patternOpacity: v / 100))),
        ),
      ],
      const SizedBox(height: 14),
      _EditorGroupTitle('Shape & Per-Side Borders'),
      _EnumDropdownRow<String>(
        label: 'Region Shape Override',
        value: spec.shapeOverrideName ?? inheritShapeVal,
        enabled: !_isSelectedReadOnly,
        items: [
          const AppDropdownOption(value: inheritShapeVal, label: 'Inherit Global Shape'),
          for (final s in StyleComponentShape.values) AppDropdownOption(value: s.name, label: s.label),
        ],
        onChanged: (v) => _updateRegionStyle(
          v == inheritShapeVal
              ? spec.copyWith(clearShapeOverride: true)
              : spec.copyWith(shapeOverrideName: v),
        ),
      ),
      _EnumDropdownRow<RegionBorderType>(
        dropdownKey: const Key('style_manager_region_border_type'),
        label: 'Border Type',
        value: border.type,
        enabled: !_isSelectedReadOnly,
        items: [
          for (final t in RegionBorderType.values) AppDropdownOption(value: t, label: t.label),
        ],
        onChanged: (v) => _updateRegionStyle(spec.copyWith(border: border.copyWith(type: v))),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Wrap(
          spacing: 12,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Visible Sides:', style: TextStyle(fontSize: 13)),
            _SideToggleChip(
              label: 'Top',
              value: border.showTop,
              enabled: !_isSelectedReadOnly,
              onChanged: (v) => _updateRegionStyle(spec.copyWith(border: border.copyWith(showTop: v))),
            ),
            _SideToggleChip(
              label: 'Right',
              value: border.showRight,
              enabled: !_isSelectedReadOnly,
              onChanged: (v) => _updateRegionStyle(spec.copyWith(border: border.copyWith(showRight: v))),
            ),
            _SideToggleChip(
              label: 'Bottom',
              value: border.showBottom,
              enabled: !_isSelectedReadOnly,
              onChanged: (v) => _updateRegionStyle(spec.copyWith(border: border.copyWith(showBottom: v))),
            ),
            _SideToggleChip(
              label: 'Left',
              value: border.showLeft,
              enabled: !_isSelectedReadOnly,
              onChanged: (v) => _updateRegionStyle(spec.copyWith(border: border.copyWith(showLeft: v))),
            ),
          ],
        ),
      ),
      _SliderRow(
        label: 'Border Width',
        value: border.width,
        min: 0,
        max: 6,
        divisions: 12,
        unit: 'px',
        decimals: 1,
        enabled: !_isSelectedReadOnly,
        onChanged: (v) => _updateRegionStyle(spec.copyWith(border: border.copyWith(width: v))),
      ),
      _SliderRow(
        label: 'Region Corner Radius',
        value: border.cornerRadius,
        min: 0,
        max: 24,
        divisions: 24,
        unit: 'px',
        enabled: !_isSelectedReadOnly,
        onChanged: (v) => _updateRegionStyle(spec.copyWith(border: border.copyWith(cornerRadius: v))),
      ),
    ];
  }

  void _createNewStyle() {
    final id = _generateCustomId();
    final created = BuiltInStyleThemes.defaultStyle.copyWith(
      id: id,
      name: 'New Custom Style',
      isBuiltIn: false,
      clearLinkedColorTheme: true,
    );
    setState(() {
      _selectedId = id;
      _draft = created;
      _nameController.text = created.name;
      _isDirty = true;
      _isNewUnsaved = true;
    });
  }

  void _copySelectedStyle() {
    final id = _generateCustomId();
    final copyName = '${_draft.name} Copy';
    final copied = _draft.copyWith(
      id: id,
      name: copyName,
      isBuiltIn: false,
    );
    setState(() {
      _selectedId = id;
      _draft = copied;
      _nameController.text = copyName;
      _isDirty = true;
      _isNewUnsaved = true;
    });
  }

  Future<void> _saveDraft({bool useAfterSave = false}) async {
    if (_isSelectedReadOnly) return;
    final trimmedName = _nameController.text.trim();
    final toSave = _draft.copyWith(
      name: trimmedName.isEmpty ? 'Custom Style' : trimmedName,
      isBuiltIn: false,
    );
    await widget.state.saveCustomStyleTheme(toSave, selectInDraft: useAfterSave);
    if (!mounted) return;
    setState(() {
      _selectedId = toSave.id;
      _draft = toSave;
      _nameController.text = toSave.name;
      _isDirty = false;
      _isNewUnsaved = false;
    });
  }

  Future<void> _useSelectedStyle() async {
    if (!_isSelectedReadOnly && (_isDirty || _isNewUnsaved)) {
      await _saveDraft(useAfterSave: true);
      return;
    }
    widget.state.updateDraftSettings(styleTheme: _selectedId);
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _deleteSelectedStyle() async {
    if (_isSelectedReadOnly) return;
    if (_isNewUnsaved) {
      _selectStyle(BuiltInStyleThemes.defaultId);
      return;
    }
    final deletedId = _selectedId;
    await widget.state.deleteCustomStyleTheme(deletedId);
    if (!mounted) return;
    setState(() {
      _loadSelection(BuiltInStyleThemes.defaultId);
    });
  }

  List<AppDropdownOption<String>> _buildLinkedColorOptions() {
    return [
      const AppDropdownOption(value: _noLinkedColorValue, label: 'None (Keep Current)'),
      const AppDropdownOption(value: SystemThemeIds.system, label: 'Default', trailingText: 'System'),
      const AppDropdownOption(value: SystemThemeIds.light, label: 'Light Mode', trailingText: 'System'),
      const AppDropdownOption(value: SystemThemeIds.dark, label: 'Dark Mode', trailingText: 'System'),
      for (final preset in BuiltInColorThemes.lightPresets)
        AppDropdownOption(value: preset.id, label: preset.name, trailingText: 'Light'),
      for (final preset in BuiltInColorThemes.darkPresets)
        AppDropdownOption(value: preset.id, label: preset.name, trailingText: 'Dark'),
      for (final preset in BuiltInColorThemes.classicPresets)
        AppDropdownOption(value: preset.id, label: preset.name, trailingText: 'Classic'),
      for (final custom in widget.state.customThemes)
        AppDropdownOption(value: custom.id, label: custom.name, trailingText: 'Custom'),
    ];
  }

  String _resolveLinkedDropdownValue() {
    final linked = _draft.linkedColorThemeId;
    if (linked == null || linked.isEmpty) return _noLinkedColorValue;
    final options = _buildLinkedColorOptions();
    if (options.any((opt) => opt.value == linked)) {
      return linked;
    }
    return _noLinkedColorValue;
  }

  AppCustomThemeColors? _resolvePreviewColors(BuildContext context) {
    final linkedId = _draft.linkedColorThemeId;
    if (linkedId != null && !SystemThemeIds.isSystemTheme(linkedId)) {
      final found = widget.state.findColorThemeById(linkedId);
      if (found != null) {
        return AppCustomThemeColors.fromTheme(found);
      }
    }
    return Theme.of(context).extension<AppCustomThemeColors>();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final customStyles = widget.state.customStyleThemes;

    return DraggableDialogFrame(
      child: Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960, maxHeight: 680),
          child: SizedBox(
            width: 960,
            height: 680,
            child: Column(
              children: [
                // Header
                DraggableDialogHeader(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: theme.dividerColor)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.layers_outlined, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10nOf(context).dialogManageStyleThemesTitle,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          tooltip: l10nOf(context).btnClose,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                ),

              // Body: Left sidebar + Right editor
              Expanded(
                child: Row(
                  children: [
                    // Left sidebar
                    Container(
                      width: 240,
                      decoration: BoxDecoration(
                        border: Border(right: BorderSide(color: theme.dividerColor)),
                      ),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Row(
                              children: [
                                for (final action in [
                                  (
                                    key: const Key('style_manager_new_button'),
                                    icon: Icons.add,
                                    tooltip: 'New custom style',
                                    onPressed: _createNewStyle,
                                  ),
                                  (
                                    key: const Key('style_manager_copy_button'),
                                    icon: Icons.copy,
                                    tooltip: 'Copy selected style',
                                    onPressed: _copySelectedStyle,
                                  ),
                                  (
                                    key: const Key('style_manager_delete_button'),
                                    icon: Icons.delete_outline,
                                    tooltip: !_isSelectedReadOnly ? 'Delete style' : 'Built-in styles cannot be deleted',
                                    onPressed: !_isSelectedReadOnly ? _deleteSelectedStyle : null,
                                  ),
                                  (
                                    key: const Key('style_manager_import_button'),
                                    icon: Icons.download_outlined,
                                    tooltip: 'Import style JSON',
                                    onPressed: _importStyle,
                                  ),
                                  (
                                    key: const Key('style_manager_export_button'),
                                    icon: Icons.upload_outlined,
                                    tooltip: 'Export style JSON',
                                    onPressed: _exportSelectedStyle,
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
                                  if (action.key != const Key('style_manager_export_button')) const SizedBox(width: 5),
                                ],
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 0, 6, 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 30,
                                    child: TextField(
                                      key: const Key('style_manager_search_field'),
                                      controller: _searchController,
                                      style: const TextStyle(fontSize: 12),
                                      decoration: InputDecoration(
                                        hintText: 'Filter styles...',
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
                                  key: const Key('style_manager_sort_toggle'),
                                  tooltip: _sortDescending ? 'Sorted Z → A (click for A → Z)' : 'Sorted A → Z (click for Z → A)',
                                  icon: Icon(_sortDescending ? Icons.arrow_downward : Icons.arrow_upward, size: 16),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => setState(() => _sortDescending = !_sortDescending),
                                ),
                              ],
                            ),
                          ),
                          Divider(height: 1, color: theme.dividerColor),
                          Expanded(
                            child: AppScrollbar(
                              controller: _sidebarScrollController,
                              child: ListView(
                                controller: _sidebarScrollController,
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                children: () {
                                  final q = _searchQuery.trim().toLowerCase();
                                  final showDefault = q.isEmpty || BuiltInStyleThemes.defaultStyle.name.toLowerCase().contains(q);
                                  final presets = _filterAndSort(BuiltInStyleThemes.presets);
                                  final customList = _filterAndSort(customStyles);
                                  return <Widget>[
                                    if (showDefault) ...[
                                      const _SidebarGroupHeader('Default (Read-Only)'),
                                      _SidebarStyleTile(
                                        name: BuiltInStyleThemes.defaultStyle.name,
                                        isSelected: _selectedId == BuiltInStyleThemes.defaultId,
                                        isActive: widget.state.draftSettings.styleTheme == BuiltInStyleThemes.defaultId,
                                        isReadOnly: true,
                                        onTap: () => _selectStyle(BuiltInStyleThemes.defaultId),
                                      ),
                                    ],
                                    if (presets.isNotEmpty) ...[
                                      const _SidebarGroupHeader('Style Presets (Read-Only)'),
                                      for (final preset in presets)
                                        _SidebarStyleTile(
                                          key: Key('style_sidebar_${preset.id}'),
                                          name: preset.name,
                                          isSelected: _selectedId == preset.id,
                                          isActive: widget.state.draftSettings.styleTheme == preset.id,
                                          isReadOnly: true,
                                          onTap: () => _selectStyle(preset.id),
                                        ),
                                    ],
                                    if (q.isEmpty || customList.isNotEmpty || _isNewUnsaved) ...[
                                      const _SidebarGroupHeader('My Custom Styles'),
                                      if (_isNewUnsaved)
                                        _SidebarStyleTile(
                                          name: '${_nameController.text.trim().isEmpty ? 'New Style' : _nameController.text.trim()} *',
                                          isSelected: true,
                                          isActive: false,
                                          isReadOnly: false,
                                          onTap: () {},
                                        ),
                                      if (customList.isEmpty && !_isNewUnsaved)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                          child: Text(
                                            'No custom styles yet. Click New or Copy any preset.',
                                            style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurfaceVariant),
                                          ),
                                        ),
                                      for (final custom in customList)
                                        _SidebarStyleTile(
                                          key: Key('style_sidebar_${custom.id}'),
                                          name: custom.name,
                                          isSelected: _selectedId == custom.id,
                                          isActive: widget.state.draftSettings.styleTheme == custom.id,
                                          isReadOnly: false,
                                          onTap: () => _selectStyle(custom.id),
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

                    // Right editor pane
                    Expanded(
                      child: Column(
                        children: [
                          // Name, preview toggle, delete bar
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    key: const Key('style_manager_name_field'),
                                    controller: _nameController,
                                    readOnly: _isSelectedReadOnly,
                                    decoration: InputDecoration(
                                      labelText: _isSelectedReadOnly ? 'Style Name (Read-Only)' : 'Style Name',
                                      isDense: true,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    ),
                                    onChanged: (value) {
                                      if (!_isSelectedReadOnly) {
                                        _updateDraft(_draft.copyWith(name: value));
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 12),
                                InkWell(
                                  key: const Key('style_manager_preview_checkbox'),
                                  onTap: () => setState(() => _showCompactPreview = !_showCompactPreview),
                                  borderRadius: BorderRadius.circular(4),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Checkbox(
                                          value: _showCompactPreview,
                                          onChanged: (v) => setState(() => _showCompactPreview = v ?? false),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        const Text('Compact Live Preview', style: TextStyle(fontSize: 12.5)),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          if (_showCompactPreview) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                              child: _CompactStylePreview(
                                key: const Key('style_manager_live_preview'),
                                style: _draft,
                                previewColors: _resolvePreviewColors(context),
                              ),
                            ),
                          ],

                          Divider(height: 1, color: theme.dividerColor),

                          // Section Switcher
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  ChoiceChip(
                                    key: const Key('style_manager_tab_global'),
                                    label: Text(l10nOf(context).tabGlobalFrame),
                                    selected: _editorTabIndex == 0,
                                    onSelected: (_) => setState(() => _editorTabIndex = 0),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  ChoiceChip(
                                    key: const Key('style_manager_tab_controls'),
                                    label: Text(l10nOf(context).tabControlsPopups),
                                    selected: _editorTabIndex == 1,
                                    onSelected: (_) => setState(() => _editorTabIndex = 1),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  ChoiceChip(
                                    key: const Key('style_manager_tab_regions'),
                                    label: Text(
                                      _draft.regionStyles.isEmpty
                                          ? l10nOf(context).tabRegionSurface
                                          : '${l10nOf(context).tabRegionSurface} (${_draft.regionStyles.length})',
                                    ),
                                    selected: _editorTabIndex == 2,
                                    onSelected: (_) => setState(() => _editorTabIndex = 2),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                            ),
                          ),

                          Divider(height: 1, color: theme.dividerColor),

                          // Categorized style controls
                          Expanded(
                            child: AppScrollbar(
                              controller: _editorScrollController,
                              child: ListView(
                                controller: _editorScrollController,
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                                children: [
                                  if (_isSelectedReadOnly)
                                    Container(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.45),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'Built-in styles are read-only. Click Copy to create an editable custom copy.',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  if (_editorTabIndex == 1) ..._buildControlsAndPopupsTab(),
                                  if (_editorTabIndex == 2) ..._buildRegionSurfaceAndBorderTab(),
                                  if (_editorTabIndex == 0) ...[

                                  _EditorGroupTitle('Linked Color Theme'),
                                  _EnumDropdownRow<String>(
                                    dropdownKey: const Key('style_manager_linked_color_dropdown'),
                                    label: 'Linked Color Theme',
                                    subtitle: 'Applied automatically when selecting this style (if auto-linking is enabled in Settings).',
                                    value: _resolveLinkedDropdownValue(),
                                    enabled: !_isSelectedReadOnly,
                                    items: _buildLinkedColorOptions(),
                                    onChanged: (value) {
                                      if (value == _noLinkedColorValue) {
                                        _updateDraft(_draft.copyWith(clearLinkedColorTheme: true));
                                      } else {
                                        _updateDraft(_draft.copyWith(linkedColorThemeId: value));
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 14),

                                  _EditorGroupTitle('Window Frame & Title Bar'),
                                  _EnumDropdownRow<StyleTitleBarMode>(
                                    label: 'Title Bar Mode',
                                    value: _draft.titleBarStyle,
                                    enabled: !_isSelectedReadOnly,
                                    items: [
                                      for (final m in StyleTitleBarMode.values)
                                        AppDropdownOption(value: m, label: m.label),
                                    ],
                                    onChanged: (v) => _updateDraft(_draft.copyWith(titleBarStyle: v)),
                                  ),
                                  _EnumDropdownRow<StyleTitleAlignment>(
                                    label: 'Title Alignment',
                                    value: _draft.titleAlignment,
                                    enabled: !_isSelectedReadOnly,
                                    items: [
                                      for (final a in StyleTitleAlignment.values)
                                        AppDropdownOption(value: a, label: a.label),
                                    ],
                                    onChanged: (v) => _updateDraft(_draft.copyWith(titleAlignment: v)),
                                  ),
                                  _SliderRow(
                                    label: 'Title Bar Height',
                                    value: _draft.titleBarHeight,
                                    min: 32,
                                    max: 48,
                                    divisions: 16,
                                    unit: 'px',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(titleBarHeight: v)),
                                  ),
                                  _SliderRow(
                                    label: 'Window Corner Radius',
                                    value: _draft.windowCornerRadius,
                                    min: 0,
                                    max: 18,
                                    divisions: 18,
                                    unit: 'px',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(windowCornerRadius: v)),
                                  ),
                                  _SliderRow(
                                    label: 'Window Border Thickness',
                                    value: _draft.windowBorderThickness,
                                    min: 0,
                                    max: 6,
                                    divisions: 12,
                                    unit: 'px',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(windowBorderThickness: v)),
                                  ),
                                  _CheckboxInlineRow(
                                    label: 'Native BeOS Cutout Window (Transparent Tab Area)',
                                    value: _draft.enableBeosCutout,
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(enableBeosCutout: v)),
                                  ),
                                  _CheckboxInlineRow(
                                    label: 'Show Header Bottom Separator Outline',
                                    value: _draft.headerShowBottomSeparator,
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(headerShowBottomSeparator: v)),
                                  ),
                                  if (_draft.headerShowBottomSeparator) ...[
                                    _EnumDropdownRow<RegionBorderType>(
                                      label: 'Header Separator Type',
                                      value: _draft.headerSeparatorType,
                                      enabled: !_isSelectedReadOnly,
                                      items: [
                                        for (final t in RegionBorderType.values)
                                          AppDropdownOption(value: t, label: t.label),
                                      ],
                                      onChanged: (v) => _updateDraft(_draft.copyWith(headerSeparatorType: v)),
                                    ),
                                    _SliderRow(
                                      label: 'Header Separator Width',
                                      value: _draft.headerSeparatorWidth,
                                      min: 0,
                                      max: 4,
                                      divisions: 8,
                                      unit: 'px',
                                      decimals: 1,
                                      enabled: !_isSelectedReadOnly,
                                      onChanged: (v) => _updateDraft(_draft.copyWith(headerSeparatorWidth: v)),
                                    ),
                                  ],
                                  const SizedBox(height: 14),

                                  _EditorGroupTitle('Window Frame Buttons'),
                                  _EnumDropdownRow<StyleFrameButtonShape>(
                                    label: 'Button Shape',
                                    value: _draft.frameButtonShape,
                                    enabled: !_isSelectedReadOnly,
                                    items: [
                                      for (final s in StyleFrameButtonShape.values)
                                        AppDropdownOption(value: s, label: s.label),
                                    ],
                                    onChanged: (v) => _updateDraft(_draft.copyWith(frameButtonShape: v)),
                                  ),
                                  _EnumDropdownRow<StyleFrameButtonPlacement>(
                                    label: 'Button Placement',
                                    value: _draft.frameButtonPlacement,
                                    enabled: !_isSelectedReadOnly,
                                    items: [
                                      for (final p in StyleFrameButtonPlacement.values)
                                        AppDropdownOption(value: p, label: p.label),
                                    ],
                                    onChanged: (v) => _updateDraft(_draft.copyWith(frameButtonPlacement: v)),
                                  ),
                                  _EnumDropdownRow<StyleFrameButtonOrder>(
                                    label: 'Button Order',
                                    value: _draft.frameButtonOrder,
                                    enabled: !_isSelectedReadOnly,
                                    items: [
                                      for (final o in StyleFrameButtonOrder.values)
                                        AppDropdownOption(value: o, label: o.label),
                                    ],
                                    onChanged: (v) => _updateDraft(_draft.copyWith(frameButtonOrder: v)),
                                  ),
                                  _EnumDropdownRow<StyleFrameButtonVAlign>(
                                    label: 'Vertical Position',
                                    value: _draft.frameButtonVerticalAlign,
                                    enabled: !_isSelectedReadOnly,
                                    items: [
                                      for (final a in StyleFrameButtonVAlign.values)
                                        AppDropdownOption(value: a, label: a.label),
                                    ],
                                    onChanged: (v) => _updateDraft(_draft.copyWith(frameButtonVerticalAlign: v)),
                                  ),
                                  _SliderRow(
                                    label: 'Button Size',
                                    value: _draft.frameButtonSize,
                                    min: 14,
                                    max: 36,
                                    divisions: 22,
                                    unit: 'px',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(frameButtonSize: v)),
                                  ),
                                  _SliderRow(
                                    label: 'Button Spacing',
                                    value: _draft.frameButtonSpacing,
                                    min: 0,
                                    max: 12,
                                    divisions: 12,
                                    unit: 'px',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(frameButtonSpacing: v)),
                                  ),
                                  _SliderRow(
                                    label: 'Gap Before Close',
                                    value: _draft.frameButtonGapBeforeClose,
                                    min: 0,
                                    max: 12,
                                    divisions: 12,
                                    unit: 'px',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(frameButtonGapBeforeClose: v)),
                                  ),
                                  _CheckboxInlineRow(
                                    key: const Key('style_manager_frame_btn_hover_icon_checkbox'),
                                    label: 'Show Button Symbol Only on Hover',
                                    value: _draft.frameButtonIconOnHoverOnly,
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(frameButtonIconOnHoverOnly: v)),
                                  ),
                                  const SizedBox(height: 14),

                                  _EditorGroupTitle('Component Shape & Borders'),
                                  _EnumDropdownRow<StyleComponentShape>(
                                    label: 'Component Shape',
                                    value: _draft.componentShape,
                                    enabled: !_isSelectedReadOnly,
                                    items: [
                                      for (final s in StyleComponentShape.values)
                                        AppDropdownOption(value: s, label: s.label),
                                    ],
                                    onChanged: (v) => _updateDraft(_draft.copyWith(componentShape: v)),
                                  ),
                                  _SliderRow(
                                    label: 'Button Corner Radius',
                                    value: _draft.buttonCornerRadius,
                                    min: 0,
                                    max: 24,
                                    divisions: 24,
                                    unit: 'px',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(buttonCornerRadius: v)),
                                  ),
                                  _SliderRow(
                                    label: 'Card Corner Radius',
                                    value: _draft.cardCornerRadius,
                                    min: 0,
                                    max: 24,
                                    divisions: 24,
                                    unit: 'px',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(cardCornerRadius: v)),
                                  ),
                                  _SliderRow(
                                    label: 'Field Corner Radius',
                                    value: _draft.fieldCornerRadius,
                                    min: 0,
                                    max: 24,
                                    divisions: 24,
                                    unit: 'px',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(fieldCornerRadius: v)),
                                  ),
                                  _SliderRow(
                                    label: 'Dialog Corner Radius',
                                    value: _draft.dialogCornerRadius,
                                    min: 0,
                                    max: 24,
                                    divisions: 24,
                                    unit: 'px',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(dialogCornerRadius: v)),
                                  ),
                                  _SliderRow(
                                    label: 'Line / Border Thickness',
                                    value: _draft.borderThickness,
                                    min: 0,
                                    max: 4,
                                    divisions: 16,
                                    unit: 'px',
                                    decimals: 2,
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(borderThickness: v)),
                                  ),
                                  const SizedBox(height: 14),

                                  _EditorGroupTitle('Surface, Lighting, Bevel & Dithering'),
                                  _SliderRow(
                                    label: 'Surface Opacity',
                                    value: _draft.surfaceOpacity * 100,
                                    min: 60,
                                    max: 100,
                                    divisions: 40,
                                    unit: '%',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(surfaceOpacity: (v / 100).clamp(0.6, 1.0))),
                                  ),
                                  _EnumDropdownRow<StyleBevelType>(
                                    label: 'Bevel Style',
                                    value: _draft.bevelStyle,
                                    enabled: !_isSelectedReadOnly,
                                    items: [
                                      for (final b in StyleBevelType.values)
                                        AppDropdownOption(value: b, label: b.label),
                                    ],
                                    onChanged: (v) => _updateDraft(_draft.copyWith(bevelStyle: v)),
                                  ),
                                  _SliderRow(
                                    label: 'Bevel Depth',
                                    value: _draft.bevelDepth,
                                    min: 0,
                                    max: 4,
                                    divisions: 16,
                                    unit: 'px',
                                    decimals: 2,
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(bevelDepth: v)),
                                  ),
                                  _EnumDropdownRow<StyleLightDirection>(
                                    label: 'Light Direction',
                                    value: _draft.lightDirection,
                                    enabled: !_isSelectedReadOnly,
                                    items: [
                                      for (final l in StyleLightDirection.values)
                                        AppDropdownOption(value: l, label: l.label),
                                    ],
                                    onChanged: (v) => _updateDraft(_draft.copyWith(lightDirection: v)),
                                  ),
                                  _SliderRow(
                                    label: 'Glossiness',
                                    value: _draft.glossiness * 100,
                                    min: 0,
                                    max: 100,
                                    divisions: 20,
                                    unit: '%',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(glossiness: (v / 100).clamp(0.0, 1.0))),
                                  ),
                                  _SliderRow(
                                    label: 'Shadow Amount',
                                    value: _draft.shadowAmount * 100,
                                    min: 0,
                                    max: 100,
                                    divisions: 20,
                                    unit: '%',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(shadowAmount: (v / 100).clamp(0.0, 1.0))),
                                  ),
                                  _SliderRow(
                                    label: 'Shadow Blur',
                                    value: _draft.shadowBlur,
                                    min: 0,
                                    max: 24,
                                    divisions: 24,
                                    unit: 'px',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(shadowBlur: v)),
                                  ),
                                  _EnumDropdownRow<StyleShadowDirection>(
                                    label: 'Shadow Direction',
                                    value: _draft.shadowDirection,
                                    enabled: !_isSelectedReadOnly,
                                    items: [
                                      for (final d in StyleShadowDirection.values)
                                        AppDropdownOption(value: d, label: d.label),
                                    ],
                                    onChanged: (v) => _updateDraft(_draft.copyWith(shadowDirection: v)),
                                  ),
                                  _CheckboxInlineRow(
                                    key: const Key('style_manager_neumorphic_shadows_checkbox'),
                                    label: 'Neumorphic Dual Shadows & Soft Recessed Wells',
                                    value: _draft.neumorphicDualShadows,
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(neumorphicDualShadows: v)),
                                  ),
                                  _SliderRow(
                                    label: 'Dithering',
                                    value: _draft.dithering * 100,
                                    min: 0,
                                    max: 100,
                                    divisions: 20,
                                    unit: '%',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(dithering: (v / 100).clamp(0.0, 1.0))),
                                  ),
                                  const SizedBox(height: 14),

                                  _EditorGroupTitle('Padding & Margins'),
                                  _SliderRow(
                                    label: 'Internal Padding',
                                    value: _draft.internalPadding,
                                    min: 4,
                                    max: 20,
                                    divisions: 16,
                                    unit: 'px',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(internalPadding: v)),
                                  ),
                                  _SliderRow(
                                    label: 'Element Margin',
                                    value: _draft.elementMargin,
                                    min: 2,
                                    max: 16,
                                    divisions: 14,
                                    unit: 'px',
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(elementMargin: v)),
                                  ),
                                  const SizedBox(height: 14),

                                  _EditorGroupTitle('Typography & Accessibility'),
                                  _EnumDropdownRow<StyleFontFamily>(
                                    dropdownKey: const Key('style_manager_font_family_dropdown'),
                                    label: 'Font Family',
                                    value: _draft.fontFamily,
                                    enabled: !_isSelectedReadOnly,
                                    items: [
                                      for (final f in StyleFontFamily.values)
                                        AppDropdownOption(value: f, label: f.label),
                                    ],
                                    onChanged: (v) => _updateDraft(_draft.copyWith(fontFamily: v)),
                                  ),
                                  _CheckboxInlineRow(
                                    key: const Key('style_manager_high_contrast_checkbox'),
                                    label: 'High-Contrast Mode (Stronger Outlines & Dividers)',
                                    value: _draft.highContrastMode,
                                    enabled: !_isSelectedReadOnly,
                                    onChanged: (v) => _updateDraft(_draft.copyWith(highContrastMode: v)),
                                  ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Footer
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: theme.dividerColor)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isSelectedReadOnly
                            ? 'Read-only preset. Click Copy to customize.'
                            : (_isDirty || _isNewUnsaved ? 'Unsaved changes' : 'Saved'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (!_isSelectedReadOnly) ...[
                      OutlinedButton(
                        key: const Key('style_manager_save_button'),
                        onPressed: (_isDirty || _isNewUnsaved) ? () => _saveDraft(useAfterSave: false) : null,
                        child: Text(l10nOf(context).themeSave),
                      ),
                      const SizedBox(width: 8),
                    ],
                    ElevatedButton(
                      key: const Key('style_manager_use_button'),
                      onPressed: _useSelectedStyle,
                      child: Text(l10nOf(context).themeUseStyle),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10nOf(context).btnClose),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _SidebarGroupHeader extends StatelessWidget {
  final String title;
  const _SidebarGroupHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _SidebarStyleTile extends StatelessWidget {
  final String name;
  final bool isSelected;
  final bool isActive;
  final bool isReadOnly;
  final VoidCallback onTap;

  const _SidebarStyleTile({
    super.key,
    required this.name,
    required this.isSelected,
    required this.isActive,
    required this.isReadOnly,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        color: isSelected ? cs.primaryContainer.withValues(alpha: 0.65) : null,
        child: Row(
          children: [
            Icon(
              isReadOnly ? Icons.lock_outline : Icons.tune,
              size: 14,
              color: isSelected ? cs.onPrimaryContainer : cs.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected ? cs.onPrimaryContainer : cs.onSurface,
                ),
              ),
            ),
            if (isActive)
              Icon(Icons.check_circle, size: 14, color: cs.primary),
          ],
        ),
      ),
    );
  }
}

class _EditorGroupTitle extends StatelessWidget {
  final String title;
  const _EditorGroupTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _EnumDropdownRow<T> extends StatelessWidget {
  final Key? dropdownKey;
  final String label;
  final String? subtitle;
  final T value;
  final bool enabled;
  final List<AppDropdownOption<T>> items;
  final ValueChanged<T> onChanged;

  const _EnumDropdownRow({
    this.dropdownKey,
    required this.label,
    this.subtitle,
    required this.value,
    required this.enabled,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 13)),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AppDropdown<T>(
            key: dropdownKey,
            width: 220,
            triggerHeight: 32,
            fontSize: 12.5,
            enabled: enabled,
            value: value,
            items: items,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String unit;
  final int decimals;
  final bool enabled;
  final ValueChanged<double> onChanged;

  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.unit,
    this.decimals = 0,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(min, max);
    final formatted = decimals == 0 ? '${clamped.round()}$unit' : '${clamped.toStringAsFixed(decimals)}$unit';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 185,
            child: Text(label, style: const TextStyle(fontSize: 13)),
          ),
          Expanded(
            child: Slider(
              value: clamped,
              min: min,
              max: max,
              divisions: divisions,
              onChanged: enabled ? onChanged : null,
            ),
          ),
          SizedBox(
            width: 56,
            child: Text(
              formatted,
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckboxInlineRow extends StatelessWidget {
  final String label;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const _CheckboxInlineRow({
    super.key,
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? () => onChanged(!value) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
            Checkbox(
              value: value,
              onChanged: enabled ? (v) => onChanged(v ?? false) : null,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}

class _SideToggleChip extends StatelessWidget {
  final String label;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const _SideToggleChip({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: value,
      onSelected: enabled ? onChanged : null,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _CompactStylePreview extends StatelessWidget {
  final AppStyleTheme style;
  final AppCustomThemeColors? previewColors;

  const _CompactStylePreview({
    super.key,
    required this.style,
    required this.previewColors,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pageBg = previewColors?.pageBackground ?? theme.scaffoldBackgroundColor;
    final cardBg = previewColors?.cardBackground ?? theme.colorScheme.surfaceContainerLow;
    final fieldBg = previewColors?.fieldBackground ?? theme.cardColor;
    final actionBg = previewColors?.actionBarBackground ?? theme.colorScheme.inversePrimary;
    final selectedBg = previewColors?.selectedItemBackground ?? theme.colorScheme.primaryContainer;
    final selectedText = previewColors?.selectedItemText ?? theme.colorScheme.onPrimaryContainer;
    final selectedSubText = previewColors?.selectedItemSecondaryText ?? selectedText.withValues(alpha: 0.82);
    final itemTitleText = previewColors?.itemTitleText ?? theme.colorScheme.onSurface;
    final itemMetaText = previewColors?.itemMetaText ?? theme.colorScheme.onSurfaceVariant;
    final secondaryText = previewColors?.secondaryText ?? theme.colorScheme.onSurfaceVariant;
    final outline = previewColors?.outlineColor ?? theme.colorScheme.outline;
    final windowBorder = previewColors?.windowBorderColor ?? outline;
    final accent = previewColors?.accentColor ?? theme.colorScheme.primary;
    final executeColor = previewColors?.actionExecuteColor ?? const Color(0xFF7AE190);
    final infoColor = previewColors?.actionInfoColor ?? const Color(0xFF86B0FF);

    final frameRadius = style.windowCornerRadius.clamp(0.0, 14.0);
    final frameBorderWidth = style.windowBorderThickness.clamp(0.0, 5.0);
    final inputSpec = style.resolveRegion(ThemeRegionId.input);
    final inputColors = previewColors?.resolveRegion(ThemeRegionId.input) ??
        AppCustomThemeColors.resolveForContext(context, ThemeRegionId.input);
    final actionBtnSpec = style.resolveRegion(ThemeRegionId.actionButton);
    final selectedItemSpec = style.resolveRegion(ThemeRegionId.listItemSelected);
    final itemSpec = style.resolveRegion(ThemeRegionId.listItem);

    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(frameRadius),
        border: frameBorderWidth > 0.01 ? Border.all(color: windowBorder, width: frameBorderWidth) : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(frameRadius),
        child: Container(
          color: pageBg,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StyledWindowTitleBar(
                title: 'FlatBag Preview',
                heightOverride: style.titleBarHeight.clamp(28.0, 36.0),
                styleOverride: style,
                customColorsOverride: previewColors,
                enableWindowDrag: false,
              ),
              Container(
                color: actionBg.withValues(alpha: style.surfaceOpacity),
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: (style.internalPadding * 0.45).clamp(4.0, 8.0)),
                child: Row(
                  children: [
                    Expanded(
                      child: StyledSurface(
                        styleOverride: style,
                        customColorsOverride: previewColors,
                        regionStyle: inputSpec,
                        regionColors: inputColors.copyWith(surface1: fieldBg),
                        color: fieldBg,
                        radius: inputSpec.border.cornerRadius,
                        allowPill: true,
                        showShadow: false,
                        showGloss: false,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Text('Search apps...', style: TextStyle(fontSize: 11, color: secondaryText)),
                      ),
                    ),
                    SizedBox(width: style.elementMargin.clamp(4.0, 12.0)),
                    StyledSurface(
                      styleOverride: style,
                      customColorsOverride: previewColors,
                      regionStyle: actionBtnSpec,
                      color: executeColor,
                      borderColor: outline,
                      radius: actionBtnSpec.border.cornerRadius,
                      allowPill: true,
                      shadowScale: 0.55,
                      padding: EdgeInsets.symmetric(
                        horizontal: (style.internalPadding * 0.9).clamp(6.0, 14.0),
                        vertical: 4,
                      ),
                      child: Text(
                        'Execute',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: executeColor.computeLuminance() > 0.5 ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(width: (style.elementMargin * 0.7).clamp(4.0, 10.0)),
                    StyledSurface(
                      styleOverride: style,
                      customColorsOverride: previewColors,
                      regionStyle: actionBtnSpec,
                      color: infoColor,
                      borderColor: outline,
                      radius: actionBtnSpec.border.cornerRadius,
                      allowPill: true,
                      shadowScale: 0.55,
                      padding: EdgeInsets.symmetric(
                        horizontal: (style.internalPadding * 0.9).clamp(6.0, 14.0),
                        vertical: 4,
                      ),
                      child: Text(
                        'Details',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: infoColor.computeLuminance() > 0.5 ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.all(style.elementMargin.clamp(4.0, 12.0)),
                child: Row(
                  children: [
                    Expanded(
                      child: StyledSurface(
                        styleOverride: style,
                        customColorsOverride: previewColors,
                        regionStyle: selectedItemSpec,
                        color: selectedBg,
                        borderColor: accent,
                        radius: selectedItemSpec.border.cornerRadius,
                        shadowScale: 0.7,
                        padding: EdgeInsets.all((style.internalPadding * 0.7).clamp(4.0, 12.0)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Selected App', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: selectedText)),
                            Text('v2.4 • Graphics', style: TextStyle(fontSize: 10, color: selectedSubText)),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: style.elementMargin.clamp(4.0, 12.0)),
                    Expanded(
                      child: StyledSurface(
                        styleOverride: style,
                        customColorsOverride: previewColors,
                        regionStyle: itemSpec,
                        color: cardBg,
                        borderColor: outline,
                        radius: itemSpec.border.cornerRadius,
                        shadowScale: 0.5,
                        padding: EdgeInsets.all((style.internalPadding * 0.7).clamp(4.0, 12.0)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Sample App', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: itemTitleText)),
                            Text('v1.0 • Utility', style: TextStyle(fontSize: 10, color: itemMetaText)),
                          ],
                        ),
                      ),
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
