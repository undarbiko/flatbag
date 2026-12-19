import 'dart:convert';

/// Access level for a Flatpak filesystem permission grant.
enum FilesystemAccessMode {
  rw(suffix: '', label: 'Read/Write'),
  ro(suffix: ':ro', label: 'Read-Only'),
  create(suffix: ':create', label: 'Create');

  final String suffix;
  final String label;

  const FilesystemAccessMode({required this.suffix, required this.label});
}

/// Static descriptor for a standard toggleable Flatpak permission entry.
class PermissionDescriptor {
  final String key;
  final String title;
  final String subtitle;
  final bool isHighRisk;

  const PermissionDescriptor({
    required this.key,
    required this.title,
    required this.subtitle,
    this.isHighRisk = false,
  });
}

/// Represents a filesystem entry (either a preset or custom path) with enabled state and access mode.
class FilesystemPermissionEntry {
  final String path;
  final bool enabled;
  final FilesystemAccessMode mode;

  const FilesystemPermissionEntry({
    required this.path,
    required this.enabled,
    this.mode = FilesystemAccessMode.rw,
  });

  FilesystemPermissionEntry copyWith({bool? enabled, FilesystemAccessMode? mode}) {
    return FilesystemPermissionEntry(
      path: path,
      enabled: enabled ?? this.enabled,
      mode: mode ?? this.mode,
    );
  }

  String toFlatpakSpec() => '$path${mode.suffix}';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FilesystemPermissionEntry &&
        other.path == path &&
        other.enabled == enabled &&
        other.mode == mode;
  }

  @override
  int get hashCode => Object.hash(path, enabled, mode);
}

/// Parsed raw INI sections from Flatpak metadata or `flatpak override --show` output.
class ParsedFlatpakMetadata {
  final List<String> sharedTokens;
  final List<String> socketTokens;
  final List<String> deviceTokens;
  final List<String> filesystemTokens;
  final Set<String> unsetEnvKeys;
  final Map<String, String> environment;
  final bool hasAnyOverrides;

  const ParsedFlatpakMetadata({
    this.sharedTokens = const [],
    this.socketTokens = const [],
    this.deviceTokens = const [],
    this.filesystemTokens = const [],
    this.unsetEnvKeys = const {},
    this.environment = const {},
    this.hasAnyOverrides = false,
  });

  static ParsedFlatpakMetadata parse(String iniContent) {
    final shared = <String>[];
    final sockets = <String>[];
    final devices = <String>[];
    final filesystems = <String>[];
    final unsetEnv = <String>{};
    final env = <String, String>{};

    String currentSection = '';
    bool hasAnyContent = false;

    for (final rawLine in const LineSplitter().convert(iniContent)) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;

      if (line.startsWith('[') && line.endsWith(']')) {
        currentSection = line.substring(1, line.length - 1).trim();
        continue;
      }

      final eqIndex = line.indexOf('=');
      if (eqIndex <= 0) continue;

      final key = line.substring(0, eqIndex).trim();
      final value = line.substring(eqIndex + 1);
      if (value.trim().isNotEmpty) {
        hasAnyContent = true;
      }

      if (currentSection == 'Context') {
        final tokens = value
            .split(';')
            .map((t) => t.trim())
            .where((t) => t.isNotEmpty)
            .toList();
        switch (key) {
          case 'shared':
            shared.addAll(tokens);
          case 'sockets':
            sockets.addAll(tokens);
          case 'devices':
            devices.addAll(tokens);
          case 'filesystems':
            filesystems.addAll(tokens);
          case 'unset-environment':
            unsetEnv.addAll(tokens);
        }
      } else if (currentSection == 'Environment') {
        env[key] = value;
      }
    }

    return ParsedFlatpakMetadata(
      sharedTokens: shared,
      socketTokens: sockets,
      deviceTokens: devices,
      filesystemTokens: filesystems,
      unsetEnvKeys: unsetEnv,
      environment: env,
      hasAnyOverrides: hasAnyContent,
    );
  }
}

/// Complete permission state for an installed Flatpak application, tracking both shipped
/// base metadata defaults and current effective (editable) values.
class FlatpakPermissionsState {
  static const String flatbagAppId = 'io.github.undarbiko.flatbag';

