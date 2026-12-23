import 'dart:convert';
import 'dart:io';

import '../models/app_style_theme.dart';

/// Persists user-created and copied custom interface style themes under `~/.config/flatbag/style_themes.json`.
class StyleThemeStorageService {
  final File? _storageFileOverride;

  StyleThemeStorageService({File? storageFile}) : _storageFileOverride = storageFile;

  Future<File> _resolveStorageFile() async {
    if (_storageFileOverride != null) {
      final parent = _storageFileOverride.parent;
      if (!await parent.exists()) {
        await parent.create(recursive: true);
      }
      return _storageFileOverride;
    }

    String dir;
    if (Platform.isWindows) {
      dir = Platform.environment['LOCALAPPDATA'] ?? '.';
      dir = '$dir\\flatbag';
    } else {
      final xdgConfig = Platform.environment['XDG_CONFIG_HOME'];
      final home = Platform.environment['HOME'];
      if (xdgConfig != null && xdgConfig.isNotEmpty) {
        dir = '$xdgConfig/flatbag';
      } else if (home != null && home.isNotEmpty) {
        dir = '$home/.config/flatbag';
      } else {
        dir = Directory.systemTemp.path;
      }
    }

    final directory = Directory(dir);
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return File('$dir/style_themes.json');
  }

  /// Loads all user-created custom style themes from disk, skipping malformed or built-in colliding entries.
  Future<List<AppStyleTheme>> loadCustomStyleThemes() async {
    try {
      final file = await _resolveStorageFile();
      if (!await file.exists()) return [];
      final raw = await file.readAsString();
      final decoded = json.decode(raw);
      if (decoded is! List) return [];

      final styles = <AppStyleTheme>[];
      final seenIds = <String>{};
      for (final item in decoded) {
        if (item is Map) {
          try {
            final parsed = AppStyleTheme.fromJson(Map<String, dynamic>.from(item));
            if (BuiltInStyleThemes.findById(parsed.id) == null && seenIds.add(parsed.id)) {
              styles.add(parsed);
            }
          } catch (_) {}
        }
      }
      return styles;
    } catch (_) {
      return [];
    }
  }

  /// Writes all user-created custom style themes to disk.
  Future<void> saveCustomStyleThemes(List<AppStyleTheme> styles) async {
    try {
      final file = await _resolveStorageFile();
      final userOnly = styles.where((s) => !s.isBuiltIn).map((s) => s.toJson()).toList();
      await file.writeAsString(json.encode(userOnly));
    } catch (_) {}
  }
}
