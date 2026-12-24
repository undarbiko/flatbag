import 'package:flutter/material.dart';

import '../l10n/l10n_helper.dart';
import '../services/flatpak_service.dart';
import 'app_dropdown.dart';
import 'app_scrollbar.dart';
import 'styled_dialog_shell.dart';

/// Draggable dialog to view, add, enable/disable, and remove Flatpak remotes.
class RemoteManagementDialog extends StatefulWidget {
  final Future<List<FlatpakRemoteInfo>> Function() loadRemotes;
  final Future<String?> Function({required String name, required String url, required bool isSystem}) addRemote;
  final Future<String?> Function({required String name, required bool isSystem, required bool enabled}) setEnabled;
  final Future<String?> Function({required String name, required bool isSystem}) removeRemote;

  const RemoteManagementDialog({
    super.key,
    required this.loadRemotes,
    required this.addRemote,
    required this.setEnabled,
    required this.removeRemote,
  });

  @override
  State<RemoteManagementDialog> createState() => _RemoteManagementDialogState();
}

class _RemoteManagementDialogState extends State<RemoteManagementDialog> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _urlController = TextEditingController();
  bool _isSystem = false;
  bool _loading = true;
  bool _busy = false;
  String? _statusMessage;
  bool _isError = false;
  List<FlatpakRemoteInfo> _remotes = const [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nameController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    final remotes = await widget.loadRemotes();
    if (!mounted) return;
    setState(() {
      _remotes = remotes;
      _loading = false;
    });
  }

  Future<void> _handleAdd() async {
    final name = _nameController.text.trim();
    final url = _urlController.text.trim();
    if (name.isEmpty || url.isEmpty) {
      setState(() {
        _statusMessage = 'Enter both a remote name and URL.';
        _isError = true;
      });
      return;
    }
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    final error = await widget.addRemote(name: name, url: url, isSystem: _isSystem);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _statusMessage = error;
        _isError = true;
      });
      return;
    }
    _nameController.clear();
    _urlController.clear();
    await _refresh();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _statusMessage = 'Added remote "$name".';
      _isError = false;
    });
  }

  Future<void> _handleToggle(FlatpakRemoteInfo remote, bool enabled) async {
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    final error = await widget.setEnabled(name: remote.name, isSystem: remote.isSystem, enabled: enabled);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _statusMessage = error;
        _isError = true;
      });
      return;
    }
    await _refresh();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _statusMessage = '${enabled ? 'Enabled' : 'Disabled'} "${remote.name}" (${remote.scopeLabel}).';
      _isError = false;
    });
  }

  Future<void> _handleRemove(FlatpakRemoteInfo remote) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10nOf(context).remoteRemoveTitle),
        content: Text('Remove "${remote.name}" (${remote.scopeLabel})?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10nOf(context).btnCancel)),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(l10nOf(context).remoteRemoveButton),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    final error = await widget.removeRemote(name: remote.name, isSystem: remote.isSystem);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _statusMessage = error;
        _isError = true;
      });
      return;
    }
    await _refresh();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _statusMessage = 'Removed "${remote.name}" (${remote.scopeLabel}).';
      _isError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StyledDialogShell(
      title: l10nOf(context).remoteManageTitle,
      leadingIcon: Icons.dns_outlined,
      width: 680,
      height: 520,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Add remote section
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: theme.dividerColor.withValues(alpha: 0.6)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(l10nOf(context).remoteAddTitle, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      ActionChip(
                        label: Text(l10nOf(context).remotePrefillBeta, style: const TextStyle(fontSize: 11)),
                        visualDensity: VisualDensity.compact,
                        onPressed: _busy
                            ? null
                            : () {
                                _nameController.text = 'flathub-beta';
                                _urlController.text = 'https://flathub.org/beta-repo/flathub-beta.flatpakrepo';
                              },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      SizedBox(
                        width: 140,
                        child: TextField(
                          key: const Key('remote_manager_name_field'),
                          controller: _nameController,
                          enabled: !_busy,
                          style: const TextStyle(fontSize: 12.5),
                          decoration: const InputDecoration(
                            labelText: 'Name',
                            hintText: 'flathub-beta',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          key: const Key('remote_manager_url_field'),
                          controller: _urlController,
                          enabled: !_busy,
                          style: const TextStyle(fontSize: 12.5),
                          decoration: const InputDecoration(
                            labelText: 'Flatpakrepo URL',
                            hintText: 'https://...',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AppDropdown<bool>(
                        key: const Key('remote_manager_scope_dropdown'),
                        enabled: !_busy,
                        width: 100,
                        triggerHeight: 34,
                        fontSize: 12.5,
                        value: _isSystem,
                        items: [
                          AppDropdownOption(value: false, label: l10nOf(context).remoteScopeUser),
                          AppDropdownOption(value: true, label: l10nOf(context).remoteScopeSystem),
                        ],
                        onChanged: (v) => setState(() => _isSystem = v),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 34,
                        child: ElevatedButton.icon(
                          key: const Key('remote_manager_add_button'),
                          onPressed: _busy ? null : _handleAdd,
                          icon: const Icon(Icons.add, size: 16),
                          label: Text(l10nOf(context).remoteAddButton),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _statusMessage!,
                style: TextStyle(
                  fontSize: 12,
                  color: _isError ? theme.colorScheme.error : Colors.green.shade700,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Configured Remotes (${_remotes.length})',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Refresh remotes',
                  icon: const Icon(Icons.refresh, size: 18),
                  visualDensity: VisualDensity.compact,
                  onPressed: _busy ? null : _refresh,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _remotes.isEmpty
                  ? Center(
                      child: Text(
                        'No Flatpak remotes configured.',
                        style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    )
                  : Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.6)),
                      ),
                      child: AppScrollbar(
                        controller: _scrollController,
                        child: ListView.separated(
                          controller: _scrollController,
                          itemCount: _remotes.length,
                          separatorBuilder: (_, _) => Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.45)),
                          itemBuilder: (context, index) {
                            final remote = _remotes[index];
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              child: Row(
                                children: [
                                  Checkbox(
                                    key: Key('remote_toggle_${remote.name}_${remote.scopeLabel.toLowerCase()}'),
                                    value: remote.enabled,
                                    onChanged: _busy ? null : (v) => _handleToggle(remote, v ?? false),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              remote.name,
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: remote.enabled
                                                    ? theme.colorScheme.onSurface
                                                    : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                              decoration: BoxDecoration(
                                                color: theme.colorScheme.secondaryContainer,
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                remote.scopeLabel,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
                                                  color: theme.colorScheme.onSecondaryContainer,
                                                ),
                                              ),
                                            ),
                                            if (!remote.enabled) ...[
                                              const SizedBox(width: 6),
                                              Text(
                                                '(Disabled)',
                                                style: TextStyle(fontSize: 10.5, color: theme.colorScheme.onSurfaceVariant),
                                              ),
                                            ],
                                          ],
                                        ),
                                        if (remote.url.isNotEmpty)
                                          Text(
                                            remote.url,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurfaceVariant),
                                          ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    key: Key('remote_remove_${remote.name}_${remote.scopeLabel.toLowerCase()}'),
                                    tooltip: 'Remove remote',
                                    icon: const Icon(Icons.delete_outline, size: 18),
                                    visualDensity: VisualDensity.compact,
                                    onPressed: _busy ? null : () => _handleRemove(remote),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10nOf(context).btnClose),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
