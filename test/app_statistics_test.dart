import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:flatbag/components/app_dropdown.dart';
import 'package:flatbag/components/local_statistics_tab.dart';
import 'package:flatbag/components/remote_statistics_tab.dart';
import 'package:flatbag/main.dart';
import 'package:flatbag/models/app_settings.dart';
import 'package:flatbag/models/app_statistics.dart';
import 'package:flatbag/models/flatpak_app.dart';
import 'package:flatbag/models/flatpak_remote_app.dart';
import 'package:flatbag/screens/installed_app_details_dialog.dart';
import 'package:flatbag/screens/remote_app_details_dialog.dart';
import 'package:flatbag/services/app_usage_service.dart';
import 'package:flatbag/services/flathub_service.dart';
import 'package:flatbag/services/flatpak_service.dart';
import 'package:flatbag/services/host_command_runner.dart';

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

FlatpakRemoteApp _makeRemoteApp() {
  return FlatpakRemoteApp(
    flatpakAppId: 'org.gimp.GIMP',
    name: 'GIMP',
    summary: 'Create images and edit photographs',
    categories: const ['Graphics'],
    screenshots: const [],
    releases: const [],
    isInstalled: false,
  );
}

FlatpakApp _makeInstalledApp() {
  return FlatpakApp(
    name: 'Gods Deluxe',
    description: 'Action platformer',
    application: 'io.github.jotd666.gods-deluxe',
    version: '1.0',
    branch: 'stable',
    arch: 'x86_64',
    runtime: 'org.freedesktop.Platform',
    origin: 'flathub',
    installation: 'user',
    ref: 'app/io.github.jotd666.gods-deluxe/x86_64/stable',
    active: '1',
    latest: '1',
    size: '40 MB',
    permissions: const ['Display Server'],
    categories: const ['Game'],
    keywords: const [],
  );
}

