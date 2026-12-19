import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/main.dart';
import 'package:flatbag/services/flatpak_service.dart';
import 'package:flatbag/services/host_command_runner.dart';

void main() {
  group('FlatpakService sandbox-safe host data access', () {
    test('resolveFlatpakRoots ignores sandboxed XDG_DATA_HOME, respects env overrides, and orders by scope', () {
      final service = FlatpakService(
        environment: const {
          'HOME': '/home/alice',
          'XDG_DATA_HOME': '/home/alice/.var/app/io.github.undarbiko.flatbag/data',
        },
      );

      expect(service.resolveFlatpakRoots(installation: 'user'), [
        '/home/alice/.local/share/flatpak',
        '/var/lib/flatpak',
      ]);
      expect(service.resolveFlatpakRoots(installation: 'system'), [
        '/var/lib/flatpak',
        '/home/alice/.local/share/flatpak',
      ]);

      final customEnvService = FlatpakService(
        environment: const {
          'HOME': '/home/alice',
          'FLATPAK_USER_DIR': '/custom/user/flatpak',
          'FLATPAK_SYSTEM_DIR': '/custom/system/flatpak',
        },
      );
      expect(customEnvService.resolveFlatpakRoots(installation: 'system'), [
        '/custom/system/flatpak',
        '/custom/user/flatpak',
      ]);
    });

    test('reads scope-matched metadata, icons, categories, and install date from read-only Flatpak roots', () async {
      final tempRoot = await Directory.systemTemp.createTemp('flatbag_sandbox_roots_');
      addTearDown(() => tempRoot.delete(recursive: true));

      final userRoot = Directory('${tempRoot.path}/user_flatpak');
      final systemRoot = Directory('${tempRoot.path}/system_flatpak');

      // Create distinct user and system installations for the same app ID to verify scope ordering.
      const appId = 'org.example.Editor';
      await Directory('${userRoot.path}/app/$appId/current/active').create(recursive: true);
      await File('${userRoot.path}/app/$appId/current/active/metadata').writeAsString('''
[Application]
name=$appId

[Context]
shared=network;
filesystems=home;
''');
      await Directory('${userRoot.path}/exports/share/applications').create(recursive: true);
      await File('${userRoot.path}/exports/share/applications/$appId.desktop').writeAsString('''
[Desktop Entry]
Name=Editor
Categories=Development;Utility;
Keywords=text;code;
Icon=$appId
''');
      await Directory('${userRoot.path}/exports/share/icons/hicolor/scalable/apps').create(recursive: true);
      final userIcon = File('${userRoot.path}/exports/share/icons/hicolor/scalable/apps/$appId.svg');
      await userIcon.writeAsString('<svg></svg>');

      await Directory('${systemRoot.path}/app/$appId/current/active').create(recursive: true);
      await File('${systemRoot.path}/app/$appId/current/active/metadata').writeAsString('''
[Application]
name=$appId

[Context]
sockets=wayland;pulseaudio;
devices=all;
''');
      await Directory('${systemRoot.path}/exports/share/applications').create(recursive: true);
      await File('${systemRoot.path}/exports/share/applications/$appId.desktop').writeAsString('''
[Desktop Entry]
Name=Editor
Categories=Office;
Icon=$appId
''');
      await Directory('${systemRoot.path}/exports/share/icons/hicolor/128x128/apps').create(recursive: true);
      final systemIcon = File('${systemRoot.path}/exports/share/icons/hicolor/128x128/apps/$appId.png');
      await systemIcon.writeAsBytes(const [0, 1, 2, 3]);

      final runner = HostCommandRunner(
        isSandboxed: true,
        runProcess: (executable, arguments) async {
          return ProcessResult(
            1,
            0,
            'Editor\tUser editor\t$appId\t1.0\tstable\tx86_64\truntime\tflathub\tuser\tref1\ta\ta\t20 MB\n'
            'Editor\tSystem editor\t$appId\t1.0\tstable\tx86_64\truntime\tflathub\tsystem\tref2\tb\tb\t20 MB\n',
            '',
          );
        },
      );

      final service = FlatpakService(
        commandRunner: runner,
        userFlatpakDir: userRoot.path,
        systemFlatpakDir: systemRoot.path,
      );

      final apps = await service.getInstalledApps();
      expect(apps, hasLength(2));

      final userApp = apps[0];
      expect(userApp.installation, 'user');
      expect(userApp.categories, ['Development', 'Utility']);
      expect(userApp.keywords, ['text', 'code']);
      expect(userApp.iconPath, userIcon.path);
      expect(userApp.installDate, isNotNull);
      expect(userApp.permissions, containsAll(['Network Access', 'Home Directory']));

      final systemApp = apps[1];
      expect(systemApp.installation, 'system');
      expect(systemApp.categories, ['Office']);
      expect(systemApp.iconPath, systemIcon.path);
      expect(systemApp.installDate, isNotNull);
      expect(
        systemApp.permissions,
        containsAll(['Display Server', 'Audio Output', 'Hardware Devices (Webcam, USB, TPM, etc.)']),
      );
    });

    test('falls back to flatpak info --show-permissions via HostCommandRunner when metadata files are inaccessible', () async {
      final invocations = <List<String>>[];
      final runner = HostCommandRunner(
        isSandboxed: true,
        runProcess: (executable, arguments) async {
          invocations.add([executable, ...arguments]);
          if (arguments.contains('list')) {
            return ProcessResult(
              1,
              0,
              'Player\tMedia\torg.example.Player\t2.0\tstable\tx86_64\truntime\tflathub\tsystem\tref\ta\ta\t50 MB\n',
              '',
            );
          }
          if (arguments.contains('--show-permissions')) {
            return ProcessResult(2, 0, '[Context]\nshared=network;ipc;\nsockets=wayland;\n', '');
          }
          return ProcessResult(3, 1, '', 'unsupported');
        },
      );

      final service = FlatpakService(
        commandRunner: runner,
        userFlatpakDir: '/nonexistent/user/flatpak',
        systemFlatpakDir: '/nonexistent/system/flatpak',
      );

      final apps = await service.getInstalledApps();
      expect(apps, hasLength(1));
      expect(apps.first.permissions, containsAll(['Network Access', 'Inter-Process Comm. (IPC)', 'Display Server']));
      expect(
        invocations,
        contains(equals(['flatpak-spawn', '--host', 'flatpak', 'info', '--system', '--show-permissions', 'org.example.Player'])),
      );
    });

    test('parsePermissionsMetadata handles strict sandboxes and missing sections', () {
      expect(
        FlatpakService.parsePermissionsMetadata('[Context]\n'),
        ['Strict Sandbox (No external access)'],
      );
      expect(FlatpakService.parsePermissionsMetadata('[Application]\nname=foo\n'), isNull);
    });
  });

  group('resolveWindowIconPath', () {
    test('prefers bundled Flutter assets relative to resolved executable', () {
      final path = resolveWindowIconPath(
        resolvedExecutable: '/opt/flatbag/flatbag',
        fileExists: (p) => p == '/opt/flatbag/data/flutter_assets/icons/flat_bag_128.png' || p == 'icons/flat_bag_128.png',
      );
      expect(path, '/opt/flatbag/data/flutter_assets/icons/flat_bag_128.png');
    });

    test('falls back to /app/share hicolor icon when running from /app/bin/flatbag', () {
      final path = resolveWindowIconPath(
        resolvedExecutable: '/app/bin/flatbag',
        fileExists: (p) => p == '/app/share/icons/hicolor/128x128/apps/io.github.undarbiko.flatbag.png',
      );
      expect(path, '/app/share/icons/hicolor/128x128/apps/io.github.undarbiko.flatbag.png');
    });

    test('falls back to working-directory icon in dev and returns null if missing', () {
      expect(
        resolveWindowIconPath(
          resolvedExecutable: '/tmp/flutter_tester',
          fileExists: (p) => p == 'icons/flat_bag_128.png',
        ),
        'icons/flat_bag_128.png',
      );
      expect(
        resolveWindowIconPath(
          resolvedExecutable: '/tmp/flutter_tester',
          fileExists: (_) => false,
        ),
        isNull,
      );
    });
  });
}