  static const List<PermissionDescriptor> sharedOptions = [
    PermissionDescriptor(
      key: 'network',
      title: 'Network',
      subtitle: 'Allow internet and local network access',
    ),
    PermissionDescriptor(
      key: 'ipc',
      title: 'Inter-Process Communication (IPC)',
      subtitle: 'Share the host IPC namespace (required by X11 shared memory)',
    ),
  ];

  static const List<PermissionDescriptor> socketOptions = [
    PermissionDescriptor(
      key: 'x11',
      title: 'X11 Windowing System',
      subtitle: 'Display windows via X11 server',
    ),
    PermissionDescriptor(
      key: 'wayland',
      title: 'Wayland Windowing System',
      subtitle: 'Display windows via Wayland compositor',
    ),
    PermissionDescriptor(
      key: 'fallback-x11',
      title: 'Fallback to X11',
      subtitle: 'Use X11 only when Wayland is unavailable',
    ),
    PermissionDescriptor(
      key: 'pulseaudio',
      title: 'PulseAudio / Sound',
      subtitle: 'Audio playback and microphone recording',
    ),
    PermissionDescriptor(
      key: 'cups',
      title: 'Printing System (CUPS)',
      subtitle: 'Access host printers and print queues',
    ),
    PermissionDescriptor(
      key: 'ssh-auth',
      title: 'SSH Agent',
      subtitle: 'Use keys loaded in the host SSH authentication agent',
    ),
    PermissionDescriptor(
      key: 'pcsc',
      title: 'Smart Cards (PC/SC)',
      subtitle: 'Communicate with smart card readers and security keys',
    ),
    PermissionDescriptor(
      key: 'session-bus',
      title: 'Session D-Bus',
      subtitle: 'Unrestricted access to the user session bus (weakens sandbox)',
      isHighRisk: true,
    ),
    PermissionDescriptor(
      key: 'system-bus',
      title: 'System D-Bus',
      subtitle: 'Unrestricted access to the system bus (weakens sandbox)',
      isHighRisk: true,
    ),
  ];

  static const List<PermissionDescriptor> deviceOptions = [
    PermissionDescriptor(
      key: 'dri',
      title: 'GPU Acceleration (DRI)',
      subtitle: 'Hardware-accelerated OpenGL and Vulkan rendering',
    ),
    PermissionDescriptor(
      key: 'kvm',
      title: 'Virtualization (KVM)',
      subtitle: 'Hardware-assisted virtual machines',
    ),
    PermissionDescriptor(
      key: 'shm',
      title: 'Shared Memory (/dev/shm)',
      subtitle: 'Access host shared memory device',
    ),
    PermissionDescriptor(
      key: 'all',
      title: 'All Devices',
      subtitle: 'Access webcams, USB devices, game controllers, and other hardware',
      isHighRisk: true,
    ),
  ];

  static const List<PermissionDescriptor> coreFilesystemOptions = [
    PermissionDescriptor(
      key: 'host',
      title: 'All System Files (host)',
      subtitle: 'Broad access to the host filesystem',
      isHighRisk: true,
    ),
    PermissionDescriptor(
      key: 'host-os',
      title: 'Host OS Libraries & Binaries (host-os)',
      subtitle: 'Access /usr, /lib, and host OS files',
    ),
    PermissionDescriptor(
      key: 'host-etc',
      title: 'Host Configuration (host-etc)',
      subtitle: 'Access host /etc configuration files',
    ),
    PermissionDescriptor(
      key: 'home',
      title: 'All User Files (home)',
      subtitle: 'Access the entire user home directory',
      isHighRisk: true,
    ),
  ];

  static const List<PermissionDescriptor> xdgFilesystemOptions = [
    PermissionDescriptor(
      key: 'xdg-desktop',
      title: 'Desktop (xdg-desktop)',
      subtitle: 'Access the Desktop folder',
    ),
    PermissionDescriptor(
      key: 'xdg-documents',
      title: 'Documents (xdg-documents)',
      subtitle: 'Access the Documents folder',
    ),
    PermissionDescriptor(
      key: 'xdg-download',
      title: 'Downloads (xdg-download)',
      subtitle: 'Access the Downloads folder',
    ),
    PermissionDescriptor(
      key: 'xdg-music',
      title: 'Music (xdg-music)',
      subtitle: 'Access the Music folder',
    ),
    PermissionDescriptor(
      key: 'xdg-pictures',
      title: 'Pictures (xdg-pictures)',
      subtitle: 'Access the Pictures folder',
    ),
    PermissionDescriptor(
      key: 'xdg-videos',
      title: 'Videos (xdg-videos)',
      subtitle: 'Access the Videos folder',
    ),
  ];