void main() {
  group('AppStatistics models and formatters', () {
    test('parses Flathub stats JSON and sorts daily installs chronologically', () {
      final stats = FlathubAppStats.fromJson('org.gimp.GIMP', {
        'id': 'org.gimp.GIMP',
        'installs_total': 1234567,
        'installs_last_month': 45000,
        'installs_last_7_days': 9800,
        'installs_per_day': {
          '2026-12-18': 1500,
          '2026-12-16': 1100,
          '2026-12-17': 1300,
        },
      });

      expect(stats.installsTotal, 1234567);
      expect(stats.installsLastMonth, 45000);
      expect(stats.installsLast7Days, 9800);
      expect(stats.dailyInstalls.map((d) => d.date).toList(), ['2026-12-16', '2026-12-17', '2026-12-18']);
      expect(AppStatisticsFormatter.formatCount(1234567), '1,234,567');
      expect(AppStatisticsFormatter.formatDuration(const Duration(hours: 2, minutes: 5, seconds: 10)), '2h 5m');
      expect(AppStatisticsFormatter.formatDuration(const Duration(minutes: 4, seconds: 12)), '4m 12s');
      expect(AppStatisticsFormatter.formatDuration(const Duration(seconds: 9)), '9s');
    });

    test('escapes hyphenated Flatpak IDs and parses systemd journal output with wall clock time and peak memory', () {
      const appId = 'io.github.jotd666.gods-deluxe';
      final regex = AppStatisticsFormatter.buildSystemdScopeRegex(appId);
      expect(regex, r'app-flatpak-io\.github\.jotd666\.gods\\x2ddeluxe-[0-9]+\.scope');

      const sampleJournal = r'''
-- Boot 58c4be796c29411b8c68a82425333eae --
1797638367.695542 lintus systemd[974]: Started app-flatpak-io.github.jotd666.gods\x2ddeluxe-166099420.scope.
1797638374.750126 lintus systemd[974]: app-flatpak-io.github.jotd666.gods\x2ddeluxe-166099420.scope: Consumed 1.921s CPU time over 7.053s wall clock time, 123.3M memory peak.
1797640000.000000 lintus systemd[974]: Started app-flatpak-org.other.App-999.scope.
1797645000.000000 lintus systemd[974]: Started app-flatpak-io.github.jotd666.gods\x2ddeluxe-222222.scope.
1797645125.000000 lintus systemd[974]: app-flatpak-io.github.jotd666.gods\x2ddeluxe-222222.scope: Consumed 4.100s CPU time over 2min 5.000s wall clock time, 256M memory peak.
''';

      final sessions = AppStatisticsFormatter.parseSystemdJournalOutput(sampleJournal, appId);
      expect(sessions.length, 2);
      // Sorted newest first.
      expect(sessions[0].effectiveDuration, const Duration(minutes: 2, seconds: 5));
      expect(sessions[0].peakMemory, '256M');
      expect(sessions[1].effectiveDuration, const Duration(milliseconds: 7053));
      expect(sessions[1].peakMemory, '123.3M');

      expect(AppStatisticsFormatter.parseSystemdDuration('1h 2min 3.500s'), const Duration(hours: 1, minutes: 2, seconds: 3, milliseconds: 500));
      expect(AppStatisticsFormatter.parseSystemdDuration('450ms'), const Duration(milliseconds: 450));
    });
  });

  group('FlathubService.getAppStatistics', () {
    test('fetches, caches, handles 404 as null, and throws on HTTP error', () async {
      int callCount = 0;
      final client = MockClient((request) async {
        callCount++;
        if (request.url.path.endsWith('/stats/org.gimp.GIMP')) {
          return http.Response(
            json.encode({
              'id': 'org.gimp.GIMP',
              'installs_total': 500000,
              'installs_last_month': 20000,
              'installs_last_7_days': 4500,
              'installs_per_day': {'2026-12-18': 650},
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/stats/org.example.Missing')) {
          return http.Response('Not found', 404);
        }
        return http.Response('Server Error', 500);
      });

      final service = FlathubService(httpClient: client);
      final first = await service.getAppStatistics('org.gimp.GIMP');
      expect(first?.installsTotal, 500000);
      expect(callCount, 1);

      // Cached on second call without forceRefresh.
      final cached = await service.getAppStatistics('org.gimp.GIMP');
      expect(cached?.installsTotal, 500000);
      expect(callCount, 1);

      // Force refresh bypasses cache.
      await service.getAppStatistics('org.gimp.GIMP', forceRefresh: true);
      expect(callCount, 2);

      // 404 returns null cleanly.
      expect(await service.getAppStatistics('org.example.Missing'), isNull);

      // 500 throws an Exception.
      expect(() => service.getAppStatistics('org.example.Error'), throwsException);
    });
  });

  group('AppUsageService local persistence', () {
    test('records start, completes duration, removes failed launch, aggregates 30-day window, and clears history', () async {
      final tempDir = await Directory.systemTemp.createTemp('flatbag_usage_test_');
      addTearDown(() => tempDir.delete(recursive: true));
      final service = AppUsageService(storageFile: File('${tempDir.path}/usage_history.json'));

      final now = DateTime(2026, 12, 19, 12, 0);
      final oldLaunch = now.subtract(const Duration(days: 45));
      final recentLaunch = now.subtract(const Duration(hours: 2));
      final failedLaunch = now.subtract(const Duration(minutes: 10));

      await service.recordLaunchStart('org.gimp.GIMP', oldLaunch);
      await service.completeLaunchSession('org.gimp.GIMP', oldLaunch, oldLaunch.add(const Duration(minutes: 10)));

      await service.recordLaunchStart('org.gimp.GIMP', recentLaunch);
      await service.completeLaunchSession('org.gimp.GIMP', recentLaunch, recentLaunch.add(const Duration(minutes: 5)));

      await service.recordLaunchStart('org.gimp.GIMP', failedLaunch);
      await service.removeLaunchSession('org.gimp.GIMP', failedLaunch);

      final summary = await service.getLocalUsageSummary('org.gimp.GIMP', now: now);
      expect(summary.totalLaunches, 2);
      expect(summary.launchesLast30Days, 1);
      expect(summary.totalDuration, const Duration(minutes: 15));
      expect(summary.lastLaunched, recentLaunch);

      await service.clearAppHistory('org.gimp.GIMP');
      final cleared = await service.getLocalUsageSummary('org.gimp.GIMP', now: now);
      expect(cleared.totalLaunches, 0);
    });
  });

  group('FlatpakService.scanSystemJournalUsage', () {
    test('routes journalctl via HostCommandRunner and handles empty exit code 1 cleanly', () async {
      final invocations = <List<String>>[];
      bool returnEmpty = false;
      final runner = HostCommandRunner(
        isSandboxed: true,
        runProcess: (executable, arguments) async {
          invocations.add([executable, ...arguments]);
          if (returnEmpty) {
            return ProcessResult(0, 1, '', '');
          }
          return ProcessResult(
            0,
            0,
            '1797660536.836477 lintus systemd[974]: Started app-flatpak-org.openttd.OpenTTD-788020076.scope.\n'
            '1797660553.437794 lintus systemd[974]: app-flatpak-org.openttd.OpenTTD-788020076.scope: Consumed 3.472s CPU time over 16.601s wall clock time, 391.8M memory peak.\n',
            '',
          );
        },
      );
      final service = FlatpakService(commandRunner: runner);

      final result = await service.scanSystemJournalUsage('org.openttd.OpenTTD', lookbackDays: 30);
      expect(result.error, isNull);
      expect(result.summary.totalLaunches, 1);
      expect(result.summary.sessions.single.peakMemory, '391.8M');
      expect(
        invocations.single.take(4).toList(),
        ['flatpak-spawn', '--host', 'journalctl', '--user'],
      );

      returnEmpty = true;
      final emptyResult = await service.scanSystemJournalUsage('org.openttd.OpenTTD', lookbackDays: 7);
      expect(emptyResult.error, isNull);
      expect(emptyResult.summary.totalLaunches, 0);
    });
  });

  group('RemoteAppDetailsDialog Statistics tab (lazy fetch)', () {
    testWidgets('does not query Flathub until user switches to Statistics tab, then renders metrics and chart', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      int fetchCalls = 0;

      await tester.pumpWidget(
        _wrapWithApp(
          RemoteAppDetailsDialog(
            app: _makeRemoteApp(),
            settings: AppSettings(),
            loadStatistics: ({bool forceRefresh = false}) async {
              fetchCalls++;
              return const FlathubAppStats(
                appId: 'org.gimp.GIMP',
                installsTotal: 987654,
                installsLastMonth: 32100,
                installsLast7Days: 7400,
                dailyInstalls: [
                  DailyInstallStat(date: '2026-12-17', installs: 1000),
                  DailyInstallStat(date: '2026-12-18', installs: 1250),
                ],
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Still on Details tab -> must NOT have fetched stats yet.
      expect(fetchCalls, 0);

      // Switch to Statistics tab -> triggers lazy fetch once.
      await tester.tap(find.text('Statistics'));
      await tester.pumpAndSettle();
      expect(fetchCalls, 1);
      expect(find.text('987,654'), findsOneWidget);
      expect(find.text('32,100'), findsOneWidget);
      expect(find.text('7,400'), findsOneWidget);
      expect(find.textContaining('Peak: 1,250 on 2026-12-18'), findsOneWidget);

      // Switching away and back preserves loaded state without re-fetching.
      await tester.tap(find.text('Details'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Statistics'));
      await tester.pumpAndSettle();
      expect(fetchCalls, 1);

      // Explicit refresh button triggers forceRefresh.
      await tester.tap(find.byKey(RemoteStatisticsTab.refreshButtonKey));
      await tester.pumpAndSettle();
      expect(fetchCalls, 2);
    });
  });

  group('InstalledAppDetailsDialog Statistics tab (Option C)', () {
    testWidgets('shows FlatBag launch history immediately and only scans journalctl when button is pressed', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      bool cleared = false;
      final scannedLookbacks = <int>[];
      final sampleStart = DateTime(2026, 12, 19, 10, 0);

      await tester.pumpWidget(
        _wrapWithApp(
          InstalledAppDetailsDialog(
            app: _makeInstalledApp(),
            settings: AppSettings(),
            loadLocalUsage: () async {
              if (cleared) return LocalUsageSummary.fromSessions(const []);
              return LocalUsageSummary.fromSessions([
                AppLaunchSession(startedAt: sampleStart, duration: const Duration(minutes: 12)),
              ], now: DateTime(2026, 12, 19, 12, 0));
            },
            clearLocalUsage: () async => cleared = true,
            scanSystemJournal: ({required int lookbackDays}) async {
              scannedLookbacks.add(lookbackDays);
              return SystemJournalUsageResult(
                lookbackDays: lookbackDays,
                summary: LocalUsageSummary.fromSessions([
                  AppLaunchSession(
                    startedAt: DateTime(2026, 12, 18, 15, 30),
                    duration: const Duration(minutes: 25),
                    peakMemory: '310M',
                  ),
                ], now: DateTime(2026, 12, 19, 12, 0)),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Statistics tab.
      await tester.tap(find.text('Statistics'));
      await tester.pumpAndSettle();

      // Local FlatBag history is displayed immediately; journal scan has NOT run automatically.
      expect(find.text('12m'), findsAtLeastNWidgets(1));
      expect(scannedLookbacks, isEmpty);

      // Select Last 90 Days and click Scan System Journal explicitly.
      final dropdown = find.byKey(LocalStatisticsTab.lookbackDropdownKey);
      await tester.ensureVisible(dropdown);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      expect(find.byKey(AppDropdown.popupSurfaceKey), findsOneWidget);
      await tester.tap(find.text('Last 90 Days').last);
      await tester.pumpAndSettle();

      final scanButton = find.byKey(LocalStatisticsTab.scanJournalButtonKey);
      await tester.ensureVisible(scanButton);
      await tester.tap(scanButton);
      await tester.pumpAndSettle();

      expect(scannedLookbacks, [90]);
      expect(find.text('Runs (Last 90d)'), findsOneWidget);
      expect(find.text('25m'), findsAtLeastNWidgets(1));
      expect(find.text('Peak 310M'), findsOneWidget);

      // Clear FlatBag launch history.
      final clearButton = find.byKey(LocalStatisticsTab.clearHistoryButtonKey);
      await tester.ensureVisible(clearButton);
      await tester.tap(clearButton);
      await tester.pumpAndSettle();
      expect(cleared, isTrue);
      expect(find.textContaining('No launches recorded from FlatBag yet'), findsOneWidget);
    });
  });
}
