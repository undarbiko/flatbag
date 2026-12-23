import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/components/app_dropdown.dart';
import 'package:flatbag/models/app_settings.dart';
import 'package:flatbag/screens/settings_view.dart';
import 'package:flatbag/state/home_state.dart';

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('SettingsView aligns checkboxes right, uses compact dropdowns, and renders hairline dividers (${brightness.name})', (
      tester,
    ) async {
      final state = HomeState();
      addTearDown(state.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF9BA2FF), brightness: brightness)),
          home: Scaffold(
            body: ListenableBuilder(
              listenable: state,
              builder: (context, _) => SettingsView(state: state),
            ),
          ),
        ),
      );

      final checkboxes = tester.widgetList<CheckboxListTile>(find.byType(CheckboxListTile)).toList();
      expect(checkboxes, isNotEmpty);
      for (final tile in checkboxes) {
        expect(tile.controlAffinity, ListTileControlAffinity.trailing);
      }

      final stringDropdowns = tester.widgetList<AppDropdown<String>>(find.byType(AppDropdown<String>)).toList();
      final intDropdowns = tester.widgetList<AppDropdown<int>>(find.byType(AppDropdown<int>)).toList();
      final doubleDropdowns = tester.widgetList<AppDropdown<double>>(find.byType(AppDropdown<double>)).toList();

      expect(stringDropdowns.length + intDropdowns.length + doubleDropdowns.length, 11);
      for (final dropdown in [...stringDropdowns, ...intDropdowns, ...doubleDropdowns]) {
        expect(dropdown.width, 210);
        expect(dropdown.triggerHeight, 34);
      }

      final slider = tester.widget<Slider>(find.byType(Slider));
      expect(slider.min, AppScrollbarConfig.minWidth);
      expect(slider.max, AppScrollbarConfig.maxWidth);

      final dividers = tester.widgetList<Divider>(find.byType(Divider)).toList();
      expect(dividers.any((d) => d.thickness == 0.5), isTrue);
      expect(dividers.any((d) => d.thickness == 1.0), isTrue);

      final initialPersist = state.draftSettings.persistWindowSize;
      await tester.tap(find.text('Persist Window Size on Exit'));
      await tester.pump();
      expect(state.draftSettings.persistWindowSize, !initialPersist);

      // Opening a Settings AppDropdown and choosing an item updates draft settings.
      await tester.tap(find.text('Ask every time'));
      await tester.pumpAndSettle();
      expect(find.byKey(AppDropdown.popupSurfaceKey), findsOneWidget);
      await tester.tap(find.text('System-wide'));
      await tester.pumpAndSettle();
      expect(state.draftSettings.defaultInstallScope, 'system');
      expect(find.byKey(AppDropdown.popupSurfaceKey), findsNothing);

      // Minimum items-per-row count dropdowns start disabled and unlock when toggled on.
      final iconCountDropdownFinder = find.byKey(const Key('settings_icon_view_min_columns_dropdown'));
      final gridCountDropdownFinder = find.byKey(const Key('settings_grid_view_min_columns_dropdown'));
      expect(tester.widget<AppDropdown<int>>(iconCountDropdownFinder).enabled, isFalse);
      expect(tester.widget<AppDropdown<int>>(gridCountDropdownFinder).enabled, isFalse);

      await tester.ensureVisible(iconCountDropdownFinder);
      await tester.pumpAndSettle();
      await tester.tap(iconCountDropdownFinder);
      await tester.pumpAndSettle();
      expect(find.byKey(AppDropdown.popupSurfaceKey), findsNothing);

      final iconToggleFinder = find.byKey(const Key('settings_icon_view_min_columns_toggle'));
      await tester.ensureVisible(iconToggleFinder);
      await tester.pumpAndSettle();
      await tester.tap(iconToggleFinder);
      await tester.pumpAndSettle();
      expect(state.draftSettings.iconViewFixedColumnsEnabled, isTrue);
      expect(tester.widget<AppDropdown<int>>(iconCountDropdownFinder).enabled, isTrue);

      await tester.tap(iconCountDropdownFinder);
      await tester.pumpAndSettle();
      expect(find.byKey(AppDropdown.popupSurfaceKey), findsOneWidget);
      await tester.tap(find.text('8 items'));
      await tester.pumpAndSettle();
      expect(state.draftSettings.iconViewFixedColumns, 8);
    });
  }
}