  static final Set<String> presetFilesystemKeys = {
    for (final opt in coreFilesystemOptions) opt.key,
    for (final opt in xdgFilesystemOptions) opt.key,
  };

  static final RegExp _envKeyPattern = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');

  final Map<String, bool> baseShared;
  final Map<String, bool> shared;

  final Map<String, bool> baseSockets;
  final Map<String, bool> sockets;

  final Map<String, bool> baseDevices;
  final Map<String, bool> devices;

  final Map<String, FilesystemPermissionEntry> basePresetFilesystems;
  final Map<String, FilesystemPermissionEntry> presetFilesystems;

  final Map<String, FilesystemPermissionEntry> baseCustomFilesystems;
  final Map<String, FilesystemPermissionEntry> customFilesystems;

  final Map<String, String> baseEnvironment;
  final Map<String, String> environment;

  final bool hasUserOverridesFile;

  const FlatpakPermissionsState({
    required this.baseShared,
    required this.shared,
    required this.baseSockets,
    required this.sockets,
    required this.baseDevices,
    required this.devices,
    required this.basePresetFilesystems,
    required this.presetFilesystems,
    required this.baseCustomFilesystems,
    required this.customFilesystems,
    required this.baseEnvironment,
    required this.environment,
    required this.hasUserOverridesFile,
  });

  /// Constructs a [FlatpakPermissionsState] from raw `flatpak info --show-metadata` and
  /// `flatpak override --user --show` outputs.
  factory FlatpakPermissionsState.fromIni({
    required String baseMetadataIni,
    required String userOverridesIni,
  }) {
    final base = ParsedFlatpakMetadata.parse(baseMetadataIni);
    final overrides = ParsedFlatpakMetadata.parse(userOverridesIni);

    Map<String, bool> resolveToggleMap(
      List<PermissionDescriptor> options,
      List<String> baseTokens,
      List<String> overrideTokens, {
      required bool applyOverrides,
    }) {
      final result = <String, bool>{for (final opt in options) opt.key: false};
      void applyTokenList(List<String> tokens) {
        for (final token in tokens) {
          final isNegated = token.startsWith('!');
          final name = isNegated ? token.substring(1).trim() : token.trim();
          if (result.containsKey(name)) {
            result[name] = !isNegated;
          }
        }
      }

      applyTokenList(baseTokens);
      if (applyOverrides) {
        applyTokenList(overrideTokens);
      }
      return result;
    }

    final baseShared = resolveToggleMap(sharedOptions, base.sharedTokens, overrides.sharedTokens, applyOverrides: false);
    final effectiveShared = resolveToggleMap(sharedOptions, base.sharedTokens, overrides.sharedTokens, applyOverrides: true);

    final baseSockets = resolveToggleMap(socketOptions, base.socketTokens, overrides.socketTokens, applyOverrides: false);
    final effectiveSockets = resolveToggleMap(socketOptions, base.socketTokens, overrides.socketTokens, applyOverrides: true);

    final baseDevices = resolveToggleMap(deviceOptions, base.deviceTokens, overrides.deviceTokens, applyOverrides: false);
    final effectiveDevices = resolveToggleMap(deviceOptions, base.deviceTokens, overrides.deviceTokens, applyOverrides: true);

    final basePresetFs = <String, FilesystemPermissionEntry>{
      for (final key in presetFilesystemKeys) key: FilesystemPermissionEntry(path: key, enabled: false),
    };
    final baseCustomFs = <String, FilesystemPermissionEntry>{};

    void applyFsTokens(
      List<String> tokens,
      Map<String, FilesystemPermissionEntry> presets,
      Map<String, FilesystemPermissionEntry> custom,
    ) {
      for (final rawToken in tokens) {
        final parsed = parseFilesystemToken(rawToken);
        if (parsed == null) continue;
        if (presetFilesystemKeys.contains(parsed.path)) {
          final previous = presets[parsed.path]!;
          presets[parsed.path] = FilesystemPermissionEntry(
            path: parsed.path,
            enabled: parsed.enabled,
            mode: parsed.enabled ? parsed.mode : previous.mode,
          );
        } else {
          final previous = custom[parsed.path];
          custom[parsed.path] = FilesystemPermissionEntry(
            path: parsed.path,
            enabled: parsed.enabled,
            mode: parsed.enabled ? parsed.mode : (previous?.mode ?? parsed.mode),
          );
        }
      }
    }

    applyFsTokens(base.filesystemTokens, basePresetFs, baseCustomFs);

    final effectivePresetFs = Map<String, FilesystemPermissionEntry>.from(basePresetFs);
    final effectiveCustomFs = Map<String, FilesystemPermissionEntry>.from(baseCustomFs);
    applyFsTokens(overrides.filesystemTokens, effectivePresetFs, effectiveCustomFs);

    final baseEnv = Map<String, String>.from(base.environment);
    final effectiveEnv = Map<String, String>.from(base.environment);
    for (final unsetKey in overrides.unsetEnvKeys) {
      effectiveEnv.remove(unsetKey);
    }
    effectiveEnv.addAll(overrides.environment);

    return FlatpakPermissionsState(
      baseShared: Map.unmodifiable(baseShared),
      shared: effectiveShared,
      baseSockets: Map.unmodifiable(baseSockets),
      sockets: effectiveSockets,
      baseDevices: Map.unmodifiable(baseDevices),
      devices: effectiveDevices,
      basePresetFilesystems: Map.unmodifiable(basePresetFs),
      presetFilesystems: effectivePresetFs,
      baseCustomFilesystems: Map.unmodifiable(baseCustomFs),
      customFilesystems: effectiveCustomFs,
      baseEnvironment: Map.unmodifiable(baseEnv),
      environment: effectiveEnv,
      hasUserOverridesFile: overrides.hasAnyOverrides,
    );
  }

