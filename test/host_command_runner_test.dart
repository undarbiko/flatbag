import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/services/flatpak_service.dart';
import 'package:flatbag/services/host_command_runner.dart';

class _FakeProcess implements Process {
  final int _exitCode;
  final List<String> _stdoutLines;
  final List<String> _stderrLines;

  _FakeProcess({
    int exitCode = 0,
    List<String> stdoutLines = const [],
    List<String> stderrLines = const [],
  }) : _exitCode = exitCode,
       _stdoutLines = stdoutLines,
       _stderrLines = stderrLines;

  @override
  Future<int> get exitCode => Future.value(_exitCode);

  @override
  Stream<List<int>> get stdout => Stream.fromIterable(_stdoutLines.map((l) => utf8.encode('$l\n')));

  @override
  Stream<List<int>> get stderr => Stream.fromIterable(_stderrLines.map((l) => utf8.encode('$l\n')));

  @override
  IOSink get stdin => throw UnimplementedError();

  @override
  int get pid => 12345;

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) => true;
}

void main() {
  group('HostCommandRunner sandbox detection and resolution', () {
    test('detects Flatpak sandbox via FLATPAK_ID or /.flatpak-info', () {
      expect(
        HostCommandRunner.detectFlatpakSandbox(
          environment: const {'FLATPAK_ID': 'io.github.undarbiko.flatbag'},
          fileExists: (_) => false,
        ),
        isTrue,
      );

      expect(
        HostCommandRunner.detectFlatpakSandbox(
          environment: const {},
          fileExists: (path) => path == HostCommandRunner.flatpakInfoPath,
        ),
        isTrue,
      );

      expect(
        HostCommandRunner.detectFlatpakSandbox(
          environment: const {'FLATPAK_ID': '   '},
          fileExists: (_) => false,
        ),
        isFalse,
      );
    });

    test('resolves commands natively when not sandboxed and wraps with flatpak-spawn --host when sandboxed', () {
      final nativeRunner = HostCommandRunner(isSandboxed: false);
      final nativeResolved = nativeRunner.resolveCommand('flatpak', ['list', '--app']);
      expect(nativeResolved.executable, 'flatpak');
      expect(nativeResolved.arguments, ['list', '--app']);

      final sandboxRunner = HostCommandRunner(isSandboxed: true);
      final sandboxResolved = sandboxRunner.resolveCommand('flatpak', ['list', '--app']);
      expect(sandboxResolved.executable, 'flatpak-spawn');
      expect(sandboxResolved.arguments, ['--host', 'flatpak', 'list', '--app']);
    });

    test('runBestEffort swallows asynchronous process exceptions cleanly', () async {
      final invocations = <(String, List<String>)>[];
      final runner = HostCommandRunner(
        isSandboxed: true,
        runProcess: (executable, arguments) async {
          invocations.add((executable, arguments));
          throw ProcessException(executable, arguments, 'No such file or directory', 2);
        },
      );

      await runner.runBestEffort('kbuildsycoca5', ['--noincremental']);
      expect(invocations.map((c) => [c.$1, ...c.$2]).toList(), [
        ['flatpak-spawn', '--host', 'kbuildsycoca5', '--noincremental'],
      ]);
    });
  });

  group('FlatpakService command routing through HostCommandRunner', () {
    test('routes list, run, updates, and remote download sizes through flatpak-spawn --host when sandboxed', () async {
      final runCalls = <(String, List<String>)>[];
      final runner = HostCommandRunner(
        isSandboxed: true,
        runProcess: (executable, arguments) async {
          runCalls.add((executable, arguments));
          if (arguments.contains('list')) {
            return ProcessResult(
              1,
              0,
              'VLC\tMedia player\torg.videolan.VLC\t3.0.20\tstable\tx86_64\torg.kde.Platform\tflathub\tsystem\tapp/org.videolan.VLC/x86_64/stable\taaa\taaa\t120 MB\n',
              '',
            );
          }
          if (arguments.contains('--updates')) {
            return ProcessResult(
              2,
              0,
              'VLC\tMedia player\torg.videolan.VLC\t3.0.21\tstable\tx86_64\tflathub\n',
              '',
            );
          }
          if (arguments.contains('--system')) {
            return ProcessResult(3, 0, 'org.videolan.VLC\t45.2 MB\norg.gimp.GIMP\t120.0 MB\n', '');
          }
          if (arguments.contains('--user')) {
            return ProcessResult(4, 0, 'org.videolan.VLC\t44.0 MB\norg.mozilla.firefox\t95.5 MB\n', '');
          }
          return ProcessResult(5, 0, '', '');
        },
      );
      final service = FlatpakService(commandRunner: runner);

      final installed = await service.getInstalledApps();
      expect(installed, hasLength(1));
      expect(installed.first.application, 'org.videolan.VLC');

      final runCode = await service.executeAppCommand('org.videolan.VLC');
      expect(runCode, 0);

      final updates = await service.getUpdates();
      expect(updates, hasLength(1));
      expect(updates.first.version, '3.0.21');

      final sizes = await service.getRemoteDownloadSizes();
      expect(sizes['org.videolan.VLC'], '45.2 MB'); // System scope preferred over user scope
      expect(sizes['org.gimp.GIMP'], '120.0 MB');
      expect(sizes['org.mozilla.firefox'], '95.5 MB');

      for (final call in runCalls) {
        expect(call.$1, 'flatpak-spawn');
        expect(call.$2.take(2).toList(), ['--host', 'flatpak']);
      }
    });

    test('routes install, update, and uninstall + desktop cache refreshes through flatpak-spawn --host', () async {
      final startCalls = <(String, List<String>)>[];
      final runCalls = <(String, List<String>)>[];
      final runner = HostCommandRunner(
        isSandboxed: true,
        startProcess: (executable, arguments) async {
          startCalls.add((executable, arguments));
          return _FakeProcess(exitCode: 0, stdoutLines: const ['Done']);
        },
        runProcess: (executable, arguments) async {
          runCalls.add((executable, arguments));
          // Simulate missing KDE binary on GNOME to ensure uninstall still completes cleanly.
          if (arguments.contains('kbuildsycoca5')) {
            throw ProcessException(executable, arguments, 'Not found', 2);
          }
          return ProcessResult(10, 0, '', '');
        },
      );
      final service = FlatpakService(commandRunner: runner);

      expect(await service.installAppCommand('org.videolan.VLC', isSystem: false), 0);
      expect(await service.updateAppCommand('org.videolan.VLC'), 0);
      expect(await service.uninstallAppCommand('org.videolan.VLC', 'user', deleteData: true), 0);

      expect(startCalls.map((c) => [c.$1, ...c.$2]).toList(), [
        ['flatpak-spawn', '--host', 'flatpak', 'install', '-y', '--noninteractive', '-v', '--user', 'flathub', 'org.videolan.VLC'],
        ['flatpak-spawn', '--host', 'flatpak', 'update', '-y', '-v', 'org.videolan.VLC'],
        ['flatpak-spawn', '--host', 'flatpak', 'uninstall', '-y', '-v', '--delete-data', '--user', 'org.videolan.VLC'],
      ]);

      // Desktop cache refresh tools run on host via flatpak-spawn --host when HOME is set.
      if (Platform.environment['HOME'] != null) {
        final hostBinaries = runCalls.map((c) => c.$2[1]).toSet();
        expect(hostBinaries, containsAll(['update-desktop-database', 'kbuildsycoca6', 'kbuildsycoca5']));
        for (final call in runCalls) {
          expect(call.$1, 'flatpak-spawn');
          expect(call.$2.first, '--host');
        }
      }
    });
  });
}
