import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n_helper.dart';
import 'styled_dialog_shell.dart';

/// Displays pretty-printed JSON for exporting a theme or style with clipboard
/// copy and optional save-to-file support (no external file picker dependency).
class JsonExportDialog extends StatefulWidget {
  final String title;
  final Map<String, dynamic> jsonData;
  final String defaultFileName;

  const JsonExportDialog({
    super.key,
    required this.title,
    required this.jsonData,
    required this.defaultFileName,
  });

  @override
  State<JsonExportDialog> createState() => _JsonExportDialogState();
}

class _JsonExportDialogState extends State<JsonExportDialog> {
  late final String _prettyJson;
  late final TextEditingController _pathController;
  String? _statusMessage;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _prettyJson = const JsonEncoder.withIndent('  ').convert(widget.jsonData);
    final home = Platform.environment['HOME'] ?? '';
    final defaultDir = home.isNotEmpty ? '$home/.config/flatbag/exports' : '';
    _pathController = TextEditingController(
      text: defaultDir.isNotEmpty ? '$defaultDir/${widget.defaultFileName}' : widget.defaultFileName,
    );
  }

  @override
  void dispose() {
    _pathController.dispose();
    super.dispose();
  }

  Future<void> _copyToClipboard() async {
    await Clipboard.setData(ClipboardData(text: _prettyJson));
    if (!mounted) return;
    setState(() {
      _statusMessage = 'JSON copied to clipboard.';
      _isError = false;
    });
  }

  Future<void> _saveToFile() async {
    final path = _pathController.text.trim();
    if (path.isEmpty) {
      setState(() {
        _statusMessage = 'Enter a destination file path.';
        _isError = true;
      });
      return;
    }
    try {
      final file = File(path);
      await file.parent.create(recursive: true);
      await file.writeAsString(_prettyJson);
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Saved to $path';
        _isError = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Failed to save file: $e';
        _isError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StyledDialogShell(
      title: widget.title,
      leadingIcon: Icons.upload_outlined,
      width: 560,
      height: 460,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    _prettyJson,
                    style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace'),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('json_export_path_field'),
                    controller: _pathController,
                    style: const TextStyle(fontSize: 12),
                    decoration: const InputDecoration(
                      labelText: 'Save Path',
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  key: const Key('json_export_save_file_button'),
                  onPressed: _saveToFile,
                  icon: const Icon(Icons.save_outlined, size: 16),
                  label: Text(l10nOf(context).jsonSaveFile),
                ),
              ],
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
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton.icon(
                  key: const Key('json_export_copy_button'),
                  onPressed: _copyToClipboard,
                  icon: const Icon(Icons.copy, size: 16),
                  label: Text(l10nOf(context).jsonCopyJson),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10nOf(context).btnClose),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Prompts the user to paste JSON or load a JSON file to import a custom theme or style.
/// Returns the decoded `Map<String, dynamic>` or `null` if cancelled.
class JsonImportDialog extends StatefulWidget {
  final String title;

  const JsonImportDialog({super.key, required this.title});

  @override
  State<JsonImportDialog> createState() => _JsonImportDialogState();
}

class _JsonImportDialogState extends State<JsonImportDialog> {
  final TextEditingController _jsonController = TextEditingController();
  final TextEditingController _pathController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _jsonController.dispose();
    _pathController.dispose();
    super.dispose();
  }

  Future<void> _loadFromFile() async {
    final path = _pathController.text.trim();
    if (path.isEmpty) {
      setState(() => _errorText = 'Enter a JSON file path to load.');
      return;
    }
    try {
      final file = File(path);
      if (!await file.exists()) {
        if (!mounted) return;
        setState(() => _errorText = 'File not found: $path');
        return;
      }
      final text = await file.readAsString();
      if (!mounted) return;
      setState(() {
        _jsonController.text = text;
        _errorText = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorText = 'Failed to read file: $e');
    }
  }

  void _handleImport() {
    final raw = _jsonController.text.trim();
    if (raw.isEmpty) {
      setState(() => _errorText = 'Paste JSON content or load a file first.');
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        setState(() => _errorText = 'Expected a JSON object.');
        return;
      }
      Navigator.of(context).pop(Map<String, dynamic>.from(decoded));
    } catch (e) {
      setState(() => _errorText = 'Invalid JSON: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StyledDialogShell(
      title: widget.title,
      leadingIcon: Icons.download_outlined,
      width: 560,
      height: 460,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('json_import_path_field'),
                    controller: _pathController,
                    style: const TextStyle(fontSize: 12),
                    decoration: const InputDecoration(
                      labelText: 'Load from File Path (optional)',
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  key: const Key('json_import_load_file_button'),
                  onPressed: _loadFromFile,
                  icon: const Icon(Icons.folder_open_outlined, size: 16),
                  label: Text(l10nOf(context).jsonLoadFile),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TextField(
                key: const Key('json_import_text_field'),
                controller: _jsonController,
                expands: true,
                maxLines: null,
                minLines: null,
                textAlignVertical: TextAlignVertical.top,
                style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace'),
                decoration: const InputDecoration(
                  labelText: 'JSON Content',
                  alignLabelWithHint: true,
                  contentPadding: EdgeInsets.all(10),
                ),
                onChanged: (_) {
                  if (_errorText != null) setState(() => _errorText = null);
                },
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(_errorText!, style: TextStyle(fontSize: 12, color: theme.colorScheme.error)),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton.icon(
                  key: const Key('json_import_submit_button'),
                  onPressed: _handleImport,
                  icon: const Icon(Icons.check, size: 16),
                  label: Text(l10nOf(context).jsonImport),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10nOf(context).btnCancel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
