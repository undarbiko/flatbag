import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/components/app_scrollbar.dart';
import 'package:flatbag/models/app_settings.dart';
import 'package:flatbag/models/flatpak_app.dart';
import 'package:flatbag/models/flatpak_remote_app.dart';
import 'package:flatbag/screens/installed_apps_view.dart';
import 'package:flatbag/screens/remote_apps_view.dart';
import 'package:flatbag/state/home_state.dart';

List<FlatpakApp> _makeInstalledApps(int count, {String category = 'Utility'}) {
  return [
    for (int i = 0; i < count; i++)
      FlatpakApp(
        name: 'App ${i.toString().padLeft(2, '0')}',
        description: 'Sample description for app $i',
        application: 'org.example.App$i',
        version: '1.$i',
        branch: 'stable',
        arch: 'x86_64',
        runtime: 'org.freedesktop.Platform/x86_64/24.08',
        origin: 'flathub',
        installation: 'user',
        ref: 'app/org.example.App$i/x86_64/stable',
        active: 'abc123',
        latest: 'abc123',
        size: '10 MB',
        permissions: const [],
        categories: [category],
        keywords: const [],
      ),
  ];
}

List<FlatpakRemoteApp> _makeRemoteApps(int count) {
  return [
    for (int i = 0; i < count; i++)
      FlatpakRemoteApp(
        flatpakAppId: 'org.remote.App$i',
        name: 'Remote ${i.toString().padLeft(2, '0')}',
        summary: 'Summary for remote app $i',
        categories: [i.isEven ? 'AudioVideo' : 'Utility'],
        screenshots: const [],
        releases: const [],
      ),
  ];
}

