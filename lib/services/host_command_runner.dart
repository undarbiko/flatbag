import 'dart:io';

/// Signature matching [Process.run] for dependency injection in tests.
typedef ProcessRunFn = Future<ProcessResult> Function(String executable, List<String> arguments);

/// Signature matching [Process.start] for dependency injection in tests.
typedef ProcessStartFn = Future<Process> Function(String executable, List<String> arguments);

/// Centralized runner for executing host binaries such as `flatpak` and desktop cache refresh tools.
///
/// Detects Flatpak sandbox execution (`FLATPAK_ID` or `/.flatpak-info`) and wraps commands with
/// `flatpak-spawn --host` (requiring `--talk-name=org.freedesktop.Flatpak` in the Flatpak manifest).
class HostCommandRunner {
  static const String flatpakInfoPath = '/.flatpak-info';

  final bool isSandboxed;
  final ProcessRunFn _runProcess;
  final ProcessStartFn _startProcess;

  HostCommandRunner({
    bool? isSandboxed,
    Map<String, String>? environment,
    bool Function(String path)? fileExists,
    ProcessRunFn? runProcess,
    ProcessStartFn? startProcess,
  }) : isSandboxed = isSandboxed ?? detectFlatpakSandbox(environment: environment, fileExists: fileExists),
       _runProcess = runProcess ?? Process.run,
       _startProcess = startProcess ?? Process.start;

  /// Returns true when the current process is executing inside a Flatpak sandbox.
  static bool detectFlatpakSandbox({
    Map<String, String>? environment,
    bool Function(String path)? fileExists,
  }) {
    final env = environment ?? Platform.environment;
    final flatpakId = env['FLATPAK_ID'];
    if (flatpakId != null && flatpakId.trim().isNotEmpty) {
      return true;
    }
    final checkExists = fileExists ?? ((path) => File(path).existsSync());
    return checkExists(flatpakInfoPath);
  }

  /// Resolves [executable] and [arguments] for native execution or `flatpak-spawn --host`.
  ({String executable, List<String> arguments}) resolveCommand(String executable, List<String> arguments) {
    if (!isSandboxed) {
      return (executable: executable, arguments: List<String>.unmodifiable(arguments));
    }
    return (
      executable: 'flatpak-spawn',
      arguments: List<String>.unmodifiable(['--host', executable, ...arguments]),
    );
  }

  /// Executes a host command to completion and returns its [ProcessResult].
  Future<ProcessResult> run(String executable, List<String> arguments) {
    final resolved = resolveCommand(executable, arguments);
    return _runProcess(resolved.executable, resolved.arguments);
  }

  /// Starts a streaming host process and returns the [Process] handle.
  Future<Process> start(String executable, List<String> arguments) {
    final resolved = resolveCommand(executable, arguments);
    return _startProcess(resolved.executable, resolved.arguments);
  }

  /// Executes an optional host command (e.g. desktop menu cache refresh) and ignores errors.
  Future<void> runBestEffort(String executable, List<String> arguments) async {
    try {
      await run(executable, arguments);
    } catch (_) {
      // Optional desktop utilities (e.g. kbuildsycoca5/6 on GNOME) may not exist on the host.
    }
  }
}
