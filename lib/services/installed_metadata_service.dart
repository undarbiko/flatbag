import 'dart:convert';
import 'dart:io';

/// Stores remote release metadata captured at the time an app is installed,
/// updated, or migrated through FlatBag.
class InstalledAppMetadata {
  final String? version;
  final DateTime? releaseDate;
  final String? downloadSize;

  const InstalledAppMetadata({
    this.version,
    this.releaseDate,
    this.downloadSize,
  });

  bool get isEmpty => releaseDate == null && (downloadSize == null || downloadSize!.trim().isEmpty);

  Map<String, dynamic> toJson() => {
    if (version != null && version!.isNotEmpty) 'version': version,
    if (releaseDate != null) 'releaseDate': releaseDate!.toIso8601String(),
    if (downloadSize != null && downloadSize!.trim().isNotEmpty) 'downloadSize': downloadSize!.trim(),
  };

  factory InstalledAppMetadata.fromJson(Map<String, dynamic> json) {
    final rawVersion = json['version']?.toString().trim();
    final rawDate = json['releaseDate']?.toString().trim();
    final rawSize = json['downloadSize']?.toString().trim();
    return InstalledAppMetadata(
      version: (rawVersion != null && rawVersion.isNotEmpty) ? rawVersion : null,
      releaseDate: (rawDate != null && rawDate.isNotEmpty) ? DateTime.tryParse(rawDate) : null,
      downloadSize: (rawSize != null && rawSize.isNotEmpty) ? rawSize : null,
    );
  }
}

/// Persists per-app remote release date and download size metadata under
/// `~/.config/flatbag/installed_metadata.json` when installed or updated.
class InstalledMetadataService {
  static Future<File> _getFile() async {
    final String dir;
    if (Platform.isWindows) {
      dir = '${Platform.environment['APPDATA'] ?? ''}\\flatbag';
    } else {
      final xdgConfig = Platform.environment['XDG_CONFIG_HOME'];
      if (xdgConfig != null && xdgConfig.isNotEmpty) {
        dir = '$xdgConfig/flatbag';
      } else {
        final home = Platform.environment['HOME'] ?? '';
        dir = '$home/.config/flatbag';
      }
    }
    final directory = Directory(dir);
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return File('$dir/installed_metadata.json');
  }

  /// Loads all stored metadata keyed by Flatpak application ID.
  Future<Map<String, InstalledAppMetadata>> loadAll() async {
    try {
      final file = await _getFile();
      if (!await file.exists()) return {};
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final result = <String, InstalledAppMetadata>{};
      for (final entry in decoded.entries) {
        final appId = entry.key?.toString().trim();
        if (appId == null || appId.isEmpty || entry.value is! Map) continue;
        final meta = InstalledAppMetadata.fromJson(Map<String, dynamic>.from(entry.value as Map));
        if (!meta.isEmpty) {
          result[appId] = meta;
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  /// Saves or overwrites the metadata entry for [appId].
  Future<void> saveRecord(String appId, InstalledAppMetadata metadata) async {
    final trimmedId = appId.trim();
    if (trimmedId.isEmpty || metadata.isEmpty) return;
    final all = await loadAll();
    all[trimmedId] = metadata;
    await _writeAll(all);
  }

  /// Removes the metadata entry for [appId], if present.
  Future<void> removeRecord(String appId) async {
    final trimmedId = appId.trim();
    if (trimmedId.isEmpty) return;
    final all = await loadAll();
    if (all.remove(trimmedId) == null) return;
    await _writeAll(all);
  }

  Future<void> _writeAll(Map<String, InstalledAppMetadata> all) async {
    final file = await _getFile();
    final jsonMap = {
      for (final entry in all.entries) entry.key: entry.value.toJson(),
    };
    await file.writeAsString(jsonEncode(jsonMap));
  }
}