void main() {
  group('AppSettings minimum items-per-row persistence', () {
    test('defaults disable fixed columns with 6 icons and 3 cards', () {
      final settings = AppSettings();
      expect(settings.iconViewFixedColumnsEnabled, isFalse);
      expect(settings.iconViewFixedColumns, 6);
      expect(settings.gridViewFixedColumnsEnabled, isFalse);
      expect(settings.gridViewFixedColumns, 3);
    });

    test('serializes, deserializes, and clamps out-of-range values', () {
      final saved = AppSettings(
        iconViewFixedColumnsEnabled: true,
        iconViewFixedColumns: 10,
        gridViewFixedColumnsEnabled: true,
        gridViewFixedColumns: 5,
      );
      final restored = AppSettings.fromJson(saved.toJson());
      expect(restored.iconViewFixedColumnsEnabled, isTrue);
      expect(restored.iconViewFixedColumns, 10);
      expect(restored.gridViewFixedColumnsEnabled, isTrue);
      expect(restored.gridViewFixedColumns, 5);

      final clamped = AppSettings.fromJson({
        'iconViewFixedColumnsEnabled': true,
        'iconViewFixedColumns': 999,
        'gridViewFixedColumnsEnabled': true,
        'gridViewFixedColumns': 0,
      });
      expect(clamped.iconViewFixedColumns, AppSettings.maxIconViewColumns);
      expect(clamped.gridViewFixedColumns, AppSettings.minGridViewColumns);
    });
  });

  group('Cards view minimum items per row', () {
    testWidgets('shows horizontal scrollbar on narrow window, draws more columns on wide window, and hides scrollbar when fewer items exist', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1800, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = HomeState()
        ..isLoading = false
        ..installedAppsViewType = 1
        ..flatpakInstalledApps = _makeInstalledApps(8)
        ..settings.gridViewFixedColumnsEnabled = true
        ..settings.gridViewFixedColumns = 4;
      addTearDown(state.dispose);

      Widget buildAtWidth(double width) {
        return MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: width,
              height: 600,
              child: InstalledAppsView(state: state),
            ),
          ),
        );
      }

      // Narrow viewport (600px) cannot fit 4 cards -> locks at 4 columns and shows horizontal scrollbar.
      await tester.pumpWidget(buildAtWidth(600));
      await tester.pumpAndSettle();
      expect(find.byKey(AppScrollbar.horizontalGutterKey), findsOneWidget);
      expect(find.byKey(AppDualScrollbar.cornerKey), findsOneWidget);

      // First 4 cards share the exact same top Y coordinate; 5th wraps to the second row.
      final y0 = tester.getTopLeft(find.text('App 00')).dy;
      final y3 = tester.getTopLeft(find.text('App 03')).dy;
      final y4 = tester.getTopLeft(find.text('App 04')).dy;
      expect(y3, closeTo(y0, 0.5));
      expect(y4, greaterThan(y0 + 100));

      // Clicking the right arrow scrolls the grid horizontally.
      final x0Before = tester.getTopLeft(find.text('App 00')).dx;
      await tester.tap(find.byKey(AppScrollbar.rightArrowKey));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('App 00')).dx, lessThan(x0Before));

      // Wide viewport (1700px) fits >4 cards at natural size -> draws 5+ items on row 1 with no horizontal scrollbar.
      await tester.pumpWidget(buildAtWidth(1700));
      await tester.pumpAndSettle();
      expect(find.byKey(AppScrollbar.horizontalGutterKey), findsNothing);
      final wideY0 = tester.getTopLeft(find.text('App 00')).dy;
      final wideY4 = tester.getTopLeft(find.text('App 04')).dy;
      expect(wideY4, closeTo(wideY0, 0.5));

      // When fewer items exist than configured minimum (2 < 4), a 600px window fits both cards without horizontal scroll.
      state.flatpakInstalledApps = _makeInstalledApps(2);
      await tester.pumpWidget(buildAtWidth(600));
      await tester.pumpAndSettle();
      expect(find.byKey(AppScrollbar.horizontalGutterKey), findsNothing);
    });
  });

  group('Icons view minimum items per row', () {
    testWidgets('locks at minimum icons on narrow window and expands columns on wide window', (tester) async {
      tester.view.physicalSize = const Size(1400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = HomeState()
        ..isLoading = false
        ..installedAppsViewType = 2
        ..flatpakInstalledApps = _makeInstalledApps(12)
        ..settings.iconViewFixedColumnsEnabled = true
        ..settings.iconViewFixedColumns = 6;
      addTearDown(state.dispose);

      Widget buildAtWidth(double width) {
        return MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: width,
              height: 600,
              child: InstalledAppsView(state: state),
            ),
          ),
        );
      }

      // Narrow viewport (450px) cannot fit 6 icons -> locks at 6 per row with horizontal scrollbar.
      await tester.pumpWidget(buildAtWidth(450));
      await tester.pumpAndSettle();
      expect(find.byKey(AppScrollbar.horizontalGutterKey), findsOneWidget);
      final y0 = tester.getTopLeft(find.text('App 00')).dy;
      final y5 = tester.getTopLeft(find.text('App 05')).dy;
      final y6 = tester.getTopLeft(find.text('App 06')).dy;
      expect(y5, closeTo(y0, 0.5));
      expect(y6, greaterThan(y0 + 80));

      // Wide viewport (1200px) fits more than 6 icons automatically and hides horizontal scrollbar.
      await tester.pumpWidget(buildAtWidth(1200));
      await tester.pumpAndSettle();
      expect(find.byKey(AppScrollbar.horizontalGutterKey), findsNothing);
      final wideY0 = tester.getTopLeft(find.text('App 00')).dy;
      final wideY6 = tester.getTopLeft(find.text('App 06')).dy;
      expect(wideY6, closeTo(wideY0, 0.5));
    });
  });

  group('RemoteAppsView with Category Sort and minimum items per row', () {
    testWidgets('shows horizontal scrollbar on narrow window in both Cards and Icons views', (tester) async {
      final state = HomeState()
        ..isLoading = false
        ..currentView = AppView.remoteApps
        ..remoteApps = _makeRemoteApps(12)
        ..sortBy = 'Category'
        ..settings.gridViewFixedColumnsEnabled = true
        ..settings.gridViewFixedColumns = 4
        ..settings.iconViewFixedColumnsEnabled = true
        ..settings.iconViewFixedColumns = 6;
      addTearDown(state.dispose);

      // Cards view with Category Sort
      state.remoteAppsViewType = 1;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(width: 600, height: 600, child: RemoteAppsView(state: state)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(AppScrollbar.horizontalGutterKey), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Icons view with Category Sort
      state.remoteAppsViewType = 2;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(width: 450, height: 600, child: RemoteAppsView(state: state)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(AppScrollbar.horizontalGutterKey), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