  /// Parses a single Flatpak `filesystems=` token (e.g. `xdg-download:ro`, `!home`, `/mnt/data:create`).
  static FilesystemPermissionEntry? parseFilesystemToken(String rawToken) {
    final trimmed = rawToken.trim();
    if (trimmed.isEmpty) return null;

    final isNegated = trimmed.startsWith('!');
    String body = isNegated ? trimmed.substring(1).trim() : trimmed;
    if (body.isEmpty) return null;

    FilesystemAccessMode mode = FilesystemAccessMode.rw;
    if (body.endsWith(':ro')) {
      mode = FilesystemAccessMode.ro;
      body = body.substring(0, body.length - 3);
    } else if (body.endsWith(':rw')) {
      mode = FilesystemAccessMode.rw;
      body = body.substring(0, body.length - 3);
    } else if (body.endsWith(':create')) {
      mode = FilesystemAccessMode.create;
      body = body.substring(0, body.length - 7);
    }

    body = body.trim();
    if (body.isEmpty) return null;

    return FilesystemPermissionEntry(path: body, enabled: !isNegated, mode: mode);
  }

  /// Validates a user-entered custom filesystem path. Returns null if valid, or an error string.
  static String? validateCustomFilesystemPath(String rawPath) {
    final trimmed = rawPath.trim();
    if (trimmed.isEmpty) {
      return 'Enter a directory path or Flatpak alias (e.g. /mnt/data, ~/Projects, xdg-download/Subfolder).';
    }
    if (trimmed.contains(';') || trimmed.contains('\n') || trimmed.contains('\r')) {
      return 'Path cannot contain semicolons or line breaks.';
    }
    if (trimmed.startsWith('!')) {
      return 'Do not prefix paths with "!"; use the toggle to disable access.';
    }
    final parsed = parseFilesystemToken(trimmed);
    if (parsed == null || parsed.path.isEmpty) {
      return 'Enter a valid path.';
    }
    if (presetFilesystemKeys.contains(parsed.path)) {
      return '"${parsed.path}" is already available as a preset toggle above.';
    }
    return null;
  }

  /// Validates an environment variable key. Returns null if valid, or an error string.
  static String? validateEnvKey(String rawKey) {
    final trimmed = rawKey.trim();
    if (trimmed.isEmpty) {
      return 'Variable name cannot be empty.';
    }
    if (!_envKeyPattern.hasMatch(trimmed)) {
      return 'Use letters, digits, and underscores only (must not start with a digit).';
    }
    return null;
  }

