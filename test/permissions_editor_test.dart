import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/components/app_dropdown.dart';
import 'package:flatbag/components/permissions_editor_tab.dart';
import 'package:flatbag/main.dart';
import 'package:flatbag/models/app_settings.dart';
import 'package:flatbag/models/flatpak_app.dart';
import 'package:flatbag/models/flatpak_permissions.dart';
import 'package:flatbag/screens/installed_app_details_dialog.dart';
import 'package:flatbag/services/flatpak_service.dart';
import 'package:flatbag/services/host_command_runner.dart';
import 'package:flatbag/state/home_state.dart';

const String _sampleBaseMetadata = '''
[Application]
name=org.example.Editor
runtime=org.gnome.Platform/x86_64/50

[Context]
shared=network;ipc;
sockets=wayland;fallback-x11;pulseaudio;
devices=dri;
filesystems=xdg-documents:ro;/opt/shared:ro;

[Environment]
BASE_FLAG=1
LOG_LEVEL=info
''';

const String _sampleOverrides = '''
[Context]
shared=!network;
sockets=cups;
filesystems=xdg-download:create;
unset-environment=LOG_LEVEL;

[Environment]
GTK_THEME=Adwaita:dark
''';

FlatpakApp _makeInstalledApp({List<String> permissions = const ['Network Access', 'Display Server']}) {
  return FlatpakApp(
    name: 'Example Editor',
    description: 'Text and code editor',
    application: 'org.example.Editor',
    version: '2.0.0',
    branch: 'stable',
    arch: 'x86_64',
    runtime: 'org.gnome.Platform',
    origin: 'flathub',
    installation: 'user',
    ref: 'app/org.example.Editor/x86_64/stable',
    active: '1',
    latest: '1',
    size: '45 MB',
    permissions: permissions,
    categories: const ['Utility'],
    keywords: const ['editor'],
  );
}

Widget _wrapWithApp(Widget child) {
  return MaterialApp(
    theme: ThemeData(
      useMaterial3: true,
      extensions: [
        SemanticColors(
          successButton: Colors.green,
          infoButton: Colors.blue,
          warningButton: Colors.red,
          installedItemTint: const Color(0x1F4CAF50),
        ),
      ],
    ),
    home: Scaffold(body: child),
  );
}

