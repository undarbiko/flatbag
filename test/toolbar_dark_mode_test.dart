import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/components/app_dropdown.dart';
import 'package:flatbag/components/app_search_field.dart';
import 'package:flatbag/main.dart';
import 'package:flatbag/screens/installed_apps_toolbar.dart';
import 'package:flatbag/screens/remote_apps_toolbar.dart';
import 'package:flatbag/screens/updates_toolbar.dart';
import 'package:flatbag/state/home_state.dart';

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('Toolbars use themed dropdown text and divider colors (${brightness.name})', (tester) async {
      final state = HomeState();
      addTearDown(state.dispose);

      final theme = ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF9BA2FF), brightness: brightness));

      for (final toolbar in [
        InstalledAppsToolbar(state: state),
        RemoteAppsToolbar(state: state),
        UpdatesToolbar(state: state),
      ]) {
        await tester.pumpWidget(MaterialApp(theme: theme, home: Scaffold(body: toolbar)));
        await tester.pumpAndSettle();

        final searchFinder = find.descendant(
          of: find.byWidget(toolbar),
          matching: find.byType(AppSearchField),
        );
        expect(searchFinder, findsOneWidget);
        final searchRect = tester.getRect(searchFinder);

        final dropdownFinders = find.descendant(
          of: find.byWidget(toolbar),
          matching: find.byType(AppDropdown<String>),
        );
        final dropdowns = tester.widgetList<AppDropdown<String>>(dropdownFinders).toList();
        expect(dropdowns, isNotEmpty);
        for (int i = 0; i < dropdowns.length; i++) {
          final dropdown = dropdowns[i];
          expect(dropdown.isExpanded, isTrue);
          expect(dropdown.labelText, isNotNull);

          final dropdownFinder = dropdownFinders.at(i);
          expect(
            find.descendant(of: dropdownFinder, matching: find.byType(AppLabeledFieldFrame)),
            findsOneWidget,
          );
          final dropdownRect = tester.getRect(dropdownFinder);
          expect(dropdownRect.height, closeTo(searchRect.height, 0.01));
          expect(dropdownRect.top, closeTo(searchRect.top, 0.01));

          final selectedText = tester.widget<Text>(
            find.descendant(of: dropdownFinder, matching: find.text(dropdown.value)).first,
          );
          expect(selectedText.style?.color, theme.colorScheme.onSurface);
        }

        final divider = tester.widget<VerticalDivider>(
          find.descendant(of: find.byWidget(toolbar), matching: find.byType(VerticalDivider)),
        );
        expect(divider.color, theme.dividerColor);
      }
    });
  }

  test('App themes align dividerTheme color with dividerColor in all theme modes', () {
    for (final mode in ThemeMode.values) {
      final (:light, :dark) = buildAppThemes(seedColor: const Color(0xFF9BA2FF), themeMode: mode);
      expect(light.dividerTheme.color, light.dividerColor);
      expect(dark.dividerTheme.color, dark.dividerColor);
    }
  });
}
