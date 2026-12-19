import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/components/selected_app_header_title.dart';
import 'package:flatbag/main.dart';
import 'package:flatbag/models/app_settings.dart';
import 'package:flatbag/models/flatpak_app.dart';
import 'package:flatbag/screens/installed_actions_panel.dart';
import 'package:flatbag/screens/installed_apps_view.dart';
import 'package:flatbag/screens/settings_view.dart';
import 'package:flatbag/screens/updates_action_panel.dart';
import 'package:flatbag/screens/updates_view.dart';
import 'package:flatbag/state/home_state.dart';

List<FlatpakApp> _buildApps(int count) {
  return [
    for (int i = 0; i < count; i++)
      FlatpakApp(
        name: 'Sample App ${i.toString().padLeft(2, '0')}',
        description: 'Description for sample application $i',
        application: 'org.example.App$i',
        version: '1.$i',
        branch: 'stable',
        arch: 'x86_64',
        runtime: 'org.freedesktop.Platform/x86_64/24.08',
        origin: 'flathub',
        installation: 'user',
        ref: 'app/org.example.App$i/x86_64/stable',
        active: 'aaa',
        latest: 'aaa',
        size: '10 MB',
        permissions: const [],
        categories: [i < count ~/ 2 ? 'AudioVideo' : 'Utility'],
        keywords: const [],
      ),
  ];
}

ThemeData _testTheme() {
  return buildAppThemes(seedColor: const Color(0xFF9BA2FF), themeMode: ThemeMode.light).light;
}

