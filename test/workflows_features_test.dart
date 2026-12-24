import 'package:flatbag/models/background_task.dart';
import 'package:flatbag/models/flatpak_app.dart';
import 'package:flatbag/screens/processes_view.dart';
import 'package:flatbag/screens/settings_view.dart';
import 'package:flatbag/services/flatpak_service.dart';
import 'package:flatbag/state/home_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeFlatpakService extends FlatpakService {
  final List<({String appId, bool isSystem})> installedCalls = [];

  @override
  Future<int> installAppCommand(
    String appId, {
    bool isSystem = false,
    void Function(String line)? onStdOut,
    void Function(String line)? onStdErr,
  }) async {
    installedCalls.add((appId: appId, isSystem: isSystem));
    return 0;
  }

  @override
  Future<List<FlatpakApp>> getInstalledApps() async => const [];
}

FlatpakApp _makeApp(String id, String name, {String installation = 'user'}) {
  return FlatpakApp(
    application: id,
    name: name,
    description: 'Desc for $name',
    version: '1.0',
    branch: 'stable',
    arch: 'x86_64',
    runtime: 'org.freedesktop.Platform/x86_64/24.08',
    origin: 'flathub',
    installation: installation,
    ref: 'app/$id/x86_64/stable',
    active: 'abc123',
    latest: 'abc123',
    size: '10 MB',
    iconPath: null,
    permissions: const [],
    categories: const ['Utility'],
    keywords: const [],
    installDate: DateTime(2026, 1, 1),
  );
}

void main() {
  group('FlatpakService.parseRemotesOutput', () {
    test('parses enabled and disabled remotes with titles and URLs', () {
      const stdout =
          'flathub\tFlathub\thttps://dl.flathub.org/repo/\t\n'
          'flathub-beta\tFlathub Beta\thttps://dl.flathub.org/beta-repo/\tdisabled,no-enumerate\n';

      final remotes = FlatpakService.parseRemotesOutput(stdout, isSystem: false);

      expect(remotes, hasLength(2));
      expect(remotes[0].name, 'flathub');
      expect(remotes[0].title, 'Flathub');
      expect(remotes[0].url, 'https://dl.flathub.org/repo/');
      expect(remotes[0].isSystem, isFalse);
      expect(remotes[0].enabled, isTrue);

      expect(remotes[1].name, 'flathub-beta');
      expect(remotes[1].enabled, isFalse);
      expect(remotes[1].scopeLabel, 'User');
    });
  });

  group('HomeState Processes cancel & output drawer', () {
    test('cancelQueuedTask removes queued task and marks it canceled', () {
      final state = HomeState();
      addTearDown(state.dispose);

      final task = BackgroundTask(
        id: 'task-1',
        name: 'Install Foo',
        details: 'org.example.Foo',
        type: TaskType.install,
        status: TaskStatus.queued,
        log: ['Queued install'],
      );
      state.taskQueue.add(task);

      final canceled = state.cancelQueuedTask('task-1');
      expect(canceled, isTrue);
      expect(state.taskQueue, isEmpty);
      expect(state.completedTasks, hasLength(1));
      expect(state.completedTasks.first.status, TaskStatus.canceled);
      expect(state.completedTasks.first.log.last.toLowerCase(), contains('canceled'));
      expect(state.cancelQueuedTask('task-1'), isFalse);
    });

    testWidgets('ProcessesView shows output drawer when a task is selected', (tester) async {
      final state = HomeState();
      addTearDown(state.dispose);

      final task = BackgroundTask(
        id: 'task-log',
        name: 'Update Bar',
        details: 'org.example.Bar',
        type: TaskType.update,
        status: TaskStatus.failed,
        log: ['Line 1 stdout', 'Line 2 stderr error'],
      );
      state.completedTasks.add(task);
      state.selectTask(task.id);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ProcessesView(state: state)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('processes_log_drawer')), findsOneWidget);
      expect(find.textContaining('Line 1 stdout'), findsOneWidget);
      expect(find.textContaining('Line 2 stderr error'), findsOneWidget);
    });
  });

  group('HomeState Backup & Restore', () {
    test('exportInstalledAppsBackup returns portable JSON with id, name, installation', () {
      final state = HomeState();
      addTearDown(state.dispose);
      state.flatpakInstalledApps = [
        _makeApp('org.zebra.App', 'Zebra', installation: 'system'),
        _makeApp('org.alpha.App', 'Alpha', installation: 'user'),
      ];

      final backup = state.exportInstalledAppsBackup();
      expect(backup['version'], 1);
      final apps = backup['apps'] as List;
      expect(apps, hasLength(2));
      expect(apps[0]['id'], 'org.alpha.App');
      expect(apps[0]['installation'], 'user');
      expect(apps[1]['id'], 'org.zebra.App');
      expect(apps[1]['installation'], 'system');
    });

    test('restoreInstalledAppsFromBackup skips installed/duplicate and handles invalid entries', () async {
      final fakeService = _FakeFlatpakService();
      final state = HomeState(flatpakService: fakeService);
      addTearDown(state.dispose);
      state.flatpakInstalledApps = [_makeApp('org.existing.App', 'Existing')];

      final result = state.restoreInstalledAppsFromBackup({
        'version': 1,
        'apps': [
          {'id': 'org.existing.App', 'name': 'Existing', 'installation': 'user'},
          {'id': 'org.missing.App', 'name': 'Missing', 'installation': 'user'},
          {'id': 'org.missing.App', 'name': 'Duplicate', 'installation': 'user'},
          {'name': 'NoId'},
          'bad-entry',
        ],
      });

      expect(result.queued, 1);
      expect(result.skipped, 2);
      expect(result.invalid, 2);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(fakeService.installedCalls, hasLength(1));
      expect(fakeService.installedCalls.first.appId, 'org.missing.App');
      expect(fakeService.installedCalls.first.isSystem, isFalse);
    });

    test('restoreInstalledAppsFromBackup throws FormatException when apps array missing', () {
      final state = HomeState();
      addTearDown(state.dispose);
      expect(() => state.restoreInstalledAppsFromBackup({'version': 1}), throwsFormatException);
    });
  });

  group('HomeState keyboard navigation & Settings buttons', () {
    test('moveSelectionBy cycles forward and backward within bounds', () {
      final state = HomeState();
      addTearDown(state.dispose);
      state.flatpakInstalledApps = [
        _makeApp('org.a.App', 'Alpha'),
        _makeApp('org.b.App', 'Beta'),
        _makeApp('org.c.App', 'Gamma'),
      ];

      state.moveSelectionBy(1);
      expect(state.selectedAppId, state.filteredApps[0].uniqueId);

      state.moveSelectionBy(1);
      expect(state.selectedAppId, state.filteredApps[1].uniqueId);

      state.moveSelectionBy(10);
      expect(state.selectedAppId, state.filteredApps[2].uniqueId);

      state.moveSelectionBy(-1);
      expect(state.selectedAppId, state.filteredApps[1].uniqueId);

      state.moveSelectionBy(-10);
      expect(state.selectedAppId, state.filteredApps[0].uniqueId);
    });

    testWidgets('SettingsView exposes Repositories & Backup buttons', (tester) async {
      final state = HomeState();
      addTearDown(state.dispose);
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SettingsView(state: state)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('settings_manage_remotes_button')), findsOneWidget);
      expect(find.byKey(const Key('settings_export_apps_button')), findsOneWidget);
      expect(find.byKey(const Key('settings_import_apps_button')), findsOneWidget);
    });
  });
}