  FlatpakPermissionsState copy() {
    return FlatpakPermissionsState(
      baseShared: baseShared,
      shared: Map<String, bool>.from(shared),
      baseSockets: baseSockets,
      sockets: Map<String, bool>.from(sockets),
      baseDevices: baseDevices,
      devices: Map<String, bool>.from(devices),
      basePresetFilesystems: basePresetFilesystems,
      presetFilesystems: Map<String, FilesystemPermissionEntry>.from(presetFilesystems),
      baseCustomFilesystems: baseCustomFilesystems,
      customFilesystems: Map<String, FilesystemPermissionEntry>.from(customFilesystems),
      baseEnvironment: baseEnvironment,
      environment: Map<String, String>.from(environment),
      hasUserOverridesFile: hasUserOverridesFile,
    );
  }

  bool isSharedOverridden(String key) => shared[key] != baseShared[key];
  bool isSocketOverridden(String key) => sockets[key] != baseSockets[key];
  bool isDeviceOverridden(String key) => devices[key] != baseDevices[key];
  bool isPresetFilesystemOverridden(String key) => presetFilesystems[key] != basePresetFilesystems[key];

  bool isCustomFilesystemOverridden(String path) {
    final baseEntry = baseCustomFilesystems[path];
    final currentEntry = customFilesystems[path];
    if (baseEntry == null) return currentEntry != null && currentEntry.enabled;
    return currentEntry != baseEntry;
  }

  bool isEnvOverridden(String key) => environment[key] != baseEnvironment[key];

  bool get hasAnyDifferenceFromBase {
    if (hasUserOverridesFile) return true;
    for (final opt in sharedOptions) {
      if (isSharedOverridden(opt.key)) return true;
    }
    for (final opt in socketOptions) {
      if (isSocketOverridden(opt.key)) return true;
    }
    for (final opt in deviceOptions) {
      if (isDeviceOverridden(opt.key)) return true;
    }
    for (final key in presetFilesystemKeys) {
      if (isPresetFilesystemOverridden(key)) return true;
    }
    final allCustomKeys = {...baseCustomFilesystems.keys, ...customFilesystems.keys};
    for (final key in allCustomKeys) {
      if (isCustomFilesystemOverridden(key)) return true;
    }
    final allEnvKeys = {...baseEnvironment.keys, ...environment.keys};
    for (final key in allEnvKeys) {
      if (isEnvOverridden(key)) return true;
    }
    return false;
  }

  /// Computes the minimal incremental `flatpak override` CLI arguments needed to transform
  /// [previous] (the loaded state) into `this` (the edited draft state).
  /// Preserves any external override sections (e.g. D-Bus bus policies) untouched.
  List<String> buildOverrideArgsFrom(FlatpakPermissionsState previous) {
    final args = <String>[];

    for (final opt in sharedOptions) {
      final now = shared[opt.key] ?? false;
      final before = previous.shared[opt.key] ?? false;
      if (now != before) {
        args.add(now ? '--share=${opt.key}' : '--unshare=${opt.key}');
      }
    }

    for (final opt in socketOptions) {
      final now = sockets[opt.key] ?? false;
      final before = previous.sockets[opt.key] ?? false;
      if (now != before) {
        args.add(now ? '--socket=${opt.key}' : '--nosocket=${opt.key}');
      }
    }

    for (final opt in deviceOptions) {
      final now = devices[opt.key] ?? false;
      final before = previous.devices[opt.key] ?? false;
      if (now != before) {
        args.add(now ? '--device=${opt.key}' : '--nodevice=${opt.key}');
      }
    }

    for (final key in presetFilesystemKeys) {
      final now = presetFilesystems[key] ?? FilesystemPermissionEntry(path: key, enabled: false);
      final before = previous.presetFilesystems[key] ?? FilesystemPermissionEntry(path: key, enabled: false);
      if (now.enabled != before.enabled || (now.enabled && now.mode != before.mode)) {
        args.add(now.enabled ? '--filesystem=${now.toFlatpakSpec()}' : '--nofilesystem=$key');
      }
    }

    final allCustomPaths = {...previous.customFilesystems.keys, ...customFilesystems.keys};
    for (final path in allCustomPaths) {
      final now = customFilesystems[path];
      final before = previous.customFilesystems[path];
      if (now == null) {
        if (before != null && before.enabled) {
          args.add('--nofilesystem=$path');
        }
      } else if (before == null) {
        args.add(now.enabled ? '--filesystem=${now.toFlatpakSpec()}' : '--nofilesystem=$path');
      } else if (now.enabled != before.enabled || (now.enabled && now.mode != before.mode)) {
        args.add(now.enabled ? '--filesystem=${now.toFlatpakSpec()}' : '--nofilesystem=$path');
      }
    }

    final allEnvKeys = {...previous.environment.keys, ...environment.keys};
    for (final key in allEnvKeys) {
      final hasNow = environment.containsKey(key);
      final hasBefore = previous.environment.containsKey(key);
      if (hasNow && (!hasBefore || environment[key] != previous.environment[key])) {
        args.add('--env=$key=${environment[key]}');
      } else if (!hasNow && hasBefore) {
        args.add('--unset-env=$key');
      }
    }

    return args;
  }

