import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/models/flatpak_remote_app.dart';
import 'package:flatbag/screens/installed_apps_view.dart';
import 'package:flatbag/screens/remote_apps_view.dart';
import 'package:flatbag/screens/updates_view.dart';
import 'package:flatbag/services/flathub_service.dart';
import 'package:flatbag/services/flatpak_service.dart';
import 'package:flatbag/services/host_command_runner.dart';
import 'package:flatbag/state/home_state.dart';

class _OfflineFlathubService extends FlathubService {
  final List<FlatpakRemoteApp> cachedApps;

  _OfflineFlathubService({this.cachedApps = const []});

  @override
  Future<List<FlatpakRemoteApp>> getRemoteApps({bool forceRefresh = false, bool allowNetwork = true}) async {
    lastRemoteError = 'SocketException: Failed host lookup';
    return cachedApps;
  }

  @override
  Future<void> fetchAndSaveRemoteAppsInBackground({Function(String)? onLog, bool forceRefresh = false}) async {
    onLog?.call('Error: SocketException: Failed host lookup');
    onLog?.call('DONE');
  }
}

void main() {
  group('FlatpakService missing-remote detection and setup', () {
    test('detects flathub availability independently across user and system scopes', () async {
      final runner = HostCommandRunner(
        isSandboxed: true,
        runProcess: (executable, arguments) async {
          if (arguments.contains('--system')) {
            return ProcessResult(1, 0, 'flathub\nfedora\n', '');
          }
          if (arguments.contains('--user')) {
            return ProcessResult(2, 0, 'flathub-beta\n', '');
          }
          return ProcessResult(3, 1, '', 'error');
        },
      );
      final service = FlatpakService(commandRunner: runner);

      final availability = await service.getFlathubRemoteAvailability();
      expect(availability.system, isTrue);
      expect(availability.user, isFalse);
      expect(availability.hasAny, isTrue);
      expect(availability.hasScope(isSystem: true), isTrue);
      expect(availability.hasScope(isSystem: false), isFalse);
    });

    test('handles failing flatpak remotes gracefully and adds flathub via HostCommandRunner', () async {
      final invocations = <List<String>>[];
      final runner = HostCommandRunner(
        isSandboxed: true,
        runProcess: (executable, arguments) async {
          invocations.add([executable, ...arguments]);
          if (arguments.contains('remotes')) {
            throw ProcessException(executable, arguments, 'flatpak unavailable', 2);
          }
          return ProcessResult(1, 0, '', '');
        },
      );
      final service = FlatpakService(commandRunner: runner);

      final availability = await service.getFlathubRemoteAvailability();
      expect(availability.hasAny, isFalse);

      final exitCode = await service.addFlathubRemote(isSystem: false);
      expect(exitCode, 0);
      expect(
        invocations,
        contains(
          equals([
            'flatpak-spawn',
            '--host',
            'flatpak',
            'remote-add',
            '--if-not-exists',
            '--user',
            'flathub',
            FlatpakService.flathubRepoUrl,
          ]),
        ),
      );
    });
  });

  group('First-run and offline UI resilience', () {
    testWidgets('InstalledAppsView shows clean first-run empty state and error retry state', (tester) async {
      final failingRunner = HostCommandRunner(
        isSandboxed: false,
        runProcess: (executable, arguments) async => ProcessResult(1, 1, '', 'flatpak: not found'),
      );
      final state = HomeState(flatpakService: FlatpakService(commandRunner: failingRunner))..isLoading = false;
      addTearDown(state.dispose);

      // Clean first-run with zero apps and no error.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListenableBuilder(
              listenable: state,
              builder: (context, _) => InstalledAppsView(state: state),
            ),
          ),
        ),
      );
      expect(find.text('No Flatpak applications installed'), findsOneWidget);
      expect(find.textContaining('No apps found matching'), findsNothing);

      // Failure querying flatpak shows error state with Retry.
      await state.fetchFlatpakList();
      await tester.pumpAndSettle();
      expect(state.installedAppsError, isNotNull);
      expect(find.text('Unable to load installed applications'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('UpdatesView distinguishes update-check errors from zero updates', (tester) async {
      final failingRunner = HostCommandRunner(
        isSandboxed: false,
        runProcess: (executable, arguments) async => ProcessResult(1, 1, '', 'Network unreachable'),
      );
      final state = HomeState(flatpakService: FlatpakService(commandRunner: failingRunner));
      addTearDown(state.dispose);

      await state.fetchUpdates();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: UpdatesView(state: state)),
        ),
      );

      expect(find.byKey(const Key('updates_error_state')), findsOneWidget);
      expect(find.text('Unable to check for updates'), findsOneWidget);
      expect(find.text('No updates available'), findsNothing);
    });

    testWidgets('RemoteAppsView shows offline empty state with no cache and dismissible banner with cached apps', (
      tester,
    ) async {
      // 1. Offline with no cached catalog.
      final offlineEmptyState = HomeState(flathubService: _OfflineFlathubService())..isLoading = false;
      addTearDown(offlineEmptyState.dispose);
      await offlineEmptyState.fetchRemoteApps();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: RemoteAppsView(state: offlineEmptyState)),
        ),
      );
      expect(find.byKey(const Key('remote_apps_offline_state')), findsOneWidget);
      expect(find.text('Unable to load Flathub catalog'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      // 2. Offline refresh when cached apps already exist preserves apps and shows dismissible banner.
      final cachedApp = FlatpakRemoteApp(
        flatpakAppId: 'org.example.Cached',
        name: 'Cached App',
        summary: 'Available from local cache',
        categories: const ['Utility'],
        screenshots: const [],
        releases: const [],
      );
      final cachedState = HomeState(
        flathubService: _OfflineFlathubService(cachedApps: [cachedApp]),
      )
        ..isLoading = false
        ..currentView = AppView.remoteApps
        ..remoteApps = [cachedApp];
      addTearDown(cachedState.dispose);

      await cachedState.runBackgroundUpdate(force: true);
      expect(cachedState.remoteApps, hasLength(1));
      expect(cachedState.remoteAppsError, isNotNull);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListenableBuilder(
              listenable: cachedState,
              builder: (context, _) => RemoteAppsView(state: cachedState),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('remote_offline_banner')), findsOneWidget);
      expect(find.text('Cached App'), findsOneWidget);

      await tester.tap(find.byKey(const Key('remote_offline_banner_dismiss')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('remote_offline_banner')), findsNothing);
      expect(find.text('Cached App'), findsOneWidget);
    });
  });
}
