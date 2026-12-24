import 'package:flatbag/models/app_settings.dart';
import 'package:flatbag/models/flatpak_app.dart';
import 'package:flatbag/models/flatpak_remote_app.dart';
import 'package:flatbag/screens/remote_apps_view.dart';
import 'package:flatbag/screens/settings_view.dart';
import 'package:flatbag/screens/updates_action_panel.dart';
import 'package:flatbag/screens/updates_view.dart';
import 'package:flatbag/services/flathub_service.dart';
import 'package:flatbag/services/flatpak_service.dart';
import 'package:flatbag/state/home_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _TrackingFlathubService extends FlathubService {
  int getRemoteAppsCalls = 0;
  bool? lastAllowNetwork;
  int backgroundCalls = 0;
  int getAppDetailsCalls = 0;

  @override
  Future<List<FlatpakRemoteApp>> getRemoteApps({
    bool forceRefresh = false,
    bool allowNetwork = true,
  }) async {
    getRemoteAppsCalls++;
    lastAllowNetwork = allowNetwork;
    if (!allowNetwork) {
      lastRemoteError = 'Offline Mode is enabled.';
      return const [];
    }
    return [
      FlatpakRemoteApp(
        flatpakAppId: 'org.example.App',
        name: 'Example App',
        summary: 'Test app',
        categories: ['Utility'],
        iconUrl: null,
        screenshots: [],
        releases: [],
      ),
    ];
  }

  @override
  Future<void> fetchAndSaveRemoteAppsInBackground({
    Function(String)? onLog,
    bool forceRefresh = false,
  }) async {
    backgroundCalls++;
    onLog?.call('Error: offline');
  }

  @override
  Future<Map<String, dynamic>?> getAppDetails(String appId, {bool allowNetwork = true}) async {
    getAppDetailsCalls++;
    lastAllowNetwork = allowNetwork;
    return null;
  }

  @override
  Future<Map<String, String>> getEolData() async => const {};
}

class _FailingUpdatesFlatpakService extends FlatpakService {
  @override
  Future<List<FlatpakApp>> getUpdates() async {
    throw Exception('network unreachable');
  }
}

FlatpakApp _makeUpdateApp(String id, String name) {
  return FlatpakApp(
    application: id,
    name: name,
    description: 'Update for $name',
    version: '2.0',
    branch: 'stable',
    arch: 'x86_64',
    runtime: 'org.freedesktop.Platform/x86_64/24.08',
    origin: 'flathub',
    installation: 'user',
    ref: 'app/$id/x86_64/stable',
    active: 'old',
    latest: 'new',
    size: '10 MB',
    iconPath: null,
    permissions: const [],
    categories: const ['Utility'],
    keywords: const [],
  );
}

void main() {
  group('AppSettings.offlineMode', () {
    test('defaults to false and round-trips JSON', () {
      final defaults = AppSettings();
      expect(defaults.offlineMode, isFalse);

      final custom = AppSettings(offlineMode: true);
      final restored = AppSettings.fromJson(custom.toJson());
      expect(restored.offlineMode, isTrue);
    });
  });

  group('HomeState offline state & network short-circuiting', () {
    test('manual offlineMode skips background update and passes allowNetwork: false', () async {
      final flathub = _TrackingFlathubService();
      final state = HomeState(flathubService: flathub);
      addTearDown(state.dispose);

      state.settings.offlineMode = true;
      state.draftSettings.offlineMode = true;
      expect(state.isEffectivelyOffline, isTrue);

      await state.runBackgroundUpdate(force: true);
      expect(flathub.backgroundCalls, 0);
      expect(state.remoteAppsError, contains('Offline Mode'));

      await state.fetchRemoteApps(force: true);
      expect(flathub.getRemoteAppsCalls, 1);
      expect(flathub.lastAllowNetwork, isFalse);

      await state.fetchRawAppDetails('org.example.App');
      expect(flathub.getAppDetailsCalls, 1);
      expect(flathub.lastAllowNetwork, isFalse);
    });

    test('failed fetchUpdates marks session offline and sets updatesError', () async {
      final state = HomeState(flatpakService: _FailingUpdatesFlatpakService());
      addTearDown(state.dispose);

      expect(state.isEffectivelyOffline, isFalse);
      await state.fetchUpdates();

      expect(state.isOffline, isTrue);
      expect(state.isEffectivelyOffline, isTrue);
      expect(state.updatesError, isNotNull);

      state.markOnline();
      expect(state.isOffline, isFalse);
      expect(state.isEffectivelyOffline, isFalse);
    });
  });

  group('Offline UI', () {
    testWidgets('SettingsView toggles offlineMode draft setting', (tester) async {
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

      final toggle = find.byKey(const Key('settings_offline_mode_toggle'));
      expect(toggle, findsOneWidget);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(state.draftSettings.offlineMode, isTrue);
    });

    testWidgets('RemoteAppsView and UpdatesView show Go Online button in manual Offline Mode', (tester) async {
      final flathub = _TrackingFlathubService();
      final state = HomeState(flathubService: flathub);
      addTearDown(state.dispose);
      state.settings.offlineMode = true;
      state.isLoading = false;
      state.remoteAppsError = 'Offline Mode is enabled.';
      state.updatesError = 'Offline Mode is enabled.';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: RemoteAppsView(state: state)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Go Online'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: UpdatesView(state: state)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Go Online'), findsOneWidget);
    });

    testWidgets('UpdatesActionPanel warns before processing update when offline', (tester) async {
      final state = HomeState();
      addTearDown(state.dispose);
      final update = _makeUpdateApp('org.example.App', 'Example App');
      state.flatpakUpdates = [update];
      state.selectedAppId = update.uniqueId;
      state.isOffline = true;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: UpdatesActionPanel(state: state)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Process Selected'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('offline_update_warning_dialog')), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(state.taskQueue, isEmpty);
    });
  });
}