  /// Returns true when [appId] refers to FlatBag itself (either the official Flathub ID
  /// or the currently running sandbox's `FLATPAK_ID`).
  static bool isFlatbagApp(String appId, {String? runningFlatpakId}) {
    final normalized = appId.trim();
    if (normalized == flatbagAppId) return true;
    final running = runningFlatpakId?.trim();
    if (running != null && running.isNotEmpty && normalized == running) return true;
    return false;
  }

  /// Returns warnings for essential permissions required by FlatBag that are currently disabled.
  List<String> getDisabledEssentialFlatbagPermissions() {
    final warnings = <String>[];

    final hasWayland = sockets['wayland'] == true;
    final hasFallbackX11 = sockets['fallback-x11'] == true;
    final hasX11 = sockets['x11'] == true;
    if (!hasWayland && !hasFallbackX11 && !hasX11) {
      warnings.add('Display server (Wayland / X11) is completely disabled — FlatBag will not be able to open its window.');
    } else {
      if ((baseSockets['wayland'] == true) && !hasWayland) {
        warnings.add('Wayland socket is disabled — FlatBag may fail to start on Wayland-only sessions.');
      }
      if ((baseSockets['fallback-x11'] == true) && !hasFallbackX11 && !hasX11) {
        warnings.add('Fallback X11 socket is disabled — FlatBag will not start on X11 sessions.');
      }
    }

    if ((baseDevices['dri'] == true) && devices['dri'] != true) {
      warnings.add('GPU Acceleration (DRI) is disabled — Flutter UI rendering may fail.');
    }

    if ((baseShared['ipc'] == true) && shared['ipc'] != true) {
      warnings.add('Inter-Process Communication (IPC) is disabled — X11 rendering may fail.');
    }

    if ((baseShared['network'] == true) && shared['network'] != true) {
      warnings.add('Network access is disabled — FlatBag will not be able to load Flathub apps, icons, or updates.');
    }

    for (final essentialPath in const ['/var/lib/flatpak', 'xdg-data/flatpak']) {
      final baseEntry = baseCustomFilesystems[essentialPath];
      final currentEntry = customFilesystems[essentialPath];
      if (baseEntry != null && baseEntry.enabled && (currentEntry == null || !currentEntry.enabled)) {
        warnings.add('Host Flatpak directory ("$essentialPath") is disabled — app icons, categories, and install dates may stop working.');
      }
    }

    return warnings;
  }

  /// Generates human-readable permission summary labels matching [FlatpakService.parsePermissionsMetadata].
  List<String> toSummaryLabels() {
    final labels = <String>[];
    if (shared['network'] == true) labels.add('Network Access');
    if (shared['ipc'] == true) labels.add('Inter-Process Comm. (IPC)');
    if (sockets['x11'] == true || sockets['wayland'] == true || sockets['fallback-x11'] == true) {
      labels.add('Display Server');
    }
    if (sockets['pulseaudio'] == true) labels.add('Audio Output');
    if (presetFilesystems['host']?.enabled == true) labels.add('Full Host Filesystem');
    if (presetFilesystems['home']?.enabled == true) labels.add('Home Directory');
    if (devices['all'] == true) labels.add('Hardware Devices (Webcam, USB, TPM, etc.)');
    return labels.isNotEmpty ? labels : ['Strict Sandbox (No external access)'];
  }
}
