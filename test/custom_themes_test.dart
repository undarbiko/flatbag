import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/components/app_dropdown.dart';
import 'package:flatbag/components/color_picker_dialog.dart';
import 'package:flatbag/components/theme_manager_dialog.dart';
import 'package:flatbag/main.dart';
import 'package:flatbag/models/app_color_theme.dart';
import 'package:flatbag/models/app_settings.dart';
import 'package:flatbag/models/theme_surface_spec.dart';
import 'package:flatbag/screens/settings_view.dart';
import 'package:flatbag/services/theme_storage_service.dart';
import 'package:flatbag/state/home_state.dart';

class _InMemoryThemeStorageService extends ThemeStorageService {
  List<AppColorTheme> savedThemes = [];

  @override
  Future<List<AppColorTheme>> loadCustomThemes() async => List<AppColorTheme>.from(savedThemes);

  @override
  Future<void> saveCustomThemes(List<AppColorTheme> themes) async {
    savedThemes = List<AppColorTheme>.from(themes);
  }
}

void main() {
  tearDown(() {
    AppTheme.customTheme.value = null;
    AppTheme.themeMode.value = ThemeMode.system;
    AppTheme.seedColor.value = const Color(0xFF9BA2FF);
  });

  group('BuiltInColorThemes & exact ThemeData construction', () {
    test('provides 4 light, 4 dark, and 7 classic built-in presets with unique IDs', () {
      expect(BuiltInColorThemes.lightPresets.length, 4);
      expect(BuiltInColorThemes.darkPresets.length, 4);
      expect(BuiltInColorThemes.classicPresets.length, 13);
      expect(BuiltInColorThemes.all.length, 21);
      expect(BuiltInColorThemes.all.map((t) => t.id).toSet().length, 21);
      for (final preset in BuiltInColorThemes.all) {
        expect(preset.isBuiltIn, isTrue);
      }
    });

    test('all 15 built-in color presets maintain readable WCAG contrast across every text role', () {
      double contrastRatio(int fgInt, int bgInt) {
        final l1 = Color(fgInt).computeLuminance();
        final l2 = Color(bgInt).computeLuminance();
        final lighter = l1 > l2 ? l1 : l2;
        final darker = l1 > l2 ? l2 : l1;
        return (lighter + 0.05) / (darker + 0.05);
      }

      for (final preset in BuiltInColorThemes.all) {
        expect(
          contrastRatio(preset.primaryText, preset.pageBackground),
          greaterThanOrEqualTo(4.5),
          reason: '${preset.name}: primaryText on pageBackground',
        );
        expect(
          contrastRatio(preset.itemTitleText, preset.cardBackground),
          greaterThanOrEqualTo(4.5),
          reason: '${preset.name}: itemTitleText on cardBackground',
        );
        expect(
          contrastRatio(preset.itemMetaText, preset.cardBackground),
          greaterThanOrEqualTo(3.5),
          reason: '${preset.name}: itemMetaText on cardBackground',
        );
        expect(
          contrastRatio(preset.titleBarText, preset.titleBarBackground),
          greaterThanOrEqualTo(4.5),
          reason: '${preset.name}: titleBarText on titleBarBackground',
        );
        expect(
          contrastRatio(preset.actionBarTitleText, preset.actionBarBackground),
          greaterThanOrEqualTo(4.5),
          reason: '${preset.name}: actionBarTitleText on actionBarBackground',
        );
        expect(
          contrastRatio(preset.statusBarText, preset.statusBarBackground),
          greaterThanOrEqualTo(4.5),
          reason: '${preset.name}: statusBarText on statusBarBackground',
        );
        expect(
          contrastRatio(preset.selectedItemText, preset.selectedItemBackground),
          greaterThanOrEqualTo(4.5),
          reason: '${preset.name}: selectedItemText on selectedItemBackground',
        );
        final pageSelector = AppCustomThemeColors.fromTheme(preset).resolveRegion(ThemeRegionId.pageSelector);
        expect(
          contrastRatio(pageSelector.text.toARGB32(), pageSelector.surface1.toARGB32()),
          greaterThanOrEqualTo(4.5),
          reason: '${preset.name}: pageSelector icon text on pageSelector surface1',
        );
        expect(
          contrastRatio(preset.selectedItemSecondaryText, preset.selectedItemBackground),
          greaterThanOrEqualTo(3.8),
          reason: '${preset.name}: selectedItemSecondaryText on selectedItemBackground',
        );
      }
    });

    test('buildAppThemes preserves every exact user color without light/dark modification', () {
      const custom = AppColorTheme(
        id: 'custom_exact',
        name: 'Exact Custom',
        titleBarBackground: 0xFF0A1B2C,
        titleBarEndBackground: 0xFF1A2B4C,
        actionBarBackground: 0xFF112233,
        windowBorderColor: 0xFF778899,
        bevelHighlightColor: 0xFFEEEEEE,
        bevelShadowColor: 0xFF222222,
        windowMinimizeBackground: 0xFF1A2B3C,
        windowMinimizeIcon: 0xFFE1E1E1,
        windowMinimizeHover: 0xFF2A3B4C,
        windowMaximizeBackground: 0xFF1B2C3D,
        windowMaximizeIcon: 0xFFE2E2E2,
        windowMaximizeHover: 0xFF2B3C4D,
        windowCloseBackground: 0xFF1C2D3E,
        windowCloseIcon: 0xFFE3E3E3,
        windowCloseHover: 0xFFCC1122,
        pageBackground: 0xFF102030,
        cardBackground: 0xFF122334,
        fieldBackground: 0xFF132435,
        statusBarBackground: 0xFF142536,
        primaryText: 0xFFE1E2E3,
        secondaryText: 0xFFA1A2A3,
        outlineColor: 0xFF445566,
        accentColor: 0xFFFF00AA,
        selectedItemBackground: 0xFF223344,
        selectedItemText: 0xFFF0F1F2,
        installedItemTint: 0xFF1A3A2A,
        scrollbarThumb: 0xFF00CC99,
        buttonNormal: 0xFF334455,
        buttonHover: 0xFF445566,
        buttonPressed: 0xFF556677,
        buttonToggled: 0xFF667788,
        buttonText: 0xFFFAFAFA,
        actionExecuteColor: 0xFF00AA44,
        actionInfoColor: 0xFF0088DD,
        actionDangerColor: 0xFFDD3322,
      );

      final (:light, :dark) = buildAppThemes(
        seedColor: const Color(0xFF9BA2FF),
        themeMode: ThemeMode.dark,
        customTheme: custom,
      );

      // Both light and dark slots use the exact same unmodified ThemeData.
      expect(identical(light, dark), isTrue);
      expect(light.scaffoldBackgroundColor, const Color(0xFF102030));
      expect(light.cardTheme.color, const Color(0xFF122334));
      expect(light.cardTheme.surfaceTintColor, Colors.transparent);
      expect(light.cardColor, const Color(0xFF132435));
      expect(light.dividerColor, const Color(0xFF445566));
      expect(light.colorScheme.primary, const Color(0xFFFF00AA));
      expect(light.colorScheme.primaryContainer, const Color(0xFF223344));
      expect(light.colorScheme.onPrimaryContainer, const Color(0xFFF0F1F2));

      final ext = light.extension<AppCustomThemeColors>()!;
      expect(ext.titleBarBackground, const Color(0xFF0A1B2C));
      expect(ext.titleBarEndBackground, const Color(0xFF1A2B4C));
      expect(ext.actionBarBackground, const Color(0xFF112233));
      expect(ext.windowBorderColor, const Color(0xFF778899));
      expect(ext.bevelHighlightColor, const Color(0xFFEEEEEE));
      expect(ext.bevelShadowColor, const Color(0xFF222222));
      expect(ext.windowMinimizeBackground, const Color(0xFF1A2B3C));
      expect(ext.windowMinimizeIcon, const Color(0xFFE1E1E1));
      expect(ext.windowMinimizeHover, const Color(0xFF2A3B4C));
      expect(ext.windowMaximizeBackground, const Color(0xFF1B2C3D));
      expect(ext.windowMaximizeIcon, const Color(0xFFE2E2E2));
      expect(ext.windowMaximizeHover, const Color(0xFF2B3C4D));
      expect(ext.windowCloseBackground, const Color(0xFF1C2D3E));
      expect(ext.windowCloseIcon, const Color(0xFFE3E3E3));
      expect(ext.windowCloseHover, const Color(0xFFCC1122));
      expect(ext.pageBackground, const Color(0xFF102030));
      expect(ext.statusBarBackground, const Color(0xFF142536));
      expect(ext.scrollbarThumb, const Color(0xFF00CC99));
      expect(ext.buttonNormal, const Color(0xFF334455));
      expect(ext.buttonHover, const Color(0xFF445566));
      expect(ext.buttonPressed, const Color(0xFF556677));
      expect(ext.buttonToggled, const Color(0xFF667788));
      expect(ext.buttonText, const Color(0xFFFAFAFA));
      expect(ext.installedItemTint, const Color(0xFF1A3A2A));

      final sem = light.extension<SemanticColors>()!;
      expect(sem.successButton, const Color(0xFF00AA44));
      expect(sem.infoButton, const Color(0xFF0088DD));
      expect(sem.warningButton, const Color(0xFFDD3322));
    });
  });

  group('ThemeStorageService & HomeState custom theme CRUD', () {
    test('persists custom themes, blocks editing/deleting built-ins, and falls back to system on active deletion', () async {
      final tempDir = await Directory.systemTemp.createTemp('flatbag_themes_test_');
      addTearDown(() => tempDir.delete(recursive: true));
      final storage = ThemeStorageService(storageFile: File('${tempDir.path}/themes.json'));
      final state = HomeState(themeStorageService: storage);
      addTearDown(state.dispose);

      final custom = BuiltInColorThemes.darkPresets.first.copyWith(
        id: 'custom_test_1',
        name: 'My Dark Slate',
        isBuiltIn: false,
        pageBackground: 0xFF121212,
      );

      await state.saveCustomTheme(custom, selectInDraft: true);
      expect(state.customThemes.length, 1);
      expect(state.draftSettings.themeMode, 'custom_test_1');
      expect(AppTheme.customTheme.value?.id, 'custom_test_1');

      // Reload from disk verifies persistence.
      final loadedFromDisk = await storage.loadCustomThemes();
      expect(loadedFromDisk.single, custom);

      // Attempting to delete built-in preset or system theme is ignored.
      await state.deleteCustomTheme(SystemThemeIds.dark);
      await state.deleteCustomTheme(BuiltInColorThemes.lightPresets.first.id);
      expect(state.customThemes.length, 1);

      // Deleting the active custom theme falls back safely to Default (system).
      await state.deleteCustomTheme('custom_test_1');
      expect(state.customThemes, isEmpty);
      expect(state.draftSettings.themeMode, SystemThemeIds.system);
      expect(AppTheme.customTheme.value, isNull);
    });
  });

  group('ColorPickerDialog utilities', () {
    test('formats and parses 6-digit hex colors cleanly', () {
      expect(ColorPickerDialog.formatHex(const Color(0xFF5E81AC)), '#5E81AC');
      expect(ColorPickerDialog.parseHex('#5e81ac'), const Color(0xFF5E81AC));
      expect(ColorPickerDialog.parseHex('FF00AA'), const Color(0xFFFF00AA));
      expect(ColorPickerDialog.parseHex('#12345'), isNull);
      expect(ColorPickerDialog.parseHex('ZZZZZZ'), isNull);
    });
  });

  group('SettingsView & ThemeManagerDialog UI', () {
    testWidgets('renames to Interface Color Theme, disables Accent Color for presets, and manages custom themes', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = _InMemoryThemeStorageService();
      final state = HomeState(themeStorageService: storage);
      addTearDown(state.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppThemes(seedColor: const Color(0xFF9BA2FF), themeMode: ThemeMode.light).light,
          home: Scaffold(
            body: ListenableBuilder(
              listenable: state,
              builder: (context, _) => SettingsView(state: state),
            ),
          ),
        ),
      );

      // Entry is renamed to Interface Color Theme with Manage Themes button.
      expect(find.text('Interface Color Theme'), findsOneWidget);
      expect(find.text('Theme Mode'), findsNothing);
      expect(find.byKey(const Key('settings_manage_themes_button')), findsOneWidget);

      // Select Nord Dark preset -> Accent Color becomes disabled with explanatory subtitle.
      final themeDropdown = find.byKey(const Key('settings_interface_theme_dropdown'));
      await tester.ensureVisible(themeDropdown);
      await tester.tap(themeDropdown);
      await tester.pumpAndSettle();
      expect(find.byKey(AppDropdown.popupSurfaceKey), findsOneWidget);
      final popupScrollable = find.descendant(
        of: find.byKey(AppDropdown.popupSurfaceKey),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Nord Dark'),
        120,
        scrollable: popupScrollable,
      );
      await tester.tap(find.text('Nord Dark').last);
      await tester.pumpAndSettle();

      expect(state.draftSettings.themeMode, 'preset_dark_nord');
      expect(find.text('Applies only to Default, Light Mode, and Dark Mode themes.'), findsOneWidget);

      // Open Manage Themes popup.
      final manageButton = find.byKey(const Key('settings_manage_themes_button'));
      await tester.ensureVisible(manageButton);
      await tester.tap(manageButton);
      await tester.pumpAndSettle();
      expect(find.text('Manage Interface Color Themes'), findsOneWidget);

      // On built-in Nord Dark preset: Name field is read-only and Delete is disabled.
      expect(tester.widget<TextField>(find.byKey(ThemeManagerDialog.themeNameInputKey)).enabled, isFalse);
      expect(tester.widget<OutlinedButton>(find.byKey(ThemeManagerDialog.deleteThemeButtonKey)).onPressed, isNull);

      // Copying a built-in system theme (Default) is also supported.
      await tester.tap(find.byKey(const Key('theme_list_item_system')));
      await tester.pumpAndSettle();
      expect(tester.widget<OutlinedButton>(find.byKey(ThemeManagerDialog.deleteThemeButtonKey)).onPressed, isNull);
      await tester.tap(find.byKey(ThemeManagerDialog.copyThemeButtonKey));
      await tester.pumpAndSettle();
      expect(state.customThemes.length, 1);
      expect(state.customThemes.single.name, 'Default Copy');

      // Newly copied custom theme is editable and deletable.
      expect(tester.widget<TextField>(find.byKey(ThemeManagerDialog.themeNameInputKey)).enabled, isTrue);
      expect(tester.widget<OutlinedButton>(find.byKey(ThemeManagerDialog.deleteThemeButtonKey)).onPressed, isNotNull);

      // Compact Live Preview checkbox toggles preview card cleanly.
      expect(find.byKey(ThemeManagerDialog.livePreviewCardKey), findsNothing);
      await tester.tap(find.byKey(ThemeManagerDialog.livePreviewToggleKey));
      await tester.pumpAndSettle();
      expect(find.byKey(ThemeManagerDialog.livePreviewCardKey), findsOneWidget);

      // Rename custom theme and edit Page Background via Hex Color Picker.
      await tester.enterText(find.byKey(ThemeManagerDialog.themeNameInputKey), 'Ocean Slate');
      await tester.pump();
      final pageBgSlot = find.byKey(const Key('theme_color_slot_pageBackground'));
      await tester.ensureVisible(pageBgSlot);
      await tester.tap(pageBgSlot);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(ColorPickerDialog.hexInputKey), '#112233');
      await tester.pump();
      await tester.tap(find.byKey(ColorPickerDialog.confirmButtonKey));
      await tester.pumpAndSettle();

      // Verify separate window frame, action bar, and per-button frame slots are exposed in Manage Themes.
      expect(find.byKey(const Key('theme_color_slot_titleBarBackground')), findsOneWidget);
      expect(find.byKey(const Key('theme_color_slot_actionBarBackground')), findsOneWidget);
      expect(find.byKey(const Key('theme_color_slot_windowBorderColor')), findsOneWidget);
      expect(find.byKey(const Key('theme_color_slot_windowMinimizeBackground')), findsOneWidget);
      expect(find.byKey(const Key('theme_color_slot_windowMinimizeIcon')), findsOneWidget);
      expect(find.byKey(const Key('theme_color_slot_windowMinimizeHover')), findsOneWidget);
      expect(find.byKey(const Key('theme_color_slot_windowMaximizeBackground')), findsOneWidget);
      expect(find.byKey(const Key('theme_color_slot_windowMaximizeIcon')), findsOneWidget);
      expect(find.byKey(const Key('theme_color_slot_windowMaximizeHover')), findsOneWidget);
      expect(find.byKey(const Key('theme_color_slot_windowCloseBackground')), findsOneWidget);
      expect(find.byKey(const Key('theme_color_slot_windowCloseIcon')), findsOneWidget);
      expect(find.byKey(const Key('theme_color_slot_windowCloseHover')), findsOneWidget);

      // Save & Use selects the custom theme and applies exact page background.
      await tester.tap(find.byKey(ThemeManagerDialog.useThemeButtonKey));
      await tester.pumpAndSettle();
      expect(state.customThemes.single.name, 'Ocean Slate');
      expect(state.customThemes.single.pageBackground, 0xFF112233);
      expect(state.draftSettings.themeMode, state.customThemes.single.id);
      expect(AppTheme.customTheme.value?.pageBackground, 0xFF112233);
    });
  });
}