void main() {
  group('FlatpakPermissionsState parsing and diffing', () {
    test('parses base metadata and user overrides including negations, modes, and unset-environment', () {
      final state = FlatpakPermissionsState.fromIni(
        baseMetadataIni: _sampleBaseMetadata,
        userOverridesIni: _sampleOverrides,
      );

      // Shared
      expect(state.baseShared['network'], isTrue);
      expect(state.shared['network'], isFalse);
      expect(state.isSharedOverridden('network'), isTrue);
      expect(state.shared['ipc'], isTrue);
      expect(state.isSharedOverridden('ipc'), isFalse);

      // Sockets
      expect(state.sockets['wayland'], isTrue);
      expect(state.sockets['cups'], isTrue);
      expect(state.isSocketOverridden('cups'), isTrue);

      // Devices
      expect(state.devices['dri'], isTrue);
      expect(state.devices['all'], isFalse);

      // Filesystem presets
      expect(state.presetFilesystems['xdg-documents'], const FilesystemPermissionEntry(
        path: 'xdg-documents',
        enabled: true,
        mode: FilesystemAccessMode.ro,
      ));
      expect(state.isPresetFilesystemOverridden('xdg-documents'), isFalse);
      expect(state.presetFilesystems['xdg-download'], const FilesystemPermissionEntry(
        path: 'xdg-download',
        enabled: true,
        mode: FilesystemAccessMode.create,
      ));
      expect(state.isPresetFilesystemOverridden('xdg-download'), isTrue);

      // Custom filesystems
      expect(state.customFilesystems['/opt/shared'], const FilesystemPermissionEntry(
        path: '/opt/shared',
        enabled: true,
        mode: FilesystemAccessMode.ro,
      ));

      // Environment variables
      expect(state.environment['BASE_FLAG'], '1');
      expect(state.environment.containsKey('LOG_LEVEL'), isFalse);
      expect(state.environment['GTK_THEME'], 'Adwaita:dark');
      expect(state.isEnvOverridden('GTK_THEME'), isTrue);
      expect(state.hasAnyDifferenceFromBase, isTrue);
    });

    test('buildOverrideArgsFrom emits only minimal incremental CLI flags', () {
      final loaded = FlatpakPermissionsState.fromIni(
        baseMetadataIni: _sampleBaseMetadata,
        userOverridesIni: '',
      );
      final draft = loaded.copy();

      draft.shared['network'] = false;
      draft.sockets['cups'] = true;
      draft.devices['all'] = true;
      draft.presetFilesystems['xdg-download'] = const FilesystemPermissionEntry(
        path: 'xdg-download',
        enabled: true,
        mode: FilesystemAccessMode.ro,
      );
      draft.presetFilesystems['xdg-documents'] = const FilesystemPermissionEntry(
        path: 'xdg-documents',
        enabled: false,
        mode: FilesystemAccessMode.ro,
      );
      draft.customFilesystems['/mnt/data'] = const FilesystemPermissionEntry(
        path: '/mnt/data',
        enabled: true,
        mode: FilesystemAccessMode.create,
      );
      draft.environment['MY_VAR'] = 'hello';
      draft.environment.remove('LOG_LEVEL');

      final args = draft.buildOverrideArgsFrom(loaded);
      expect(args, containsAll([
        '--unshare=network',
        '--socket=cups',
        '--device=all',
        '--filesystem=xdg-download:ro',
        '--nofilesystem=xdg-documents',
        '--filesystem=/mnt/data:create',
        '--env=MY_VAR=hello',
        '--unset-env=LOG_LEVEL',
      ]));
      // Unchanged permissions must not appear in args.
      expect(args.any((a) => a.contains('ipc')), isFalse);
      expect(args.any((a) => a.contains('wayland')), isFalse);
      expect(args.any((a) => a.contains('BASE_FLAG')), isFalse);
    });

    test('validates custom filesystem paths and environment variable names', () {
      expect(FlatpakPermissionsState.validateCustomFilesystemPath(''), isNotNull);
      expect(FlatpakPermissionsState.validateCustomFilesystemPath('/tmp;evil'), isNotNull);
      expect(FlatpakPermissionsState.validateCustomFilesystemPath('!/mnt/data'), isNotNull);
      expect(FlatpakPermissionsState.validateCustomFilesystemPath('xdg-download'), isNotNull);
      expect(FlatpakPermissionsState.validateCustomFilesystemPath('/mnt/data'), isNull);
      expect(FlatpakPermissionsState.validateCustomFilesystemPath('~/Projects:ro'), isNull);
      expect(FlatpakPermissionsState.validateCustomFilesystemPath('xdg-download/Subfolder'), isNull);

      expect(FlatpakPermissionsState.validateEnvKey(''), isNotNull);
      expect(FlatpakPermissionsState.validateEnvKey('123BAD'), isNotNull);
      expect(FlatpakPermissionsState.validateEnvKey('FOO=BAR'), isNotNull);
      expect(FlatpakPermissionsState.validateEnvKey('GTK_THEME'), isNull);
      expect(FlatpakPermissionsState.validateEnvKey('_CUSTOM_1'), isNull);
    });

    test('detects FlatBag self-app and reports disabled essential permissions', () {
      expect(FlatpakPermissionsState.isFlatbagApp('io.github.undarbiko.flatbag'), isTrue);
      expect(FlatpakPermissionsState.isFlatbagApp('org.example.Editor'), isFalse);
      expect(
        FlatpakPermissionsState.isFlatbagApp('com.custom.FlatBag', runningFlatpakId: 'com.custom.FlatBag'),
        isTrue,
      );

      const flatbagMetadata = '''
[Context]
shared=network;ipc;
sockets=wayland;fallback-x11;
devices=dri;
filesystems=/var/lib/flatpak:ro;xdg-data/flatpak:ro;
''';
      final state = FlatpakPermissionsState.fromIni(baseMetadataIni: flatbagMetadata, userOverridesIni: '');
      expect(state.getDisabledEssentialFlatbagPermissions(), isEmpty);

      final broken = state.copy();
      broken.shared['network'] = false;
      broken.devices['dri'] = false;
      broken.sockets['wayland'] = false;
      broken.sockets['fallback-x11'] = false;
      broken.customFilesystems['/var/lib/flatpak'] = const FilesystemPermissionEntry(
        path: '/var/lib/flatpak',
        enabled: false,
        mode: FilesystemAccessMode.ro,
      );

      final warnings = broken.getDisabledEssentialFlatbagPermissions();
      expect(warnings.any((w) => w.contains('Display server')), isTrue);
      expect(warnings.any((w) => w.contains('GPU Acceleration')), isTrue);
      expect(warnings.any((w) => w.contains('Network access')), isTrue);
      expect(warnings.any((w) => w.contains('/var/lib/flatpak')), isTrue);
    });
  });

  group('FlatpakService permissions commands', () {
    test('routes getAppPermissionsState, applyPermissionOverrides, and resetPermissionOverrides through HostCommandRunner', () async {
      final invocations = <List<String>>[];
      final runner = HostCommandRunner(
        isSandboxed: true,
        runProcess: (executable, arguments) async {
          invocations.add([executable, ...arguments]);
          if (arguments.contains('--show-metadata')) {
            return ProcessResult(0, 0, _sampleBaseMetadata, '');
          }
          if (arguments.contains('--show')) {
            return ProcessResult(0, 0, _sampleOverrides, '');
          }
          return ProcessResult(0, 0, '', '');
        },
      );
      final service = FlatpakService(commandRunner: runner);

      final loaded = await service.getAppPermissionsState('org.example.Editor', installation: 'user');
      expect(loaded.shared['network'], isFalse);
      expect(loaded.sockets['cups'], isTrue);
      expect(invocations, contains(equals(['flatpak-spawn', '--host', 'flatpak', 'info', '--user', '--show-metadata', 'org.example.Editor'])));
      expect(invocations, contains(equals(['flatpak-spawn', '--host', 'flatpak', 'override', '--user', '--show', 'org.example.Editor'])));

      final applyError = await service.applyPermissionOverrides('org.example.Editor', ['--share=network', '--env=FOO=bar']);
      expect(applyError, isNull);
      expect(
        invocations.last,
        equals(['flatpak-spawn', '--host', 'flatpak', 'override', '--user', '--share=network', '--env=FOO=bar', 'org.example.Editor']),
      );

      final resetError = await service.resetPermissionOverrides('org.example.Editor');
      expect(resetError, isNull);
      expect(
        invocations.last,
        equals(['flatpak-spawn', '--host', 'flatpak', 'override', '--user', '--reset', 'org.example.Editor']),
      );
    });
  });

  group('HomeState.updateInstalledAppPermissionsSummary', () {
    test('updates matching installed app permissions and notifies listeners', () {
      final state = HomeState();
      addTearDown(state.dispose);

      state.flatpakInstalledApps = [_makeInstalledApp(permissions: ['Network Access'])];
      int notifyCount = 0;
      state.addListener(() => notifyCount++);

      state.updateInstalledAppPermissionsSummary('org.example.Editor', ['Display Server', 'Home Directory']);
      expect(state.flatpakInstalledApps.single.permissions, ['Display Server', 'Home Directory']);
      expect(notifyCount, 1);
    });
  });

  group('InstalledAppDetailsDialog & PermissionsEditorTab UI', () {
    testWidgets('edits toggles, XDG folders, custom paths, env vars, applies overrides, and updates Details tab', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String currentOverrides = '';
      final appliedArgBatches = <List<String>>[];
      bool resetCalled = false;
      List<String>? lastUpdatedSummary;

      await tester.pumpWidget(
        _wrapWithApp(
          InstalledAppDetailsDialog(
            app: _makeInstalledApp(),
            settings: AppSettings(),
            loadPermissions: () async => FlatpakPermissionsState.fromIni(
              baseMetadataIni: _sampleBaseMetadata,
              userOverridesIni: currentOverrides,
            ),
            applyPermissionOverrides: (args) async {
              appliedArgBatches.add(List<String>.from(args));
              // Simulate the resulting overrides saved by flatpak override.
              currentOverrides = '''
[Context]
shared=!network;
filesystems=xdg-download:ro;/mnt/projects;
unset-environment=LOG_LEVEL;

[Environment]
MY_THEME=dark
''';
              return null;
            },
            resetPermissionOverrides: () async {
              resetCalled = true;
              currentOverrides = '';
              return null;
            },
            onPermissionsUpdated: (labels) => lastUpdatedSummary = labels,
          ),
        ),
      );

      // Starts on Details tab with both tabs visible.
      expect(find.text('Details'), findsOneWidget);
      expect(find.text('Permissions'), findsOneWidget);
      expect(find.text('Technical Details'), findsOneWidget);

      // Switch to Permissions tab.
      await tester.tap(find.text('Permissions'));
      await tester.pumpAndSettle();

      // Apply & Discard start disabled.
      expect(tester.widget<ElevatedButton>(find.byKey(PermissionsEditorTab.applyButtonKey)).onPressed, isNull);
      expect(tester.widget<TextButton>(find.byKey(PermissionsEditorTab.discardButtonKey)).onPressed, isNull);

      // Toggle Network OFF.
      await tester.tap(find.byKey(const Key('perm_shared_network')));
      await tester.pump();

      // Discard reverts the checkbox cleanly.
      expect(tester.widget<TextButton>(find.byKey(PermissionsEditorTab.discardButtonKey)).onPressed, isNotNull);
      await tester.tap(find.byKey(PermissionsEditorTab.discardButtonKey));
      await tester.pump();
      expect(tester.widget<Checkbox>(find.byKey(const Key('perm_shared_network'))).value, isTrue);
      expect(find.byType(Switch), findsNothing);
      expect(tester.widget<ElevatedButton>(find.byKey(PermissionsEditorTab.applyButtonKey)).onPressed, isNull);

      // Now make real edits across Share, XDG Folders, Custom Paths, and Env Vars.
      await tester.tap(find.byKey(const Key('perm_shared_network')));
      await tester.pump();

      final downloadToggle = find.byKey(const Key('perm_fs_xdg-download'));
      await tester.ensureVisible(downloadToggle);
      await tester.pumpAndSettle();
      await tester.tap(downloadToggle);
      await tester.pumpAndSettle();

      // Change xdg-download access mode to Read-Only.
      final downloadModeDropdown = find.byKey(const Key('perm_fs_mode_xdg-download'));
      await tester.ensureVisible(downloadModeDropdown);
      await tester.tap(downloadModeDropdown);
      await tester.pumpAndSettle();
      expect(find.byKey(AppDropdown.popupSurfaceKey), findsOneWidget);
      await tester.tap(find.text('Read-Only').last);
      await tester.pumpAndSettle();

      // Add a custom path.
      final pathInput = find.byKey(PermissionsEditorTab.customPathInputKey);
      await tester.ensureVisible(pathInput);
      await tester.enterText(pathInput, '/mnt/projects');
      await tester.tap(find.byKey(PermissionsEditorTab.addPathButtonKey));
      await tester.pump();
      expect(find.text('/mnt/projects'), findsOneWidget);

      // Remove base env var LOG_LEVEL and add MY_THEME=dark.
      final removeLogLevel = find.byKey(const Key('perm_env_remove_LOG_LEVEL'));
      await tester.ensureVisible(removeLogLevel);
      await tester.tap(removeLogLevel);
      await tester.pump();

      final envKeyInput = find.byKey(PermissionsEditorTab.envKeyInputKey);
      final envValueInput = find.byKey(PermissionsEditorTab.envValueInputKey);
      await tester.ensureVisible(envKeyInput);
      await tester.enterText(envKeyInput, 'MY_THEME');
      await tester.enterText(envValueInput, 'dark');
      await tester.tap(find.byKey(PermissionsEditorTab.addEnvButtonKey));
      await tester.pump();
      expect(find.text('MY_THEME=dark'), findsOneWidget);

      // Click Apply and verify exact incremental CLI flags.
      await tester.tap(find.byKey(PermissionsEditorTab.applyButtonKey));
      await tester.pumpAndSettle();

      expect(appliedArgBatches.length, 1);
      expect(appliedArgBatches.single, containsAll([
        '--unshare=network',
        '--filesystem=xdg-download:ro',
        '--filesystem=/mnt/projects',
        '--env=MY_THEME=dark',
        '--unset-env=LOG_LEVEL',
      ]));
      expect(lastUpdatedSummary, isNotNull);
      expect(lastUpdatedSummary, isNot(contains('Network Access')));
      expect(find.textContaining('Permissions updated for Example Editor'), findsOneWidget);

      // Reset to Defaults prompts for confirmation and resets when confirmed.
      await tester.tap(find.byKey(PermissionsEditorTab.resetButtonKey));
      await tester.pumpAndSettle();
      expect(find.text('Reset Permissions to Defaults'), findsOneWidget);
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      expect(resetCalled, isTrue);
      expect(lastUpdatedSummary, contains('Network Access'));
      expect(find.textContaining('Permissions reset to defaults'), findsOneWidget);
    });

    testWidgets('shows retry UI when loading permissions fails', (tester) async {
      int attempts = 0;

      await tester.pumpWidget(
        _wrapWithApp(
          PermissionsEditorTab(
            appId: 'org.example.Editor',
            appName: 'Example Editor',
            loadPermissions: () async {
              attempts++;
              if (attempts == 1) {
                throw Exception('flatpak info failed');
              }
              return FlatpakPermissionsState.fromIni(baseMetadataIni: _sampleBaseMetadata, userOverridesIni: '');
            },
            applyOverrides: (_) async => null,
            resetOverrides: () async => null,
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Unable to load sandbox permissions'), findsOneWidget);
      expect(find.text('flatpak info failed'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(find.text('Share'), findsOneWidget);
    });

    testWidgets('warns and requires confirmation when disabling essential permissions on FlatBag itself', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const flatbagBaseMetadata = '''
[Context]
shared=network;ipc;
sockets=wayland;fallback-x11;
devices=dri;
filesystems=/var/lib/flatpak:ro;xdg-data/flatpak:ro;
''';
      final appliedBatches = <List<String>>[];

      await tester.pumpWidget(
        _wrapWithApp(
          PermissionsEditorTab(
            appId: FlatpakPermissionsState.flatbagAppId,
            appName: 'FlatBag',
            loadPermissions: () async => FlatpakPermissionsState.fromIni(
              baseMetadataIni: flatbagBaseMetadata,
              userOverridesIni: '',
            ),
            applyOverrides: (args) async {
              appliedBatches.add(List<String>.from(args));
              return null;
            },
            resetOverrides: () async => null,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Self-edit info banner is shown initially, without critical warning banner.
      expect(find.byKey(PermissionsEditorTab.selfEditBannerKey), findsOneWidget);
      expect(find.byKey(PermissionsEditorTab.essentialWarningBannerKey), findsNothing);

      // Uncheck Network -> critical warning banner appears with recovery command.
      await tester.tap(find.byKey(const Key('perm_shared_network')));
      await tester.pump();
      expect(find.byKey(PermissionsEditorTab.essentialWarningBannerKey), findsOneWidget);
      expect(find.textContaining('flatpak override --user --reset io.github.undarbiko.flatbag'), findsOneWidget);

      // Clicking Apply shows confirmation dialog; Cancel aborts without applying.
      await tester.tap(find.byKey(PermissionsEditorTab.applyButtonKey));
      await tester.pumpAndSettle();
      expect(find.byKey(PermissionsEditorTab.selfWarningDialogKey), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(appliedBatches, isEmpty);

      // Clicking Apply and confirming with "Apply Anyway" applies the override.
      await tester.tap(find.byKey(PermissionsEditorTab.applyButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply Anyway'));
      await tester.pumpAndSettle();
      expect(appliedBatches, [
        ['--unshare=network'],
      ]);
    });
  });
}
