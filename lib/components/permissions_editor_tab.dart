import 'dart:io';
import 'package:flutter/material.dart';
import '../l10n/l10n_helper.dart';
import '../models/flatpak_permissions.dart';
import 'app_dropdown.dart';
import 'app_scrollbar.dart';

typedef PermissionsLoader = Future<FlatpakPermissionsState> Function();
typedef PermissionsApplier = Future<String?> Function(List<String> overrideArgs);
typedef PermissionsResetter = Future<String?> Function();

/// Interactive per-app Flatpak sandbox permissions editor tab supporting Share, Sockets, Devices,
/// System/Home & XDG Filesystem toggles, Custom Paths, and Environment Variables.
class PermissionsEditorTab extends StatefulWidget {
  static const Key applyButtonKey = Key('permissions_apply_button');
  static const Key discardButtonKey = Key('permissions_discard_button');
  static const Key resetButtonKey = Key('permissions_reset_button');
  static const Key customPathInputKey = Key('permissions_custom_path_input');
  static const Key addPathButtonKey = Key('permissions_add_path_button');
  static const Key envKeyInputKey = Key('permissions_env_key_input');
  static const Key envValueInputKey = Key('permissions_env_value_input');
  static const Key addEnvButtonKey = Key('permissions_add_env_button');
  static const Key selfEditBannerKey = Key('permissions_self_edit_banner');
  static const Key essentialWarningBannerKey = Key('permissions_essential_warning_banner');
  static const Key selfWarningDialogKey = Key('permissions_self_warning_dialog');

  final String appId;
  final String appName;
  final PermissionsLoader loadPermissions;
  final PermissionsApplier applyOverrides;
  final PermissionsResetter resetOverrides;
  final ValueChanged<List<String>>? onPermissionsUpdated;
  final String? runningFlatpakId;

  const PermissionsEditorTab({
    super.key,
    required this.appId,
    required this.appName,
    required this.loadPermissions,
    required this.applyOverrides,
    required this.resetOverrides,
    this.onPermissionsUpdated,
    this.runningFlatpakId,
  });

  @override
  State<PermissionsEditorTab> createState() => _PermissionsEditorTabState();
}

