import 'dart:convert';
import 'dart:io';
import '../models/app_statistics.dart';
import '../models/flatpak_app.dart';
import '../models/flatpak_permissions.dart';
import '../utils/app_logger.dart';
import 'host_command_runner.dart';

/// Indicates whether a Flatpak remote (default `flathub`) is configured in user and/or system scopes.
class FlathubRemoteAvailability {
  final bool user;
  final bool system;

  const FlathubRemoteAvailability({required this.user, required this.system});

  bool get hasAny => user || system;
  bool hasScope({required bool isSystem}) => isSystem ? system : user;
}

/// Describes a configured Flatpak remote repository.
class FlatpakRemoteInfo {
  final String name;
  final String title;
  final String url;
  final bool isSystem;
  final bool enabled;

  const FlatpakRemoteInfo({
    required this.name,
    this.title = '',
    this.url = '',
    required this.isSystem,
    this.enabled = true,
  });

  String get scopeLabel => isSystem ? 'System' : 'User';
}

class FlatpakService {
  static const String defaultSystemFlatpakDir = '/var/lib/flatpak';
  static const String flathubRepoUrl = 'https://dl.flathub.org/repo/flathub.flatpakrepo';

  final HostCommandRunner _commandRunner;
  final Map<String, String> _environment;
  final String? _userFlatpakDirOverride;
  final String? _systemFlatpakDirOverride;

  FlatpakService({
    HostCommandRunner? commandRunner,
    Map<String, String>? environment,
    String? userFlatpakDir,
    String? systemFlatpakDir,
  }) : _commandRunner = commandRunner ?? HostCommandRunner(),
       _environment = environment ?? Platform.environment,
       _userFlatpakDirOverride = userFlatpakDir,
       _systemFlatpakDirOverride = systemFlatpakDir;

  /// Resolves host Flatpak installation roots ordered by [installation] scope (`user` vs. `system`).
  ///
  /// Uses `FLATPAK_USER_DIR` / `$HOME/.local/share/flatpak` (not `XDG_DATA_HOME`, which Flatpak
  /// remaps inside the sandbox) and `FLATPAK_SYSTEM_DIR` / `/var/lib/flatpak` so minimal read-only
  /// manifest grants (`--filesystem=/var/lib/flatpak:ro` and `--filesystem=xdg-data/flatpak:ro`)
  /// work without requiring `--filesystem=host`.
  List<String> resolveFlatpakRoots({String? installation}) {
    final String? envUserDir = _environment['FLATPAK_USER_DIR']?.trim();
    final String? home = _environment['HOME']?.trim();
    final String? userDir =
        _userFlatpakDirOverride ??
        ((envUserDir != null && envUserDir.isNotEmpty)
            ? envUserDir
            : (home != null && home.isNotEmpty ? '$home/.local/share/flatpak' : null));

    final String? envSystemDir = _environment['FLATPAK_SYSTEM_DIR']?.trim();
    final String systemDir =
        _systemFlatpakDirOverride ??
        ((envSystemDir != null && envSystemDir.isNotEmpty) ? envSystemDir : defaultSystemFlatpakDir);

    final bool preferSystem = installation != null && installation.toLowerCase().startsWith('system');
    final roots = preferSystem ? [systemDir, ?userDir] : [?userDir, systemDir];
    return roots.toSet().toList();
  }

  /// Parses the `[Context]` INI section from either a Flatpak `metadata` file or
  /// `flatpak info --show-permissions` output into human-readable permission labels.
  /// Returns `null` when no `[Context]` section is present.
  static List<String>? parsePermissionsMetadata(String content) {
    final lines = const LineSplitter().convert(content);
    final List<String> permissions = [];
    bool foundContextBlock = false;
    bool insideContextBlock = false;

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed == '[Context]') {
        foundContextBlock = true;
        insideContextBlock = true;
        continue;
      }
      if (insideContextBlock && trimmed.startsWith('[')) break;

