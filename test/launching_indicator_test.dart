import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/components/launching_item_overlay.dart';
import 'package:flatbag/main.dart';
import 'package:flatbag/models/flatpak_app.dart';
import 'package:flatbag/models/flatpak_remote_app.dart';
import 'package:flatbag/screens/installed_actions_panel.dart';
import 'package:flatbag/screens/installed_apps_view.dart';
import 'package:flatbag/screens/remote_actions_panel.dart';
import 'package:flatbag/screens/remote_apps_view.dart';
import 'package:flatbag/state/home_state.dart';

FlatpakApp _makeInstalledApp(String id, String name) {
  return FlatpakApp(
    name: name,
    description: 'Description for $name',
    application: id,
    version: '1.0.0',
    branch: 'stable',
    arch: 'x86_64',
    runtime: 'org.freedesktop.Platform',
    origin: 'flathub',
    installation: 'user',
    ref: 'app/$id/x86_64/stable',
    active: '1',
    latest: '1',
    size: '10 MB',
    permissions: const [],
    categories: const ['Utility'],
    keywords: const [],
  );
}

FlatpakRemoteApp _makeRemoteApp(String id, String name, {bool isInstalled = false}) {
  return FlatpakRemoteApp(
    flatpakAppId: id,
    name: name,
    summary: 'Summary for $name',
    categories: const ['Utility'],
    screenshots: const [],
    releases: const [],
    isInstalled: isInstalled,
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
  group('HomeState launching app indicator state', () {
    test('defaults to 3-second fallback timeout and blocks duplicate launches while active', () {
      expect(HomeState.defaultLaunchIndicatorDuration, const Duration(seconds: 3));

      final state = HomeState();
      addTearDown(state.dispose);

      int notifyCount = 0;
      state.addListener(() => notifyCount++);

      expect(state.hasLaunchingApps, isFalse);
      expect(state.isAppLaunching('org.example.App'), isFalse);

      expect(state.markAppLaunching('org.example.App', duration: const Duration(seconds: 10)), isTrue);
      expect(state.hasLaunchingApps, isTrue);
      expect(state.isAppLaunching('org.example.App'), isTrue);
      expect(state.launchingAppIds, {'org.example.App'});
      expect(notifyCount, 1);

      // Duplicate launch while already launching is rejected without extra notifications.
      expect(state.markAppLaunching('org.example.App', duration: const Duration(seconds: 10)), isFalse);
      expect(notifyCount, 1);

      // Early clear resets state and cancels timer.
      state.clearAppLaunching('org.example.App');
      expect(state.hasLaunchingApps, isFalse);
      expect(state.isAppLaunching('org.example.App'), isFalse);
      expect(notifyCount, 2);

      // Clearing a non-launching app is a no-op.
      state.clearAppLaunching('org.example.App');
      expect(notifyCount, 2);
    });

    test('auto-clears after fallback duration', () async {
      final state = HomeState();
      addTearDown(state.dispose);

      expect(state.markAppLaunching('org.example.App', duration: const Duration(milliseconds: 40)), isTrue);
      expect(state.isAppLaunching('org.example.App'), isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 90));
      expect(state.isAppLaunching('org.example.App'), isFalse);
      expect(state.hasLaunchingApps, isFalse);
    });

    test('clearAllLaunchingApps clears all active apps at once', () {
      final state = HomeState();
      addTearDown(state.dispose);

      int notifyCount = 0;
      state.addListener(() => notifyCount++);

      state.markAppLaunching('org.example.One', duration: const Duration(seconds: 10));
      state.markAppLaunching('org.example.Two', duration: const Duration(seconds: 10));
      expect(state.launchingAppIds, {'org.example.One', 'org.example.Two'});
      expect(notifyCount, 2);

      state.clearAllLaunchingApps();
      expect(state.hasLaunchingApps, isFalse);
      expect(state.launchingAppIds, isEmpty);
      expect(notifyCount, 3);

      // Calling again when already empty is a no-op.
      state.clearAllLaunchingApps();
      expect(notifyCount, 3);
    });

    test('dispose cancels active timers cleanly', () async {
      final state = HomeState();
      state.markAppLaunching('org.example.App', duration: const Duration(milliseconds: 30));
      state.dispose();

      // Wait past timer expiry to ensure no post-dispose notifyListeners crash occurs.
      await Future<void>.delayed(const Duration(milliseconds: 70));
    });
  });

  group('LaunchingItemOverlay', () {
    testWidgets('returns child directly when not launching and shows dimmed badge when launching', (tester) async {
      await tester.pumpWidget(
        _wrapWithApp(
          const LaunchingItemOverlay(isLaunching: false, child: Text('Sample App')),
        ),
      );

      expect(find.text('Sample App'), findsOneWidget);
      expect(find.byKey(LaunchingItemOverlay.badgeKey), findsNothing);
      expect(find.byIcon(Icons.hourglass_top), findsNothing);
      expect(find.byType(Opacity), findsNothing);

      await tester.pumpWidget(
        _wrapWithApp(
          const LaunchingItemOverlay(isLaunching: true, child: Text('Sample App')),
        ),
      );

      expect(find.text('Sample App'), findsOneWidget);
      expect(find.byKey(LaunchingItemOverlay.badgeKey), findsOneWidget);
      expect(find.byIcon(Icons.hourglass_top), findsOneWidget);
      final opacity = tester.widget<Opacity>(find.byType(Opacity));
      expect(opacity.opacity, 0.45);
    });
  });

  group('InstalledAppsView launching indicator', () {
    for (final entry in const [(0, 'List'), (1, 'Grid'), (2, 'Icons')]) {
      final viewType = entry.$1;
      final label = entry.$2;

      testWidgets('dims launching app, blocks duplicate double-click, and restores in $label view', (tester) async {
        final state = HomeState();
        addTearDown(state.dispose);

        final appA = _makeInstalledApp('org.example.Alpha', 'Alpha App');
        final appB = _makeInstalledApp('org.example.Beta', 'Beta App');
        state.flatpakInstalledApps = [appA, appB];
        state.installedAppsViewType = viewType;

        final launchedIds = <String>[];

        await tester.pumpWidget(
          _wrapWithApp(
            ListenableBuilder(
              listenable: state,
              builder: (context, _) => InstalledAppsView(
                state: state,
                onAppMainAction: (app) {
                  launchedIds.add(app.application);
                  state.markAppLaunching(app.application, duration: const Duration(seconds: 3));
                },
              ),
            ),
          ),
        );

        expect(find.byKey(LaunchingItemOverlay.badgeKey), findsNothing);

        // First double-click launches Alpha App.
        await tester.tap(find.text('Alpha App'));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.text('Alpha App'));
        await tester.pump();

        expect(launchedIds, ['org.example.Alpha']);
        expect(find.byKey(LaunchingItemOverlay.badgeKey), findsOneWidget);
        expect(find.byIcon(Icons.hourglass_top), findsOneWidget);

        // Wait past double-click cooldown window, then double-click again while still launching.
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text('Alpha App'));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.text('Alpha App'));
        await tester.pump();

        // Duplicate launch must be ignored while launching indicator is active.
        expect(launchedIds, ['org.example.Alpha']);

        // Clearing launching state removes the overlay and allows launching again.
        state.clearAppLaunching('org.example.Alpha');
        await tester.pump();
        expect(find.byKey(LaunchingItemOverlay.badgeKey), findsNothing);

        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text('Alpha App'));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.text('Alpha App'));
        await tester.pump();
        expect(launchedIds, ['org.example.Alpha', 'org.example.Alpha']);

        // Drain the 3s fallback timer before test finishes.
        await tester.pump(const Duration(seconds: 3));
        expect(find.byKey(LaunchingItemOverlay.badgeKey), findsNothing);
      });
    }
  });

  group('RemoteAppsView launching indicator', () {
    for (final entry in const [(0, 'List'), (1, 'Grid'), (2, 'Icons')]) {
      final viewType = entry.$1;
      final label = entry.$2;

      testWidgets('dims installed launching app and ignores non-installed app in $label view', (tester) async {
        final state = HomeState();
        addTearDown(state.dispose);

        final installedRemote = _makeRemoteApp('org.example.Installed', 'Installed Remote', isInstalled: true);
        final availableRemote = _makeRemoteApp('org.example.Available', 'Available Remote', isInstalled: false);
        state.currentView = AppView.remoteApps;
        state.remoteApps = [installedRemote, availableRemote];
        state.remoteAppsViewType = viewType;

        final launchedIds = <String>[];

        await tester.pumpWidget(
          _wrapWithApp(
            ListenableBuilder(
              listenable: state,
              builder: (context, _) => RemoteAppsView(
                state: state,
                onAppMainAction: (app) {
                  launchedIds.add(app.flatpakAppId);
                  if (app.isInstalled) {
                    state.markAppLaunching(app.flatpakAppId, duration: const Duration(seconds: 3));
                  }
                },
              ),
            ),
          ),
        );

        // Double-click installed remote app -> shows badge.
        await tester.tap(find.text('Installed Remote'));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.text('Installed Remote'));
        await tester.pump();

        expect(launchedIds, ['org.example.Installed']);
        expect(find.byKey(LaunchingItemOverlay.badgeKey), findsOneWidget);

        // Double-clicking again while launching is blocked.
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text('Installed Remote'));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tap(find.text('Installed Remote'));
        await tester.pump();
        expect(launchedIds, ['org.example.Installed']);

        // Even if a non-installed app ID were marked launching, only installed remote apps display the overlay.
        state.clearAppLaunching('org.example.Installed');
        state.markAppLaunching('org.example.Available', duration: const Duration(seconds: 3));
        await tester.pump();
        expect(find.byKey(LaunchingItemOverlay.badgeKey), findsNothing);

        // Drain timer cleanly.
        await tester.pump(const Duration(seconds: 3));
      });
    }
  });

  group('Action panels Execute button guard', () {
    testWidgets('ActionsPanel disables Execute button while app is launching', (tester) async {
      final state = HomeState();
      addTearDown(state.dispose);

      final app = _makeInstalledApp('org.example.Alpha', 'Alpha App');
      int executeCount = 0;

      await tester.pumpWidget(
        _wrapWithApp(
          ListenableBuilder(
            listenable: state,
            builder: (context, _) => ActionsPanel(
              selectedApp: app,
              onExecute: !state.isAppLaunching(app.application)
                  ? () {
                      executeCount++;
                      state.markAppLaunching(app.application, duration: const Duration(seconds: 3));
                    }
                  : null,
              onDetails: () {},
              onUninstall: () {},
            ),
          ),
        ),
      );

      await tester.tap(find.text('Execute'));
      await tester.pump();
      expect(executeCount, 1);

      // Second tap while launching must do nothing because onExecute is null.
      await tester.tap(find.text('Execute'));
      await tester.pump();
      expect(executeCount, 1);

      // After clearing (or timeout), Execute works again.
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.text('Execute'));
      await tester.pump();
      expect(executeCount, 2);

      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('RemoteActionsPanel disables Execute button while installed remote app is launching', (tester) async {
      final state = HomeState();
      addTearDown(state.dispose);

      final app = _makeRemoteApp('org.example.Alpha', 'Alpha App', isInstalled: true);
      int executeCount = 0;

      await tester.pumpWidget(
        _wrapWithApp(
          ListenableBuilder(
            listenable: state,
            builder: (context, _) => RemoteActionsPanel(
              selectedApp: app,
              onInstall: () {},
              onExecute: !state.isAppLaunching(app.flatpakAppId)
                  ? () {
                      executeCount++;
                      state.markAppLaunching(app.flatpakAppId, duration: const Duration(seconds: 3));
                    }
                  : null,
              onDetails: () {},
            ),
          ),
        ),
      );

      await tester.tap(find.text('Execute'));
      await tester.pump();
      expect(executeCount, 1);

      await tester.tap(find.text('Execute'));
      await tester.pump();
      expect(executeCount, 1);

      state.clearAllLaunchingApps();
      await tester.pump();

      await tester.tap(find.text('Execute'));
      await tester.pump();
      expect(executeCount, 2);

      await tester.pump(const Duration(seconds: 3));
    });
  });
}