class _PermissionsEditorTabState extends State<PermissionsEditorTab> with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _customPathController = TextEditingController();
  final TextEditingController _envKeyController = TextEditingController();
  final TextEditingController _envValueController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;
  FlatpakPermissionsState? _loadedState;
  FlatpakPermissionsState? _draftState;

  FilesystemAccessMode _newPathMode = FilesystemAccessMode.rw;
  String? _customPathError;
  String? _envError;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _customPathController.dispose();
    _envKeyController.dispose();
    _envValueController.dispose();
    super.dispose();
  }

  List<String> get _pendingArgs {
    if (_loadedState == null || _draftState == null) return const [];
    return _draftState!.buildOverrideArgsFrom(_loadedState!);
  }

  bool get _hasUnsavedChanges => _pendingArgs.isNotEmpty;

  bool get _canReset => (_loadedState?.hasAnyDifferenceFromBase ?? false) || _hasUnsavedChanges;

  bool get _isFlatbagSelf => FlatpakPermissionsState.isFlatbagApp(
    widget.appId,
    runningFlatpakId: widget.runningFlatpakId ?? Platform.environment['FLATPAK_ID'],
  );

  List<String> get _disabledEssentialWarnings {
    if (!_isFlatbagSelf || _draftState == null) return const [];
    return _draftState!.getDisabledEssentialFlatbagPermissions();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final loaded = await widget.loadPermissions();
      if (!mounted) return;
      setState(() {
        _loadedState = loaded;
        _draftState = loaded.copy();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _handleApply() async {
    final args = _pendingArgs;
    if (args.isEmpty || _isSaving) return;

    final essentialWarnings = _disabledEssentialWarnings;
    if (essentialWarnings.isNotEmpty) {
      final bool? confirmed = await showDialog<bool>(
        context: context,
        builder: (context) {
          final colorScheme = Theme.of(context).colorScheme;
          return AlertDialog(
            key: PermissionsEditorTab.selfWarningDialogKey,
            title: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange[700]),
                const SizedBox(width: 8),
                const Expanded(child: Text('Essential FlatBag Permissions Disabled')),
              ],
            ),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('You are modifying permissions for FlatBag itself. Disabling these permissions may break FlatBag or prevent it from launching:'),
                  const SizedBox(height: 12),
                  for (final warning in essentialWarnings)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6.0),
                      child: Text('• $warning', style: const TextStyle(fontSize: 13)),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    'If FlatBag fails to start afterwards, reset overrides from a terminal with:',
                    style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    'flatpak override --user --reset ${widget.appId}',
                    style: const TextStyle(fontSize: 12, fontFamily: 'monospace', fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10nOf(context).btnCancel)),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.errorContainer,
                  foregroundColor: colorScheme.onErrorContainer,
                ),
                child: Text(l10nOf(context).permApplyAnyway),
              ),
            ],
          );
        },
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _isSaving = true);
    final error = await widget.applyOverrides(args);
    if (!mounted) return;

    if (error != null) {
      setState(() => _isSaving = false);
      _showNotice('Failed to apply permissions: $error');
      return;
    }

    try {
      final refreshed = await widget.loadPermissions();
      if (!mounted) return;
      setState(() {
        _loadedState = refreshed;
        _draftState = refreshed.copy();
        _isSaving = false;
      });
      widget.onPermissionsUpdated?.call(refreshed.toSummaryLabels());
      _showNotice('Permissions updated for ${widget.appName}. Restart the app for changes to take effect.');
    } catch (_) {
      if (!mounted) return;
      final applied = _draftState!;
      setState(() {
        _loadedState = applied.copy();
        _isSaving = false;
      });
      widget.onPermissionsUpdated?.call(applied.toSummaryLabels());
      _showNotice('Permissions updated for ${widget.appName}.');
    }
  }

  void _handleDiscard() {
    if (_loadedState == null || _isSaving) return;
    setState(() {
      _draftState = _loadedState!.copy();
      _customPathError = null;
      _envError = null;
    });
  }

  Future<void> _handleReset() async {
    if (_isSaving) return;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10nOf(context).permResetTitle),
        content: Text(
          'Reset all user permission overrides for ${widget.appName}? '
          'This removes all custom overrides for this application, including any configured outside FlatBag.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10nOf(context).btnCancel)),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: Text(l10nOf(context).permResetConfirm)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);
    final error = await widget.resetOverrides();
    if (!mounted) return;

    if (error != null) {
      setState(() => _isSaving = false);
      _showNotice('Failed to reset permissions: $error');
      return;
    }

    try {
      final refreshed = await widget.loadPermissions();
      if (!mounted) return;
      setState(() {
        _loadedState = refreshed;
        _draftState = refreshed.copy();
        _customPathError = null;
        _envError = null;
        _isSaving = false;
      });
      widget.onPermissionsUpdated?.call(refreshed.toSummaryLabels());
      _showNotice('Permissions reset to defaults for ${widget.appName}.');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _loadError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _handleAddCustomPath() {
    final draft = _draftState;
    if (draft == null) return;
    final raw = _customPathController.text.trim();
    final validationError = FlatpakPermissionsState.validateCustomFilesystemPath(raw);
    if (validationError != null) {
      setState(() => _customPathError = validationError);
      return;
    }

    final parsed = FlatpakPermissionsState.parseFilesystemToken(raw)!;
    final bool hasExplicitSuffix = raw.endsWith(':ro') || raw.endsWith(':rw') || raw.endsWith(':create');
    final mode = hasExplicitSuffix ? parsed.mode : _newPathMode;

    setState(() {
      draft.customFilesystems[parsed.path] = FilesystemPermissionEntry(
        path: parsed.path,
        enabled: true,
        mode: mode,
      );
      _customPathController.clear();
      _customPathError = null;
    });
  }

  void _handleSetEnvVar() {
    final draft = _draftState;
    if (draft == null) return;
    final key = _envKeyController.text.trim();
    final value = _envValueController.text;
    final validationError = FlatpakPermissionsState.validateEnvKey(key);
    if (validationError != null) {
      setState(() => _envError = validationError);
      return;
    }
    if (value.contains('\n') || value.contains('\r')) {
      setState(() => _envError = 'Value cannot contain line breaks.');
      return;
    }

    setState(() {
      draft.environment[key] = value;
      _envKeyController.clear();
      _envValueController.clear();
      _envError = null;
    });
  }

  void _showNotice(String message) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_loadError != null || _draftState == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 42, color: Colors.orange),
              const SizedBox(height: 12),
              Text(l10nOf(context).permUnableToLoad, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text(_loadError ?? 'Unknown error', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(l10nOf(context).btnRetry),
              ),
            ],
          ),
        ),
      );
    }

    final draft = _draftState!;
    final theme = Theme.of(context);
    final pendingCount = _pendingArgs.length;
    final essentialWarnings = _disabledEssentialWarnings;
    final customPaths = draft.customFilesystems.keys.toList()..sort();
    final envKeys = draft.environment.keys.toList()..sort();

    return Column(
      children: [
        // --- Action & Status Header ---
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
            border: Border(bottom: BorderSide(color: theme.dividerColor, width: 1.0)),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.info_outline, size: 16, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Text(
                    pendingCount > 0
                        ? '$pendingCount pending ${pendingCount == 1 ? 'change' : 'changes'} (user overrides)'
                        : 'User overrides take effect on next app launch.',
                    style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    key: PermissionsEditorTab.resetButtonKey,
                    onPressed: (!_isSaving && _canReset) ? _handleReset : null,
                    icon: const Icon(Icons.restart_alt, size: 16),
                    label: Text(l10nOf(context).permResetDefaults),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    key: PermissionsEditorTab.discardButtonKey,
                    onPressed: (!_isSaving && _hasUnsavedChanges) ? _handleDiscard : null,
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    child: Text(l10nOf(context).permDiscard),
                  ),
                  const SizedBox(width: 4),
                  ElevatedButton.icon(
                    key: PermissionsEditorTab.applyButtonKey,
                    onPressed: (!_isSaving && _hasUnsavedChanges) ? _handleApply : null,
                    icon: _isSaving
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.check, size: 16),
                    label: Text(l10nOf(context).btnApply),
                    style: ElevatedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        if (_isFlatbagSelf)
          _FlatbagSelfWarningBanner(
            appId: widget.appId,
            essentialWarnings: essentialWarnings,
          ),

        // --- Scrollable Permission Sections ---
        Expanded(
          child: AppScrollbar(
            controller: _scrollController,
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PermissionSection(
                    title: l10nOf(context).permSectionShare,
                    children: [
                      for (final opt in FlatpakPermissionsState.sharedOptions)
                        _PermissionToggleRow(
                          switchKey: Key('perm_shared_${opt.key}'),
                          descriptor: opt,
                          value: draft.shared[opt.key] ?? false,
                          isOverridden: draft.isSharedOverridden(opt.key),
                          enabled: !_isSaving,
                          onChanged: (v) => setState(() => draft.shared[opt.key] = v),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  _PermissionSection(
                    title: l10nOf(context).permSectionSockets,
                    children: [
                      for (final opt in FlatpakPermissionsState.socketOptions)
                        _PermissionToggleRow(
                          switchKey: Key('perm_socket_${opt.key}'),
                          descriptor: opt,
                          value: draft.sockets[opt.key] ?? false,
                          isOverridden: draft.isSocketOverridden(opt.key),
                          enabled: !_isSaving,
                          onChanged: (v) => setState(() => draft.sockets[opt.key] = v),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  _PermissionSection(
                    title: l10nOf(context).permSectionDevices,
                    children: [
                      for (final opt in FlatpakPermissionsState.deviceOptions)
                        _PermissionToggleRow(
                          switchKey: Key('perm_device_${opt.key}'),
                          descriptor: opt,
                          value: draft.devices[opt.key] ?? false,
                          isOverridden: draft.isDeviceOverridden(opt.key),
                          enabled: !_isSaving,
                          onChanged: (v) => setState(() => draft.devices[opt.key] = v),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  _PermissionSection(
                    title: l10nOf(context).permSectionFsSystem,
                    children: [
                      for (final opt in FlatpakPermissionsState.coreFilesystemOptions)
                        _FilesystemPresetRow(
                          descriptor: opt,
                          entry: draft.presetFilesystems[opt.key] ?? FilesystemPermissionEntry(path: opt.key, enabled: false),
                          isOverridden: draft.isPresetFilesystemOverridden(opt.key),
                          enabled: !_isSaving,
                          onToggle: (v) => setState(() {
                            final current = draft.presetFilesystems[opt.key] ?? FilesystemPermissionEntry(path: opt.key, enabled: false);
                            draft.presetFilesystems[opt.key] = current.copyWith(enabled: v);
                          }),
                          onModeChanged: (mode) => setState(() {
                            final current = draft.presetFilesystems[opt.key] ?? FilesystemPermissionEntry(path: opt.key, enabled: true);
                            draft.presetFilesystems[opt.key] = current.copyWith(mode: mode);
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  _PermissionSection(
                    title: l10nOf(context).permSectionFsXdg,
                    children: [
                      for (final opt in FlatpakPermissionsState.xdgFilesystemOptions)
                        _FilesystemPresetRow(
                          descriptor: opt,
                          entry: draft.presetFilesystems[opt.key] ?? FilesystemPermissionEntry(path: opt.key, enabled: false),
                          isOverridden: draft.isPresetFilesystemOverridden(opt.key),
                          enabled: !_isSaving,
                          onToggle: (v) => setState(() {
                            final current = draft.presetFilesystems[opt.key] ?? FilesystemPermissionEntry(path: opt.key, enabled: false);
                            draft.presetFilesystems[opt.key] = current.copyWith(enabled: v);
                          }),
                          onModeChanged: (mode) => setState(() {
                            final current = draft.presetFilesystems[opt.key] ?? FilesystemPermissionEntry(path: opt.key, enabled: true);
                            draft.presetFilesystems[opt.key] = current.copyWith(mode: mode);
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  _PermissionSection(
                    title: l10nOf(context).permSectionFsCustom,
                    children: [
                      if (customPaths.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
                          child: Text(
                            'No custom filesystem paths configured.',
                            style: TextStyle(fontSize: 12.5, color: theme.colorScheme.onSurfaceVariant),
                          ),
                        ),
                      for (final path in customPaths)
                        _CustomFilesystemRow(
                          entry: draft.customFilesystems[path]!,
                          isOverridden: draft.isCustomFilesystemOverridden(path),
                          enabled: !_isSaving,
                          onToggle: (v) => setState(() {
                            draft.customFilesystems[path] = draft.customFilesystems[path]!.copyWith(enabled: v);
                          }),
                          onModeChanged: (mode) => setState(() {
                            draft.customFilesystems[path] = draft.customFilesystems[path]!.copyWith(mode: mode);
                          }),
                          onRemove: () => setState(() {
                            if (draft.baseCustomFilesystems.containsKey(path)) {
                              draft.customFilesystems[path] = draft.customFilesystems[path]!.copyWith(enabled: false);
                            } else {
                              draft.customFilesystems.remove(path);
                            }
                          }),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: TextField(
                                    key: PermissionsEditorTab.customPathInputKey,
                                    controller: _customPathController,
                                    enabled: !_isSaving,
                                    style: const TextStyle(fontSize: 13),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      filled: true,
                                      fillColor: theme.cardColor,
                                      hintText: '/mnt/data, ~/Projects, or xdg-download/Subfolder',
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6.0)),
                                    ),
                                    onSubmitted: (_) => _handleAddCustomPath(),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                AppDropdown<FilesystemAccessMode>(
                                  width: 120,
                                  triggerHeight: 36,
                                  fontSize: 12.5,
                                  borderRadius: 6.0,
                                  enabled: !_isSaving,
                                  triggerBackgroundColor: theme.cardColor,
                                  value: _newPathMode,
                                  items: [
                                    for (final mode in FilesystemAccessMode.values)
                                      AppDropdownOption(value: mode, label: mode.label),
                                  ],
                                  onChanged: (mode) => setState(() => _newPathMode = mode),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  key: PermissionsEditorTab.addPathButtonKey,
                                  onPressed: _isSaving ? null : _handleAddCustomPath,
                                  icon: const Icon(Icons.add, size: 16),
                                  label: Text(l10nOf(context).remoteAddButton),
                                  style: ElevatedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  ),
                                ),
                              ],
                            ),
                            if (_customPathError != null) ...[
                              const SizedBox(height: 6),
                              Text(_customPathError!, style: TextStyle(fontSize: 12, color: theme.colorScheme.error)),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  _PermissionSection(
                    title: l10nOf(context).permSectionEnv,
                    children: [
                      if (envKeys.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 12.0),
                          child: Text(
                            'No environment variables configured.',
                            style: TextStyle(fontSize: 12.5, color: theme.colorScheme.onSurfaceVariant),
                          ),
                        ),
                      for (final key in envKeys)
                        _EnvironmentVarRow(
                          envKey: key,
                          value: draft.environment[key] ?? '',
                          isOverridden: draft.isEnvOverridden(key),
                          enabled: !_isSaving,
                          onRemove: () => setState(() => draft.environment.remove(key)),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: TextField(
                                    key: PermissionsEditorTab.envKeyInputKey,
                                    controller: _envKeyController,
                                    enabled: !_isSaving,
                                    style: const TextStyle(fontSize: 13),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      filled: true,
                                      fillColor: theme.cardColor,
                                      hintText: 'VARIABLE_NAME',
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6.0)),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 3,
                                  child: TextField(
                                    key: PermissionsEditorTab.envValueInputKey,
                                    controller: _envValueController,
                                    enabled: !_isSaving,
                                    style: const TextStyle(fontSize: 13),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      filled: true,
                                      fillColor: theme.cardColor,
                                      hintText: 'value',
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(6.0)),
                                    ),
                                    onSubmitted: (_) => _handleSetEnvVar(),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  key: PermissionsEditorTab.addEnvButtonKey,
                                  onPressed: _isSaving ? null : _handleSetEnvVar,
                                  icon: const Icon(Icons.add, size: 16),
                                  label: Text(l10nOf(context).permSet),
                                  style: ElevatedButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  ),
                                ),
                              ],
                            ),
                            if (_envError != null) ...[
                              const SizedBox(height: 6),
                              Text(_envError!, style: TextStyle(fontSize: 12, color: theme.colorScheme.error)),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PermissionSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _PermissionSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final stripeColor = theme.colorScheme.onSurface.withValues(alpha: isDark ? 0.045 : 0.035);
    final hairlineColor = theme.dividerColor.withValues(alpha: 0.45);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8.0),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: hairlineColor, width: 1.0),
              borderRadius: BorderRadius.circular(8.0),
            ),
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
        ),
      ],
    );
  }
}

class _OverriddenBadge extends StatelessWidget {
  const _OverriddenBadge();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 1.5),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: Text(
        'Overridden',
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: colorScheme.onPrimaryContainer),
      ),
    );
  }
}

class _FlatbagSelfWarningBanner extends StatelessWidget {
  final String appId;
  final List<String> essentialWarnings;

  const _FlatbagSelfWarningBanner({
    required this.appId,
    required this.essentialWarnings,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasCritical = essentialWarnings.isNotEmpty;

    final backgroundColor = hasCritical
        ? colorScheme.errorContainer.withValues(alpha: theme.brightness == Brightness.dark ? 0.65 : 0.85)
        : colorScheme.secondaryContainer.withValues(alpha: theme.brightness == Brightness.dark ? 0.45 : 0.65);
    final foregroundColor = hasCritical ? colorScheme.onErrorContainer : colorScheme.onSecondaryContainer;

    return Container(
      key: hasCritical ? PermissionsEditorTab.essentialWarningBannerKey : PermissionsEditorTab.selfEditBannerKey,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(bottom: BorderSide(color: theme.dividerColor, width: 1.0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            hasCritical ? Icons.warning_amber_rounded : Icons.shield_outlined,
            size: 18,
            color: foregroundColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasCritical
                      ? 'Warning: Essential permissions for FlatBag itself are disabled.'
                      : 'You are editing permissions for FlatBag itself. Disabling essential permissions may break FlatBag.',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: foregroundColor),
                ),
                if (hasCritical) ...[
                  const SizedBox(height: 4),
                  for (final warning in essentialWarnings)
                    Text('• $warning', style: TextStyle(fontSize: 12, color: foregroundColor)),
                  const SizedBox(height: 4),
                  SelectableText(
                    'Recovery command: flatpak override --user --reset $appId',
                    style: TextStyle(fontSize: 11.5, fontFamily: 'monospace', color: foregroundColor),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionToggleRow extends StatelessWidget {
  final Key switchKey;
  final PermissionDescriptor descriptor;
  final bool value;
  final bool isOverridden;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const _PermissionToggleRow({
    required this.switchKey,
    required this.descriptor,
    required this.value,
    required this.isOverridden,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: enabled ? () => onChanged(!value) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(descriptor.title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
                      if (descriptor.isHighRisk && value)
                        Icon(Icons.warning_amber_rounded, size: 15, color: Colors.orange[700]),
                      if (isOverridden) const _OverriddenBadge(),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    descriptor.subtitle,
                    style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Checkbox(
              key: switchKey,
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

class _FilesystemPresetRow extends StatelessWidget {
  final PermissionDescriptor descriptor;
  final FilesystemPermissionEntry entry;
  final bool isOverridden;
  final bool enabled;
  final ValueChanged<bool> onToggle;
  final ValueChanged<FilesystemAccessMode> onModeChanged;

  const _FilesystemPresetRow({
    required this.descriptor,
    required this.entry,
    required this.isOverridden,
    required this.enabled,
    required this.onToggle,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: enabled ? () => onToggle(!entry.enabled) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(descriptor.title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
                      if (descriptor.isHighRisk && entry.enabled)
                        Icon(Icons.warning_amber_rounded, size: 15, color: Colors.orange[700]),
                      if (isOverridden) const _OverriddenBadge(),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    descriptor.subtitle,
                    style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (entry.enabled) ...[
              const SizedBox(width: 8),
              AppDropdown<FilesystemAccessMode>(
                key: Key('perm_fs_mode_${descriptor.key}'),
                width: 120,
                triggerHeight: 30,
                fontSize: 12,
                borderRadius: 6.0,
                enabled: enabled,
                triggerBackgroundColor: theme.cardColor,
                value: entry.mode,
                items: [
                  for (final mode in FilesystemAccessMode.values)
                    AppDropdownOption(value: mode, label: mode.label),
                ],
                onChanged: onModeChanged,
              ),
            ],
            const SizedBox(width: 8),
            Checkbox(
              key: Key('perm_fs_${descriptor.key}'),
              value: entry.enabled,
              onChanged: enabled ? (v) => onToggle(v ?? false) : null,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomFilesystemRow extends StatelessWidget {
  final FilesystemPermissionEntry entry;
  final bool isOverridden;
  final bool enabled;
  final ValueChanged<bool> onToggle;
  final ValueChanged<FilesystemAccessMode> onModeChanged;
  final VoidCallback onRemove;

  const _CustomFilesystemRow({
    required this.entry,
    required this.isOverridden,
    required this.enabled,
    required this.onToggle,
    required this.onModeChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: enabled ? () => onToggle(!entry.enabled) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
        child: Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    entry.path,
                    style: TextStyle(
                      fontSize: 13,
                      fontFamily: 'monospace',
                      color: entry.enabled ? theme.colorScheme.onSurface : theme.colorScheme.onSurfaceVariant,
                      decoration: entry.enabled ? null : TextDecoration.lineThrough,
                    ),
                  ),
                  if (isOverridden) const _OverriddenBadge(),
                ],
              ),
            ),
            if (entry.enabled) ...[
              const SizedBox(width: 8),
              AppDropdown<FilesystemAccessMode>(
                width: 120,
                triggerHeight: 30,
                fontSize: 12,
                borderRadius: 6.0,
                enabled: enabled,
                triggerBackgroundColor: theme.cardColor,
                value: entry.mode,
                items: [
                  for (final mode in FilesystemAccessMode.values)
                    AppDropdownOption(value: mode, label: mode.label),
                ],
                onChanged: onModeChanged,
              ),
            ],
            const SizedBox(width: 8),
            Checkbox(
              key: Key('perm_custom_fs_${entry.path}'),
              value: entry.enabled,
              onChanged: enabled ? (v) => onToggle(v ?? false) : null,
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              key: Key('perm_custom_fs_remove_${entry.path}'),
              icon: const Icon(Icons.delete_outline, size: 18),
              tooltip: 'Remove path',
              visualDensity: VisualDensity.compact,
              onPressed: enabled ? onRemove : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _EnvironmentVarRow extends StatelessWidget {
  final String envKey;
  final String value;
  final bool isOverridden;
  final bool enabled;
  final VoidCallback onRemove;

  const _EnvironmentVarRow({
    required this.envKey,
    required this.value,
    required this.isOverridden,
    required this.enabled,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SelectableText(
                  '$envKey=$value',
                  style: TextStyle(fontSize: 13, fontFamily: 'monospace', color: theme.colorScheme.onSurface),
                ),
                if (isOverridden) const _OverriddenBadge(),
              ],
            ),
          ),
          IconButton(
            key: Key('perm_env_remove_$envKey'),
            icon: const Icon(Icons.delete_outline, size: 18),
            tooltip: 'Unset variable',
            visualDensity: VisualDensity.compact,
            onPressed: enabled ? onRemove : null,
          ),
        ],
      ),
    );
  }
}