      if (insideContextBlock) {
        if (trimmed.startsWith('shared=')) {
          if (trimmed.contains('network')) permissions.add('Network Access');
          if (trimmed.contains('ipc')) permissions.add('Inter-Process Comm. (IPC)');
        }
        if (trimmed.startsWith('sockets=')) {
          if (trimmed.contains('x11') || trimmed.contains('wayland')) permissions.add('Display Server');
          if (trimmed.contains('pulseaudio')) permissions.add('Audio Output');
        }
        if (trimmed.startsWith('filesystems=')) {
          if (trimmed.contains('host')) permissions.add('Full Host Filesystem');
          if (trimmed.contains('home')) permissions.add('Home Directory');
        }
        if (trimmed.startsWith('devices=')) {
          if (trimmed.contains('all')) permissions.add('Hardware Devices (Webcam, USB, TPM, etc.)');
        }
      }
    }

    if (!foundContextBlock) return null;
    return permissions.isNotEmpty ? permissions : ['Strict Sandbox (No external access)'];
  }

  /// Retrieves a list of all currently installed Flatpak applications.
  /// Flow:
  /// 1. Execute `flatpak list` requesting required columns.
  /// 2. Parse stdout lines into application data.
  /// 3. Enrich data with install dates, icons, desktop categories, and sandbox permissions.
  Future<List<FlatpakApp>> getInstalledApps() async {
    final List<FlatpakApp> parsedApps = [];
    try {
      final result = await _commandRunner.run('flatpak', [
        'list',
        '--columns=name,description,application,version,branch,arch,runtime,origin,installation,ref,active,latest,size',
      ]);

      if (result.exitCode == 0) {
        final String output = result.stdout as String;
        final List<String> lines = output.trim().split('\n');

        for (var line in lines) {
          if (line.trim().isEmpty) continue;

          final columns = line.split('\t');

          if (columns.length >= 13) {
            final appId = columns[2].trim();
            final installation = columns[8].trim();
            final installDate = _getInstallDate(appId, installation: installation);
            final desktopInfo = _parseDesktopInfo(appId, installation: installation);
            final categories = desktopInfo.categories;
            final iconPath = _getIconPath(appId, desktopInfo.iconName, installation: installation);
            final permissions = await _getPermissions(appId, installation: installation);

            parsedApps.add(
              FlatpakApp(
                name: columns[0].trim(),
                description: columns[1].trim(),
                application: appId,
                version: columns[3].trim(),
                branch: columns[4].trim(),
                arch: columns[5].trim(),
                runtime: columns[6].trim(),
                origin: columns[7].trim(),
                installation: installation,
                ref: columns[9].trim(),
                active: columns[10].trim(),
                latest: columns[11].trim(),
                size: columns[12].trim(),
                installDate: installDate,
                iconPath: iconPath,
                permissions: permissions,
                categories: categories,
                keywords: desktopInfo.keywords,
              ),
            );
          }
        }
      } else {
        throw Exception('Failed to execute command: ${result.stderr}');
      }
    } catch (e) {
      throw Exception('An error occurred: $e');
    }
    return parsedApps;
  }

  /// Executes a Flatpak application by its ID.
  Future<int> executeAppCommand(String appId) async {
    int exitCode = 1;
    try {
      final result = await _commandRunner.run('flatpak', ['run', appId]);
      exitCode = result.exitCode;
      if (exitCode != 0) {
        AppLogger().addMessage('Execution failed: ${result.stderr}');
      }
    } catch (e) {
      AppLogger().addMessage('Failed to execute run command: $e');
    }
    return exitCode;
  }

  /// Loads base metadata and active user overrides for [appId] so the permissions editor
  /// can display app defaults, active effective permissions, and overridden indicators.
  Future<FlatpakPermissionsState> getAppPermissionsState(String appId, {String? installation}) async {
    String? scopeFlag;
    if (installation != null) {
      final lower = installation.toLowerCase();
      if (lower.startsWith('system')) {
        scopeFlag = '--system';
      } else if (lower.startsWith('user')) {
        scopeFlag = '--user';
      }
    }

    final results = await Future.wait([
      _commandRunner.run('flatpak', ['info', ?scopeFlag, '--show-metadata', appId]),
      _commandRunner.run('flatpak', ['override', '--user', '--show', appId]),
    ]);

    final infoResult = results[0];
    final overrideResult = results[1];

    String? baseMetadata;
    if (infoResult.exitCode == 0) {
      baseMetadata = infoResult.stdout as String;
    } else {
      // Fallback to reading host metadata directly when available.
      for (final root in resolveFlatpakRoots(installation: installation)) {
        try {
          final file = File('$root/app/$appId/current/active/metadata');
          if (file.existsSync()) {
            baseMetadata = file.readAsStringSync();
            break;
          }
        } catch (_) {}
      }
    }

    if (baseMetadata == null) {
      final stderrText = (infoResult.stderr as String?)?.trim() ?? '';
      final reason = stderrText.isNotEmpty ? stderrText : 'flatpak info exited with code ${infoResult.exitCode}';
      AppLogger().addMessage('Failed to load permissions metadata for $appId: $reason');
      throw Exception('Unable to read permissions for $appId: $reason');
    }

    final String userOverrides = overrideResult.exitCode == 0 ? (overrideResult.stdout as String) : '';
    return FlatpakPermissionsState.fromIni(
      baseMetadataIni: baseMetadata,
      userOverridesIni: userOverrides,
    );
  }

  /// Applies incremental user-scope permission overrides (`flatpak override --user ... <appId>`).
  /// Returns null on success, or an error message on failure.
  Future<String?> applyPermissionOverrides(String appId, List<String> overrideArgs) async {
    if (overrideArgs.isEmpty) return null;
    try {
      final result = await _commandRunner.run('flatpak', ['override', '--user', ...overrideArgs, appId]);
      if (result.exitCode == 0) {
        AppLogger().addMessage('Updated sandbox permissions for $appId (${overrideArgs.join(' ')})');
        return null;
      }
      final stderrText = (result.stderr as String?)?.trim() ?? '';
      final msg = stderrText.isNotEmpty ? stderrText : 'flatpak override exited with code ${result.exitCode}';
      AppLogger().addMessage('Failed to update permissions for $appId: $msg');
      return msg;
    } catch (e) {
      final msg = 'Failed to run flatpak override: $e';
      AppLogger().addMessage(msg);
      return msg;
    }
  }

  /// Resets all user-scope permission overrides for [appId] (`flatpak override --user --reset <appId>`).
  /// Returns null on success, or an error message on failure.
  Future<String?> resetPermissionOverrides(String appId) async {
    try {
      final result = await _commandRunner.run('flatpak', ['override', '--user', '--reset', appId]);
      if (result.exitCode == 0) {
        AppLogger().addMessage('Reset sandbox permission overrides for $appId');
        return null;
      }
      final stderrText = (result.stderr as String?)?.trim() ?? '';
      final msg = stderrText.isNotEmpty ? stderrText : 'flatpak override --reset exited with code ${result.exitCode}';
      AppLogger().addMessage('Failed to reset permissions for $appId: $msg');
      return msg;
    } catch (e) {
      final msg = 'Failed to run flatpak override --reset: $e';
      AppLogger().addMessage(msg);
      return msg;
    }
  }

  /// Scans the host systemd user journal on demand for Flatpak launch scopes matching [appId]
  /// over the past [lookbackDays] days. Routed via [HostCommandRunner] (`flatpak-spawn --host` in Flatpak).
  Future<SystemJournalUsageResult> scanSystemJournalUsage(
    String appId, {
    int lookbackDays = 30,
    DateTime? now,
  }) async {
    final scopeRegex = AppStatisticsFormatter.buildSystemdScopeRegex(appId);
    try {
      final result = await _commandRunner.run('journalctl', [
        '--user',
        '_COMM=systemd',
        '--since',
        '$lookbackDays days ago',
        '--no-pager',
        '-g',
        scopeRegex,
        '--output=short-unix',
      ]);

      final stdoutText = (result.stdout as String?) ?? '';
      final stderrText = ((result.stderr as String?) ?? '').trim();

      if (result.exitCode == 0) {
        final sessions = AppStatisticsFormatter.parseSystemdJournalOutput(stdoutText, appId);
        return SystemJournalUsageResult(
          lookbackDays: lookbackDays,
          summary: LocalUsageSummary.fromSessions(sessions, now: now),
        );
      }

      // journalctl exits 1 when no entries match the grep filter on some systemd versions.
      if (result.exitCode == 1 && stderrText.isEmpty) {
        return SystemJournalUsageResult(
          lookbackDays: lookbackDays,
          summary: LocalUsageSummary.fromSessions(const [], now: now),
        );
      }

      final msg = stderrText.isNotEmpty ? stderrText : 'journalctl exited with code ${result.exitCode}';
      AppLogger().addMessage('System journal scan failed for $appId: $msg');
      return SystemJournalUsageResult(
        lookbackDays: lookbackDays,
        summary: LocalUsageSummary.fromSessions(const [], now: now),
        error: msg,
      );
    } catch (e) {
      final msg = 'Unable to run journalctl (systemd user journal may be unavailable): $e';
      AppLogger().addMessage('System journal scan error for $appId: $msg');
      return SystemJournalUsageResult(
        lookbackDays: lookbackDays,
        summary: LocalUsageSummary.fromSessions(const [], now: now),
        error: msg,
      );
    }
  }

  /// Executes the flatpak uninstall command with optional flags.
  /// Flow:
  /// 1. Start the flatpak uninstall process.
  /// 2. Listen to stdout/stderr for logs.
  /// 3. If successful, remove local desktop overrides (when writable) and refresh menu caches.
  Future<int> uninstallAppCommand(
    String appId,
    String? installation, {
    bool deleteData = false,
    void Function(String line)? onStdOut,
    void Function(String line)? onStdErr,
  }) async {
    int exitCode = 1;
    try {
      final List<String> args = ['uninstall', '-y', '-v'];
      if (deleteData) {
        args.add('--delete-data');
      }
      if (installation == 'system') {
        args.add('--system');
      } else if (installation == 'user') {
        args.add('--user');
      }
      args.add(appId);

      final process = await _commandRunner.start('flatpak', args);
      process.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen(onStdOut);
      process.stderr.transform(utf8.decoder).transform(const LineSplitter()).listen(onStdErr);
      exitCode = await process.exitCode;

      if (exitCode == 0) {
        final String? home = _environment['HOME']?.trim();
        if (home != null && home.isNotEmpty) {
          // Inside a Flatpak sandbox without write access to ~/.local/share/applications, skip cleanly.
          try {
            final overrideFile = File('$home/.local/share/applications/$appId.desktop');
            if (overrideFile.existsSync()) {
              if (onStdOut != null) onStdOut('Removing desktop menu override: ${overrideFile.path}');
              overrideFile.deleteSync();
            }
          } catch (_) {}
          await Future.wait([
            _commandRunner.runBestEffort('update-desktop-database', ['$home/.local/share/applications']),
            _commandRunner.runBestEffort('kbuildsycoca6', ['--noincremental']),
            _commandRunner.runBestEffort('kbuildsycoca5', ['--noincremental']),
          ]);
        }
      }
    } catch (e) {
      final msg = 'Failed to execute uninstall command: $e';
      AppLogger().addMessage(msg);
      if (onStdErr != null) onStdErr(msg);
    }
    return exitCode;
  }

  /// Parses tab-separated output of `flatpak remotes --show-disabled <scope> --columns=name,title,url,options`.
  static List<FlatpakRemoteInfo> parseRemotesOutput(String stdout, {required bool isSystem}) {
    final results = <FlatpakRemoteInfo>[];
    for (final rawLine in const LineSplitter().convert(stdout)) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final parts = rawLine.split('\t');
      final name = parts.isNotEmpty ? parts[0].trim() : '';
      if (name.isEmpty) continue;
      final title = parts.length > 1 ? parts[1].trim() : '';
      final url = parts.length > 2 ? parts[2].trim() : '';
      final options = parts.length > 3 ? parts[3].trim().toLowerCase() : '';
      final optionTokens = options
          .split(RegExp(r'[,\s]+'))
          .where((t) => t.isNotEmpty)
          .toSet();
      final enabled = !optionTokens.contains('disabled');
      results.add(
        FlatpakRemoteInfo(
          name: name,
          title: title,
          url: url,
          isSystem: isSystem,
          enabled: enabled,
        ),
      );
    }
    return results;
  }

  /// Lists all configured Flatpak remotes (including disabled ones) across user and system scopes.
  Future<List<FlatpakRemoteInfo>> listRemotes() async {
    Future<List<FlatpakRemoteInfo>> listScope({required bool isSystem}) async {
      final scopeFlag = isSystem ? '--system' : '--user';
      try {
        final result = await _commandRunner.run('flatpak', [
          'remotes',
          '--show-disabled',
          scopeFlag,
          '--columns=name,title,url,options',
        ]);
        if (result.exitCode != 0) return const [];
        return parseRemotesOutput(result.stdout as String, isSystem: isSystem);
      } catch (e) {
        AppLogger().addMessage('Failed to list $scopeFlag remotes: $e');
        return const [];
      }
    }

    final results = await Future.wait([
      listScope(isSystem: false),
      listScope(isSystem: true),
    ]);
    final combined = [...results[0], ...results[1]];
    combined.sort((a, b) {
      final nameCmp = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      if (nameCmp != 0) return nameCmp;
      return a.isSystem == b.isSystem ? 0 : (a.isSystem ? 1 : -1);
    });
    return combined;
  }

  /// Adds a Flatpak remote repository to `--system` or `--user` scope.
  /// Returns `null` on success or a human-readable error message on failure.
  Future<String?> addRemote({
    required String name,
    required String url,
    required bool isSystem,
  }) async {
    try {
      final result = await _commandRunner.run('flatpak', [
        'remote-add',
        '--if-not-exists',
        isSystem ? '--system' : '--user',
        name,
        url,
      ]);
      if (result.exitCode != 0) {
        final err = (result.stderr as String).trim();
        final msg = err.isNotEmpty ? err : 'Failed to add remote "$name" (exit ${result.exitCode}).';
        AppLogger().addMessage(msg);
        return msg;
      }
      return null;
    } catch (e) {
      final msg = 'Failed to add remote "$name": $e';
      AppLogger().addMessage(msg);
      return msg;
    }
  }

  /// Enables or disables an existing Flatpak remote repository.
  /// Returns `null` on success or a human-readable error message on failure.
  Future<String?> setRemoteEnabled({
    required String name,
    required bool isSystem,
    required bool enabled,
  }) async {
    try {
      final result = await _commandRunner.run('flatpak', [
        'remote-modify',
        isSystem ? '--system' : '--user',
        enabled ? '--enable' : '--disable',
        name,
      ]);
      if (result.exitCode != 0) {
        final err = (result.stderr as String).trim();
        final msg = err.isNotEmpty
            ? err
            : 'Failed to ${enabled ? 'enable' : 'disable'} remote "$name" (exit ${result.exitCode}).';
        AppLogger().addMessage(msg);
        return msg;
      }
      return null;
    } catch (e) {
      final msg = 'Failed to ${enabled ? 'enable' : 'disable'} remote "$name": $e';
      AppLogger().addMessage(msg);
      return msg;
    }
  }

  /// Deletes a configured Flatpak remote repository.
  /// Returns `null` on success or a human-readable error message on failure.
  Future<String?> removeRemote({
    required String name,
    required bool isSystem,
  }) async {
    try {
      final result = await _commandRunner.run('flatpak', [
        'remote-delete',
        '--force',
        isSystem ? '--system' : '--user',
        name,
      ]);
      if (result.exitCode != 0) {
        final err = (result.stderr as String).trim();
        final msg = err.isNotEmpty ? err : 'Failed to remove remote "$name" (exit ${result.exitCode}).';
        AppLogger().addMessage(msg);
        return msg;
      }
      return null;
    } catch (e) {
      final msg = 'Failed to remove remote "$name": $e';
      AppLogger().addMessage(msg);
      return msg;
    }
  }

  /// Checks whether [remote] (default `flathub`) is configured in user and/or system scopes.
  Future<FlathubRemoteAvailability> getFlathubRemoteAvailability({String remote = 'flathub'}) async {
    Future<bool> hasRemoteInScope(String scopeFlag) async {
      try {
        final result = await _commandRunner.run('flatpak', ['remotes', scopeFlag, '--columns=name']);
        if (result.exitCode != 0) return false;
        final lines = const LineSplitter().convert(result.stdout as String);
        return lines.any((line) => line.trim() == remote);
      } catch (_) {
        return false;
      }
    }

    final results = await Future.wait([
      hasRemoteInScope('--user'),
      hasRemoteInScope('--system'),
    ]);
    return FlathubRemoteAvailability(user: results[0], system: results[1]);
  }

  /// Adds the official Flathub remote to the chosen scope (`--system` or `--user`).
  Future<int> addFlathubRemote({required bool isSystem, String remote = 'flathub'}) async {
    try {
      final result = await _commandRunner.run('flatpak', [
        'remote-add',
        '--if-not-exists',
        isSystem ? '--system' : '--user',
        remote,
        flathubRepoUrl,
      ]);
      if (result.exitCode != 0) {
        AppLogger().addMessage('Failed to add remote "$remote": ${result.stderr}');
      }
      return result.exitCode;
    } catch (e) {
      AppLogger().addMessage('Failed to add remote "$remote": $e');
      return 1;
    }
  }

  /// Retrieves a list of available Flatpak updates.
  /// Flow:
  /// 1. Execute `flatpak remote-ls --updates`.
  /// 2. Throw when the command fails so callers can distinguish errors from having zero updates.
  /// 3. Parse output and retrieve local desktop info and icons.
  Future<List<FlatpakApp>> getUpdates() async {
    final List<FlatpakApp> updates = [];
    final result = await _commandRunner.run('flatpak', [
      'remote-ls',
      '--updates',
      '--app',
      '--columns=name,description,application,version,branch,arch,origin',
    ]);

    if (result.exitCode != 0) {
      final stderrText = (result.stderr as String?)?.trim() ?? '';
      final msg = stderrText.isNotEmpty ? stderrText : 'flatpak exited with code ${result.exitCode}';
      AppLogger().addMessage('Failed to check for updates: $msg');
      throw Exception(msg);
    }

    final String output = result.stdout as String;
    final List<String> lines = output.trim().split('\n');

    for (var line in lines) {
      if (line.trim().isEmpty) continue;

      final columns = line.split('\t');

      if (columns.length >= 7) {
        final appId = columns[2].trim();
        final desktopInfo = _parseDesktopInfo(appId);
        final iconPath = _getIconPath(appId, desktopInfo.iconName);

        updates.add(
          FlatpakApp(
            name: columns[0].trim(),
            description: columns[1].trim(),
            application: appId,
            version: columns[3].trim(),
            branch: columns[4].trim(),
            arch: columns[5].trim(),
            runtime: '',
            origin: columns[6].trim(),
            installation: 'update',
            ref: '',
            active: '',
            latest: '',
            size: 'Unknown',
            installDate: null,
            iconPath: iconPath,
            permissions: [],
            categories: desktopInfo.categories,
            keywords: desktopInfo.keywords,
          ),
        );
      }
    }
    return updates;
  }

  /// Executes the flatpak update command for a specific application.
  Future<int> updateAppCommand(String appId, {void Function(String line)? onStdOut, void Function(String line)? onStdErr}) async {
    int exitCode = 1;
    try {
      final process = await _commandRunner.start('flatpak', ['update', '-y', '-v', appId]);

      process.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen(onStdOut);
      process.stderr.transform(utf8.decoder).transform(const LineSplitter()).listen(onStdErr);

      exitCode = await process.exitCode;
    } catch (e) {
      final msg = 'Failed to execute update command: $e';
      AppLogger().addMessage(msg);
      if (onStdErr != null) onStdErr(msg);
    }
    return exitCode;
  }

  /// Executes the flatpak install command for a specific application.
  Future<int> installAppCommand(
    String appId, {
    bool isSystem = false,
    void Function(String line)? onStdOut,
    void Function(String line)? onStdErr,
  }) async {
    int exitCode = 1;
    try {
      final List<String> args = ['install', '-y', '--noninteractive', '-v'];
      if (isSystem) {
        args.add('--system');
      } else {
        args.add('--user');
      }
      args.add('flathub');
      args.add(appId);

      final process = await _commandRunner.start('flatpak', args);

      process.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen(onStdOut);
      process.stderr.transform(utf8.decoder).transform(const LineSplitter()).listen(onStdErr);

      exitCode = await process.exitCode;
    } catch (e) {
      final msg = 'Failed to execute install command: $e';
      AppLogger().addMessage(msg);
      if (onStdErr != null) onStdErr(msg);
    }
    return exitCode;
  }

  /// Fetches download sizes for applications in [remote] across both system and user scopes.
  /// System sizes take precedence over user sizes when an application appears in both scopes.
  Future<Map<String, String>> getRemoteDownloadSizes({String remote = 'flathub'}) async {
    Future<ProcessResult?> runScope(String scopeFlag) async {
      try {
        return await _commandRunner.run('flatpak', ['remote-ls', scopeFlag, '--columns=application,download-size', remote]);
      } catch (_) {
        return null;
      }
    }

    final results = await Future.wait([
      runScope('--system'),
      runScope('--user'),
    ]);

    final Map<String, String> systemSizes = {};
    final Map<String, String> userSizes = {};
    final RegExp regex = RegExp(r'^(\S+)\s+(.+)$');

    void parseOutput(String output, Map<String, String> map) {
      for (final line in const LineSplitter().convert(output)) {
        final match = regex.firstMatch(line.trim());
        if (match != null) {
          map[match.group(1)!] = match.group(2)!;
        }
      }
    }

    if (results[0] != null && results[0]!.exitCode == 0) {
      parseOutput(results[0]!.stdout as String, systemSizes);
    }
    if (results[1] != null && results[1]!.exitCode == 0) {
      parseOutput(results[1]!.stdout as String, userSizes);
    }

    return {...userSizes, ...systemSizes};
  }

  /// Retrieves the installation date of a Flatpak application from the host Flatpak directories.
  DateTime? _getInstallDate(String appId, {String? installation}) {
    for (final root in resolveFlatpakRoots(installation: installation)) {
      try {
        final dir = Directory('$root/app/$appId/current');
        if (dir.existsSync()) {
          return dir.statSync().modified;
        }
      } catch (_) {}
    }
    return null;
  }

  /// Attempts to locate the local icon path for a given application.
  /// Flow:
  /// 1. Prioritize icon paths defined directly in the .desktop file.
  /// 2. Search for standard SVG icons in the exports directory.
  /// 3. Fallback to searching standard PNG sizes.
  /// 4. If all else fails, search using the application ID.
  String? _getIconPath(String appId, String? iconName, {String? installation}) {
    final List<String> basePaths = [
      for (final root in resolveFlatpakRoots(installation: installation)) '$root/exports/share/icons/hicolor',
    ];

    const List<String> sizes = ['128x128', '256x256', '64x64', '512x512', '32x32'];

    String? searchForIcon(String name) {
      for (final basePath in basePaths) {
        try {
          final File svgFile = File('$basePath/scalable/apps/$name.svg');
          if (svgFile.existsSync()) return svgFile.path;

          for (final size in sizes) {
            final File iconFile = File('$basePath/$size/apps/$name.png');
            if (iconFile.existsSync()) return iconFile.path;
          }
        } catch (_) {}
      }
      return null;
    }

    if (iconName != null && iconName.isNotEmpty) {
      if (iconName.startsWith('/')) {
        try {
          if (File(iconName).existsSync()) return iconName;
        } catch (_) {}
      } else {
        final path = searchForIcon(iconName);
        if (path != null) return path;
      }
    }

    return searchForIcon(appId);
  }

  /// Extracts sandbox permissions from the active Flatpak metadata file, falling back to
  /// `flatpak info --show-permissions` via [HostCommandRunner] if metadata is not directly readable.
  Future<List<String>> _getPermissions(String appId, {String? installation}) async {
    for (final root in resolveFlatpakRoots(installation: installation)) {
      try {
        final file = File('$root/app/$appId/current/active/metadata');
        if (file.existsSync()) {
          final parsed = parsePermissionsMetadata(file.readAsStringSync());
          if (parsed != null) return parsed;
        }
      } catch (_) {}
    }

    // Fallback for stricter sandboxes where host Flatpak metadata directories are not mounted.
    try {
      final List<String> args = ['info'];
      if (installation != null) {
        final lower = installation.toLowerCase();
        if (lower.startsWith('system')) {
          args.add('--system');
        } else if (lower.startsWith('user')) {
          args.add('--user');
        }
      }
      args.addAll(['--show-permissions', appId]);
      final result = await _commandRunner.run('flatpak', args);
      if (result.exitCode == 0) {
        final parsed = parsePermissionsMetadata(result.stdout as String);
        if (parsed != null) return parsed;
      }
    } catch (_) {}

    return ['Unknown'];
  }

  /// Parses the application's `.desktop` file to extract categories, keywords, and icon names.
  DesktopInfo _parseDesktopInfo(String appId, {String? installation}) {
    List<String> categories = ['Uncategorized'];
    List<String> keywords = [];
    String? iconName;

    for (final root in resolveFlatpakRoots(installation: installation)) {
      try {
        final file = File('$root/exports/share/applications/$appId.desktop');
        if (file.existsSync()) {
          final lines = file.readAsLinesSync();

          for (final line in lines) {
            if (line.startsWith('Categories=')) {
              final categoryString = line.substring('Categories='.length);
              categories = categoryString.split(';').where((c) => c.trim().isNotEmpty).toList();
            } else if (line.startsWith('Icon=')) {
              iconName = line.substring('Icon='.length).trim();
            } else if (line.startsWith('Keywords=')) {
              final keywordString = line.substring('Keywords='.length);
              keywords = keywordString.split(';').where((k) => k.trim().isNotEmpty).toList();
            }
          }
          break;
        }
      } catch (_) {}
    }

    return DesktopInfo(categories, keywords, iconName);
  }
}