void main() {
  group('animateScrollToSelected setting', () {
    test('defaults to false and round-trips through JSON', () {
      expect(AppSettings().animateScrollToSelected, isFalse);
      final saved = AppSettings(animateScrollToSelected: true);
      expect(AppSettings.fromJson(saved.toJson()).animateScrollToSelected, isTrue);
    });

    testWidgets('SettingsView toggles animateScrollToSelected draft setting', (tester) async {
      final state = HomeState();
      addTearDown(state.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: _testTheme(),
          home: Scaffold(
            body: ListenableBuilder(
              listenable: state,
              builder: (context, _) => SettingsView(state: state),
            ),
          ),
        ),
      );

      expect(state.draftSettings.animateScrollToSelected, isFalse);
      await tester.tap(find.byKey(const Key('settings_animate_scroll_to_selected_toggle')));
      await tester.pumpAndSettle();
      expect(state.draftSettings.animateScrollToSelected, isTrue);
    });
  });

  group('SelectedAppHeaderTitle', () {
    testWidgets('shows tooltip, hover underline, and invokes onTap only when interactive', (tester) async {
      int tapCount = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: _testTheme(),
          home: Scaffold(
            body: Column(
              children: [
                SelectedAppHeaderTitle(
                  title: 'Clickable App',
                  color: Colors.black,
                  onTap: () => tapCount++,
                ),
                const SelectedAppHeaderTitle(
                  title: 'No App Selected',
                  color: Colors.grey,
                  onTap: null,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byKey(SelectedAppHeaderTitle.clickableTitleKey), findsOneWidget);
      final tooltip = tester.widget<Tooltip>(find.byType(Tooltip));
      expect(tooltip.message, 'Scroll to selected app');

      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(find.text('Clickable App')));
      await tester.pump();
      expect(tester.widget<Text>(find.text('Clickable App')).style?.decoration, TextDecoration.underline);

      await tester.tap(find.byKey(SelectedAppHeaderTitle.clickableTitleKey));
      expect(tapCount, 1);
    });
  });

  group('Scroll to selected app across views', () {
    Widget buildInstalledHarness(HomeState state, {double width = 900, double height = 500}) {
      return MaterialApp(
        theme: _testTheme(),
        home: Scaffold(
          body: SizedBox(
            width: width,
            height: height,
            child: ListenableBuilder(
              listenable: state,
              builder: (context, _) {
                final selected = state.selectedAppId != null
                    ? state.flatpakInstalledApps.where((a) => a.uniqueId == state.selectedAppId).firstOrNull
                    : null;
                return Column(
                  children: [
                    ActionsPanel(
                      selectedApp: selected,
                      onAppNameTap: selected != null ? state.requestScrollToSelected : null,
                      onExecute: () {},
                      onDetails: () {},
                      onUninstall: () {},
                    ),
                    Expanded(child: InstalledAppsView(state: state)),
                  ],
                );
              },
            ),
          ),
        ),
      );
    }

    testWidgets('scrolls to far-offscreen selected item in List view (instant and animated)', (tester) async {
      final apps = _buildApps(50);
      final target = apps[42];
      final state = HomeState()
        ..isLoading = false
        ..installedAppsViewType = 0
        ..flatpakInstalledApps = apps
        ..selectedAppId = target.uniqueId;
      addTearDown(state.dispose);

      // Instant jump (default)
      await tester.pumpWidget(buildInstalledHarness(state));
      await tester.pumpAndSettle();
      expect(find.text(target.name), findsOneWidget); // Only in header; list item is unmounted at offset 0.

      await tester.tap(find.byKey(SelectedAppHeaderTitle.clickableTitleKey));
      await tester.pumpAndSettle();
      expect(find.text(target.name), findsNWidgets(2)); // Header + mounted list row.
      expect(state.scrollController.offset, greaterThan(1000.0));

      // Animated scroll enabled
      state.settings.animateScrollToSelected = true;
      state.scrollController.jumpTo(0.0);
      await tester.pumpAndSettle();
      expect(find.text(target.name), findsOneWidget);

      await tester.tap(find.byKey(SelectedAppHeaderTitle.clickableTitleKey));
      await tester.pumpAndSettle();
      expect(find.text(target.name), findsNWidgets(2));
    });

    testWidgets('scrolls vertically and horizontally to offscreen selected item in Cards and Icons views', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final apps = _buildApps(40);
      final target = apps[35]; // Row 8, Column 3 in a 4-column grid.
      final state = HomeState()
        ..isLoading = false
        ..installedAppsViewType = 1
        ..flatpakInstalledApps = apps
        ..selectedAppId = target.uniqueId
        ..settings.gridViewFixedColumnsEnabled = true
        ..settings.gridViewFixedColumns = 4;
      addTearDown(state.dispose);

      await tester.pumpWidget(buildInstalledHarness(state, width: 650, height: 480));
      await tester.pumpAndSettle();
      expect(find.text(target.name), findsOneWidget); // Only in header.

      await tester.tap(find.byKey(SelectedAppHeaderTitle.clickableTitleKey));
      await tester.pumpAndSettle();

      // Target card is now mounted and horizontally within the 650px viewport.
      expect(find.text(target.name), findsNWidgets(2));
      final cardTextFinder = find.descendant(of: find.byType(InstalledAppsView), matching: find.text(target.name));
      final cardCenter = tester.getCenter(cardTextFinder);
      expect(cardCenter.dx, inInclusiveRange(0.0, 650.0));
      expect(cardCenter.dy, inInclusiveRange(40.0, 480.0));

      // Switch to Icons view with Sort by Category active.
      state.installedAppsViewType = 2;
      state.sortBy = 'Category';
      state.scrollController.jumpTo(0.0);
      await tester.pumpWidget(buildInstalledHarness(state, width: 650, height: 420));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(SelectedAppHeaderTitle.clickableTitleKey));
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byType(InstalledAppsView), matching: find.text(target.name)), findsOneWidget);
    });

    testWidgets('UpdatesActionPanel scrolls to selected update and shows SnackBar when hidden by filter', (
      tester,
    ) async {
      final updates = _buildApps(35);
      final target = updates[30];
      final state = HomeState()
        ..currentView = AppView.updates
        ..flatpakUpdates = updates
        ..selectedAppId = target.uniqueId;
      addTearDown(state.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: _testTheme(),
          home: Scaffold(
            body: SizedBox(
              width: 900,
              height: 450,
              child: ListenableBuilder(
                listenable: state,
                builder: (context, _) => Column(
                  children: [
                    UpdatesActionPanel(state: state),
                    Expanded(child: UpdatesView(state: state)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byType(UpdatesView), matching: find.text(target.name)), findsNothing);

      await tester.tap(find.byKey(SelectedAppHeaderTitle.clickableTitleKey));
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byType(UpdatesView), matching: find.text(target.name)), findsOneWidget);

      // Filter out the selected update and tap the header title -> shows SnackBar.
      state.searchQuery = 'Sample App 00';
      state.notifyListeners();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(SelectedAppHeaderTitle.clickableTitleKey));
      await tester.pumpAndSettle();
      expect(find.text('Selected app is hidden by the current filter.'), findsOneWidget);
    });
  });
}
