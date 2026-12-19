import 'dart:convert';
import 'dart:io';
import '../models/app_statistics.dart';

/// Persists FlatBag-initiated application launch history locally under the user's config directory.
class AppUsageService {
  static const int maxSessionsPerApp = 200;

  final File? _storageFileOverride;

  AppUsageService({File? storageFile}) : _storageFileOverride = storageFile;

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
    return File('$dir/usage_history.json');
  }

  Future<Map<String, List<AppLaunchSession>>> _readAll() async {
    try {
      final file = await _resolveStorageFile();
      if (!await file.exists()) return {};
      final raw = await file.readAsString();
      final decoded = json.decode(raw);
      if (decoded is! Map) return {};

      final result = <String, List<AppLaunchSession>>{};
      for (final entry in decoded.entries) {
        final appId = entry.key.toString();
        final list = entry.value;
        if (list is! List) continue;
        final sessions = <AppLaunchSession>[];
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            try {
              sessions.add(AppLaunchSession.fromJson(item));
            } catch (_) {}
          } else if (item is Map) {
            try {
              sessions.add(AppLaunchSession.fromJson(Map<String, dynamic>.from(item)));
            } catch (_) {}
          }
        }
        result[appId] = sessions;
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> _writeAll(Map<String, List<AppLaunchSession>> data) async {
    try {
      final file = await _resolveStorageFile();
      final encoded = <String, dynamic>{
        for (final entry in data.entries)
          if (entry.value.isNotEmpty) entry.key: entry.value.map((s) => s.toJson()).toList(),
      };
      await file.writeAsString(json.encode(encoded));
    } catch (_) {}
  }

  /// Records the start of a FlatBag-initiated launch so usage stats reflect active launches immediately.
  Future<void> recordLaunchStart(String appId, DateTime startedAt) async {
    final all = await _readAll();
    final sessions = List<AppLaunchSession>.from(all[appId] ?? const []);
    sessions.insert(0, AppLaunchSession(startedAt: startedAt));
    if (sessions.length > maxSessionsPerApp) {
      sessions.removeRange(maxSessionsPerApp, sessions.length);
    }
    all[appId] = sessions;
    await _writeAll(all);
  }

  /// Updates an existing launch record matching [startedAt] with its completion time and duration.
  Future<void> completeLaunchSession(String appId, DateTime startedAt, DateTime endedAt) async {
    final all = await _readAll();
    final sessions = List<AppLaunchSession>.from(all[appId] ?? const []);
    final targetIso = startedAt.toUtc().toIso8601String();
    final index = sessions.indexWhere((s) => s.startedAt.toUtc().toIso8601String() == targetIso);
    final duration = !endedAt.isBefore(startedAt) ? endedAt.difference(startedAt) : Duration.zero;
    final completed = AppLaunchSession(startedAt: startedAt, endedAt: endedAt, duration: duration);

    if (index != -1) {
      sessions[index] = completed;
    } else {
      sessions.insert(0, completed);
      if (sessions.length > maxSessionsPerApp) {
        sessions.removeRange(maxSessionsPerApp, sessions.length);
      }
    }
    all[appId] = sessions;
    await _writeAll(all);
  }

  /// Removes a recorded launch session (e.g. when `flatpak run` fails immediately during startup).
  Future<void> removeLaunchSession(String appId, DateTime startedAt) async {
    final all = await _readAll();
    final sessions = List<AppLaunchSession>.from(all[appId] ?? const []);
    final targetIso = startedAt.toUtc().toIso8601String();
    final beforeLen = sessions.length;
    sessions.removeWhere((s) => s.startedAt.toUtc().toIso8601String() == targetIso);
    if (sessions.length != beforeLen) {
      all[appId] = sessions;
      await _writeAll(all);
    }
  }

  /// Returns aggregated FlatBag launch history for [appId].
  Future<LocalUsageSummary> getLocalUsageSummary(String appId, {DateTime? now}) async {
    final all = await _readAll();
    return LocalUsageSummary.fromSessions(all[appId] ?? const [], now: now);
  }

  /// Clears all locally recorded FlatBag launch history for [appId].
  Future<void> clearAppHistory(String appId) async {
    final all = await _readAll();
    if (all.remove(appId) != null) {
      await _writeAll(all);
    }
  }
}
