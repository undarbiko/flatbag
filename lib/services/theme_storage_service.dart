import 'dart:convert';
import 'dart:io';
import '../models/app_color_theme.dart';

/// Persists user-created and copied custom interface themes under `~/.config/flatbag/themes.json`.
class ThemeStorageService {
  final File? _storageFileOverride;

  ThemeStorageService({File? storageFile}) : _storageFileOverride = storageFile;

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
    return File('$dir/themes.json');
  }

  /// Loads all user-created custom themes from disk, skipping malformed entries.
  Future<List<AppColorTheme>> loadCustomThemes() async {
    try {
      final file = await _resolveStorageFile();
      if (!await file.exists()) return [];
      final raw = await file.readAsString();
      final decoded = json.decode(raw);
      if (decoded is! List) return [];

      final themes = <AppColorTheme>[];
      final seenIds = <String>{};
      for (final item in decoded) {
        if (item is Map) {
          try {
            final parsed = AppColorTheme.fromJson(Map<String, dynamic>.from(item));
            if (!SystemThemeIds.isSystemTheme(parsed.id) &&
                BuiltInColorThemes.findById(parsed.id) == null &&
                seenIds.add(parsed.id)) {
              themes.add(parsed);
            }
          } catch (_) {}
        }
      }
      return themes;
    } catch (_) {
      return [];
    }
  }

  /// Writes all user-created custom themes to disk.
  Future<void> saveCustomThemes(List<AppColorTheme> themes) async {
    try {
      final file = await _resolveStorageFile();
      final userOnly = themes.where((t) => !t.isBuiltIn).map((t) => t.toJson()).toList();
      await file.writeAsString(json.encode(userOnly));
    } catch (_) {}
  }
}
