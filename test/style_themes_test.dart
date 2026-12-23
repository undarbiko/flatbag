import 'dart:io';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/components/app_dropdown.dart';
import 'package:flatbag/components/app_scrollbar.dart';
import 'package:flatbag/components/app_search_field.dart';
import 'package:flatbag/components/styled_dialog_shell.dart';
import 'package:flatbag/components/styled_surface.dart';
import 'package:flatbag/components/styled_window_title_bar.dart';
import 'package:flatbag/main.dart';
import 'package:flatbag/models/app_color_theme.dart';
import 'package:flatbag/models/app_settings.dart';
import 'package:flatbag/models/app_style_theme.dart';
import 'package:flatbag/models/background_task.dart';
import 'package:flatbag/models/flatpak_app.dart';
import 'package:flatbag/models/theme_surface_spec.dart';
import 'package:flatbag/screens/installed_apps_view.dart';
import 'package:flatbag/screens/message_view.dart';
import 'package:flatbag/screens/processes_view.dart';
import 'package:flatbag/screens/settings_view.dart';
import 'package:flatbag/screens/side_navigation.dart';
import 'package:flatbag/screens/updates_view.dart';
import 'package:flatbag/services/style_theme_storage_service.dart';
import 'package:flatbag/services/theme_storage_service.dart';
import 'package:flatbag/services/window_shape_service.dart';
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

class _InMemoryStyleThemeStorageService extends StyleThemeStorageService {
  List<AppStyleTheme> savedStyles = [];

  @override
  Future<List<AppStyleTheme>> loadCustomStyleThemes() async => List<AppStyleTheme>.from(savedStyles);

  @override
  Future<void> saveCustomStyleThemes(List<AppStyleTheme> styles) async {
    savedStyles = List<AppStyleTheme>.from(styles);
  }
}

void main() {
  tearDown(() {
    AppTheme.customTheme.value = null;
    AppTheme.themeMode.value = ThemeMode.system;
    AppTheme.styleTheme.value = BuiltInStyleThemes.defaultStyle;
    AppTheme.seedColor.value = const Color(0xFF9BA2FF);
  });

  group('BuiltInStyleThemes & serialization', () {
    test('provides Default plus 10 built-in style presets with valid linked color themes', () {
      expect(BuiltInStyleThemes.presets.length, 13);
      expect(BuiltInStyleThemes.all.length, 14);
      expect(BuiltInStyleThemes.all.map((s) => s.id).toSet().length, 14);
      expect(BuiltInStyleThemes.defaultStyle.isDefault, isTrue);
      expect(BuiltInStyleThemes.defaultStyle.linkedColorThemeId, isNull);

      for (final style in BuiltInStyleThemes.all) {
        expect(style.isBuiltIn, isTrue);
        if (style.linkedColorThemeId != null) {
          expect(
            BuiltInColorThemes.findById(style.linkedColorThemeId!),
            isNotNull,
            reason: 'Linked color theme ${style.linkedColorThemeId} for ${style.id} must exist',
          );
        }
      }
    });

    test('round-trips AppStyleTheme JSON and persists custom styles to disk', () async {
      final tempDir = await Directory.systemTemp.createTemp('flatbag_style_themes_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final storage = StyleThemeStorageService(storageFile: File('${tempDir.path}/style_themes.json'));
      final custom = BuiltInStyleThemes.findById('style_skeuomorphic')!.copyWith(
        id: 'custom_style_retro',
        name: 'My Retro Style',
        isBuiltIn: false,
        linkedColorThemeId: 'preset_classic_win95',
        componentShape: StyleComponentShape.beveled,
        buttonCornerRadius: 5.0,
        dithering: 0.45,
        frameButtonPlacement: StyleFrameButtonPlacement.left,
        frameButtonOrder: StyleFrameButtonOrder.closeMinMax,
      );

      await storage.saveCustomStyleThemes([custom, BuiltInStyleThemes.defaultStyle]);
      final loaded = await storage.loadCustomStyleThemes();

      expect(loaded.length, 1);
      expect(loaded.first, custom);
      expect(loaded.first.isBuiltIn, isFalse);
      expect(loaded.first.dithering, closeTo(0.45, 0.001));
    });

    test('AppSettings deserializes missing style fields with backwards-compatible defaults', () {
      final settings = AppSettings.fromJson({'themeMode': 'dark'});
      expect(settings.styleTheme, BuiltInStyleThemes.defaultId);
      expect(settings.applyLinkedColorTheme, isTrue);

      final customSettings = AppSettings(
        styleTheme: 'style_macos',
        applyLinkedColorTheme: false,
      );
      final restored = AppSettings.fromJson(customSettings.toJson());
      expect(restored.styleTheme, 'style_macos');
      expect(restored.applyLinkedColorTheme, isFalse);
    });
  });

  group('HomeState style theme CRUD & color theme linking', () {
    test('auto-applies linked color theme when enabled and skips when disabled or unlinked', () {
      final state = HomeState(
        themeStorageService: _InMemoryThemeStorageService(),
        styleThemeStorageService: _InMemoryStyleThemeStorageService(),
      );
      addTearDown(state.dispose);

      expect(state.draftSettings.applyLinkedColorTheme, isTrue);
      expect(state.draftSettings.themeMode, SystemThemeIds.system);

      // Selecting Windows Classic auto-switches color theme to Windows Classic palette.
      state.updateDraftSettings(styleTheme: 'style_windows_classic');
      expect(state.draftSettings.styleTheme, 'style_windows_classic');
      expect(state.draftSettings.themeMode, 'preset_classic_win95');
      expect(AppTheme.styleTheme.value.id, 'style_windows_classic');
      expect(AppTheme.customTheme.value?.id, 'preset_classic_win95');

      // Disabling auto-link preserves current color theme when changing style.
      state.updateDraftSettings(applyLinkedColorTheme: false);
      state.updateDraftSettings(styleTheme: 'style_macos');
      expect(state.draftSettings.styleTheme, 'style_macos');
      expect(state.draftSettings.themeMode, 'preset_classic_win95');

      // Re-enabling auto-link and selecting Default (no linked color) preserves color theme.
      state.updateDraftSettings(applyLinkedColorTheme: true);
      state.updateDraftSettings(styleTheme: BuiltInStyleThemes.defaultId);
      expect(state.draftSettings.styleTheme, BuiltInStyleThemes.defaultId);
      expect(state.draftSettings.themeMode, 'preset_classic_win95');
    });

    test('protects built-in styles, supports custom CRUD, and clears dangling custom color links', () async {
      final themeStorage = _InMemoryThemeStorageService();
      final styleStorage = _InMemoryStyleThemeStorageService();
      final state = HomeState(
        themeStorageService: themeStorage,
        styleThemeStorageService: styleStorage,
      );
      addTearDown(state.dispose);

      // Built-in styles cannot be saved over or deleted.
      await state.saveCustomStyleTheme(BuiltInStyleThemes.findById('style_beos')!);
      expect(state.customStyleThemes, isEmpty);
      await state.deleteCustomStyleTheme('style_beos');
      expect(BuiltInStyleThemes.findById('style_beos'), isNotNull);

      // Save a custom color theme and link a custom style to it.
      final customColor = BuiltInColorThemes.lightPresets.first.copyWith(
        id: 'custom_color_linked',
        name: 'Linked Palette',
        isBuiltIn: false,
      );
      await state.saveCustomTheme(customColor);

      final customStyle = BuiltInStyleThemes.findById('style_plastic')!.copyWith(
        id: 'custom_style_glossy',
        name: 'My Glossy Style',
        isBuiltIn: false,
        linkedColorThemeId: customColor.id,
      );
      await state.saveCustomStyleTheme(customStyle, selectInDraft: true);

      expect(state.customStyleThemes.length, 1);
      expect(state.draftSettings.styleTheme, customStyle.id);
      expect(state.draftSettings.themeMode, customColor.id);

      // Deleting the linked custom color theme clears the style's link cleanly.
      await state.deleteCustomTheme(customColor.id);
      expect(state.customStyleThemes.first.linkedColorThemeId, isNull);

      // Deleting active custom style falls back to Default style.
      await state.deleteCustomStyleTheme(customStyle.id);
      expect(state.customStyleThemes, isEmpty);
      expect(state.draftSettings.styleTheme, BuiltInStyleThemes.defaultId);
      expect(AppTheme.styleTheme.value.id, BuiltInStyleThemes.defaultId);
    });
  });

  group('StyledWindowTitleBar & StyledSurface rendering', () {
    testWidgets('renders macOS left traffic-light buttons in Close-Min-Max order', (tester) async {
      final macStyle = BuiltInStyleThemes.findById('style_macos')!;
      final macColor = BuiltInColorThemes.findById('preset_classic_macos')!;
      final (:light, :dark) = buildAppThemes(
        seedColor: const Color(0xFF9BA2FF),
        themeMode: ThemeMode.light,
        customTheme: macColor,
        styleTheme: macStyle,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: light,
          darkTheme: dark,
          home: Scaffold(
            appBar: StyledWindowTitleBar(
              title: 'FlatBag',
              styleOverride: macStyle,
              enableWindowDrag: false,
            ),
            body: const StyledSurface(
              color: Colors.white,
              child: Text('Body'),
            ),
          ),
        ),
      );

      final closeLeft = tester.getTopLeft(find.byKey(const Key('frame_btn_close'))).dx;
      final minLeft = tester.getTopLeft(find.byKey(const Key('frame_btn_minimize'))).dx;
      final maxLeft = tester.getTopLeft(find.byKey(const Key('frame_btn_maximize'))).dx;
      expect(closeLeft, lessThan(minLeft));
      expect(minLeft, lessThan(maxLeft));
      expect(maxLeft, lessThan(200));
    });

    testWidgets('renders BeOS tab mode with split frame buttons and high-contrast Windows Classic title text', (tester) async {
      final beosStyle = BuiltInStyleThemes.findById('style_beos')!;
      final beosColor = BuiltInColorThemes.findById('preset_classic_beos')!;
      final (:light, :dark) = buildAppThemes(
        seedColor: const Color(0xFF9BA2FF),
        themeMode: ThemeMode.light,
        customTheme: beosColor,
        styleTheme: beosStyle,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: light,
          darkTheme: dark,
          home: Scaffold(
            appBar: StyledWindowTitleBar(
              title: 'FlatBag',
              styleOverride: beosStyle,
              enableWindowDrag: false,
            ),
            body: const SizedBox.shrink(),
          ),
        ),
      );

      expect(find.byKey(const Key('beos_title_tab')), findsOneWidget);
      final closeX = tester.getCenter(find.byKey(const Key('frame_btn_close'))).dx;
      final minX = tester.getCenter(find.byKey(const Key('frame_btn_minimize'))).dx;
      expect(closeX, lessThan(minX));

      // Verify contrast fallback on dark Windows Classic titlebar with black primaryText.
      final titleColor = StyledWindowTitleBar.resolveTitleTextColor(
        const Color(0xFF000000),
        const Color(0xFF0A246A),
      );
      expect(titleColor, Colors.white);
    });

    test('Plastic pill shape uses StadiumBorder only for single-line controls, never tall containers', () {
      final plastic = BuiltInStyleThemes.findById('style_plastic')!;
      expect(plastic.buildShapeBorder(radius: plastic.buttonCornerRadius, allowStadium: true), isA<StadiumBorder>());
      expect(plastic.buildShapeBorder(radius: plastic.cardCornerRadius, allowStadium: false), isA<RoundedRectangleBorder>());
      expect(plastic.buildShapeBorder(radius: plastic.dialogCornerRadius), isA<RoundedRectangleBorder>());
    });

    testWidgets('AppDropdown auto-widens popup beyond narrow trigger for long labels and clamps inside window', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 16, top: 16),
                child: AppDropdown<String>(
                  width: 140,
                  value: 'style_windows_classic',
                  items: const [
                    AppDropdownOption(value: 'style_windows_classic', label: 'Windows Classic', trailingText: 'Preset'),
                    AppDropdownOption(value: 'style_skeuomorphic', label: 'Skeuomorphic Design', trailingText: 'Preset'),
                  ],
                  onChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Windows Classic'));
      await tester.pumpAndSettle();

      final popupRect = tester.getRect(find.byKey(AppDropdown.popupSurfaceKey));
      expect(popupRect.width, greaterThan(180));
      expect(popupRect.right, lessThanOrEqualTo(800 - 8.0 + 0.5));
    });

    testWidgets('selected grid card uses high-contrast selectedItemText and selectedItemSecondaryText', (tester) async {
      final win95Color = BuiltInColorThemes.findById('preset_classic_win95')!;
      final win95Style = BuiltInStyleThemes.findById('style_windows_classic')!;
      final (:light, :dark) = buildAppThemes(
        seedColor: const Color(0xFF9BA2FF),
        themeMode: ThemeMode.light,
        customTheme: win95Color,
        styleTheme: win95Style,
      );

      final state = HomeState(
        themeStorageService: _InMemoryThemeStorageService(),
        styleThemeStorageService: _InMemoryStyleThemeStorageService(),
      );
      addTearDown(state.dispose);
      final sampleApp = FlatpakApp(
        name: 'Animatch',
        application: 'com.holypangolin.Animatch',
        version: '1.0.3',
        branch: 'stable',
        arch: 'x86_64',
        origin: 'flathub',
        installation: 'user',
        ref: 'app/com.holypangolin.Animatch/x86_64/stable',
        active: 'abc123',
        latest: 'abc123',
        runtime: 'org.freedesktop.Platform/x86_64/24.08',
        description: 'Match 3 with cute animals',
        size: '22.1 MB',
        categories: const ['Game'],
        keywords: const ['puzzle'],
        permissions: const [],
      );
      state.flatpakInstalledApps = [sampleApp];
      state.isLoading = false;
      state.installedAppsViewType = 1;
      state.selectedAppId = sampleApp.uniqueId;

      await tester.pumpWidget(
        MaterialApp(
          theme: light,
          darkTheme: dark,
          home: Scaffold(body: InstalledAppsView(state: state)),
        ),
      );
      await tester.pumpAndSettle();

      final titleWidget = tester.widget<Text>(find.text('Animatch'));
      final versionWidget = tester.widget<Text>(find.text('1.0.3'));
      final appIdWidget = tester.widget<Text>(find.text('com.holypangolin.Animatch'));
      final descWidget = tester.widget<Text>(find.text('Match 3 with cute animals'));
      expect(titleWidget.style?.color, Color(win95Color.selectedItemText));
      expect(versionWidget.style?.color, Color(win95Color.selectedItemSecondaryText));
      expect(appIdWidget.style?.color, Color(win95Color.selectedItemSecondaryText));
      expect(descWidget.style?.color, Color(win95Color.selectedItemSecondaryText));
    });
  });

  group('SettingsView & StyleThemeManagerDialog UI', () {
    testWidgets('manages custom styles via copy, live preview, unlinking, and Settings dropdown', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = HomeState(
        themeStorageService: _InMemoryThemeStorageService(),
        styleThemeStorageService: _InMemoryStyleThemeStorageService(),
      );
      addTearDown(state.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListenableBuilder(
              listenable: state,
              builder: (context, _) => SettingsView(state: state),
            ),
          ),
        ),
      );

      // Select Windows XP from Settings Interface Style Theme dropdown -> auto-links Windows XP Luna color theme.
      final styleDropdown = find.byKey(const Key('settings_interface_style_dropdown'));
      await tester.ensureVisible(styleDropdown);
      await tester.pumpAndSettle();
      await tester.tap(styleDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Windows XP'));
      await tester.pumpAndSettle();
      expect(state.draftSettings.styleTheme, 'style_windows_xp');
      expect(state.draftSettings.themeMode, 'preset_classic_winxp');

      // Open Manage Styles dialog.
      final manageButton = find.byKey(const Key('settings_manage_style_themes_button'));
      await tester.ensureVisible(manageButton);
      await tester.pumpAndSettle();
      await tester.tap(manageButton);
      await tester.pumpAndSettle();

      expect(find.text('Manage Interface Style Themes'), findsOneWidget);
      expect(find.byKey(const Key('style_manager_live_preview')), findsNothing);

      // Enable Compact Live Preview.
      await tester.tap(find.byKey(const Key('style_manager_preview_checkbox')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('style_manager_live_preview')), findsOneWidget);

      // Built-in Windows XP has no Delete button, but Copy creates an editable custom copy.
      expect(
        tester.widget<OutlinedButton>(find.byKey(const Key('style_manager_delete_button'))).onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const Key('style_manager_copy_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('style_manager_delete_button')), findsOneWidget);

      // Rename copied style, save, and apply via Use Style.
      await tester.enterText(find.byKey(const Key('style_manager_name_field')), 'Custom XP Remix');
      await tester.pump();
      await tester.tap(find.byKey(const Key('style_manager_use_button')));
      await tester.pumpAndSettle();

      expect(state.customStyleThemes.length, 1);
      expect(state.customStyleThemes.first.name, 'Custom XP Remix');
      expect(state.draftSettings.styleTheme, state.customStyleThemes.first.id);

      // Verify custom style appears in the linked color dropdown as well as Settings after closing.
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Custom XP Remix'), findsOneWidget);

      // Uncheck Apply Linked Color Theme Automatically and switch to BeOS -> color theme stays Windows XP Luna.
      final autoLinkToggle = find.byKey(const Key('settings_apply_linked_color_theme_toggle'));
      await tester.ensureVisible(autoLinkToggle);
      await tester.pumpAndSettle();
      await tester.tap(autoLinkToggle);
      await tester.pumpAndSettle();
      expect(state.draftSettings.applyLinkedColorTheme, isFalse);

      await tester.ensureVisible(styleDropdown);
      await tester.pumpAndSettle();
      await tester.tap(styleDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('BeOS'));
      await tester.pumpAndSettle();
      expect(state.draftSettings.styleTheme, 'style_beos');
      expect(state.draftSettings.themeMode, 'preset_classic_winxp');
    });
  });

  group('Composable Region Surfaces, Per-Side Borders, BeOS Cutout & Input Controls', () {
    test('SurfaceStyleSpec ignores spare colors and sorts percent stops, and RegionColorPalette inherits cleanly', () {
      const twoStop = SurfaceStyleSpec(
        type: SurfaceFillType.linearGradient,
        stop1: 10,
        stop2: 80,
        stop3: 100,
        useColor2: true,
        useColor3: false,
      );
      final resolved2 = twoStop.resolveStops(Colors.red, Colors.green, Colors.blue);
      expect(resolved2.colors, [Colors.red, Colors.green]);
      expect(resolved2.stops, [closeTo(0.1, 0.001), closeTo(0.8, 0.001)]);

      const oneStop = SurfaceStyleSpec(useColor2: false, useColor3: false);
      final resolved1 = oneStop.resolveStops(Colors.red, Colors.green, Colors.blue);
      expect(resolved1.colors, [Colors.red, Colors.red]);

      const regionSpec = RegionStyleSpec(
        surface: twoStop,
        border: BorderStyleSpec(
          showTop: true,
          showRight: false,
          showBottom: true,
          showLeft: false,
          type: RegionBorderType.dashed,
          width: 2.5,
          cornerRadius: 10.0,
        ),
        shapeOverrideName: 'beveled',
      );
      expect(RegionStyleSpec.fromJson(regionSpec.toJson()), regionSpec);

      final baseTheme = BuiltInColorThemes.classicPresets.first;
      final overridden = baseTheme.copyWith(
        regionOverrides: {
          ThemeRegionId.header: const RegionColorPalette(
            surface1: 0xFF112233,
            borderBottom: 0xFFFFAA00,
            auxiliary: 0xFF00FF88,
          ),
        },
      );
      final roundTripped = AppColorTheme.fromJson(overridden.toJson());
      final resolvedHeader = roundTripped.resolveRegion(ThemeRegionId.header);
      expect(resolvedHeader.surface1, const Color(0xFF112233));
      expect(resolvedHeader.borderBottom, const Color(0xFFFFAA00));
      expect(resolvedHeader.auxiliary, const Color(0xFF00FF88));
      // Non-overridden fields inherit from base palette.
      expect(resolvedHeader.text, Color(baseTheme.titleBarText));
    });

    test('WindowShapeService.buildBeosCutoutRects produces L-shaped tab + body rectangles', () {
      final rects = WindowShapeService.buildBeosCutoutRects(
        windowSize: const Size(1000, 700),
        tabWidth: 280,
        tabHeight: 34,
      );
      expect(rects.length, 2);
      expect(rects[0], const Rect.fromLTWH(0, 0, 280, 34));
      expect(rects[1], const Rect.fromLTWH(0, 34, 1000, 666));
    });

    testWidgets('StyledSurface renders all 10 surface fills and 8 per-side border types with rounded corners cleanly', (
      tester,
    ) async {
      final colors = const ResolvedRegionColors(
        surface1: Color(0xFF2B5B8A),
        surface2: Color(0xFF5C93C4),
        surface3: Color(0xFF1A3654),
        borderTop: Colors.red,
        borderRight: Colors.green,
        borderBottom: Colors.blue,
        borderLeft: Colors.orange,
        auxiliary: Colors.yellow,
        text: Colors.white,
        subText: Colors.white70,
      );

      for (final fillType in SurfaceFillType.values) {
        for (final borderType in RegionBorderType.values) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: StyledSurface(
                    width: 140,
                    height: 60,
                    color: colors.surface1,
                    regionColors: colors,
                    regionStyle: RegionStyleSpec(
                      surface: SurfaceStyleSpec(type: fillType, useColor2: true, useColor3: true),
                      border: BorderStyleSpec(
                        showTop: true,
                        showRight: true,
                        showBottom: true,
                        showLeft: false,
                        type: borderType,
                        width: 2.0,
                        cornerRadius: 10.0,
                      ),
                    ),
                    child: const Text('Sample'),
                  ),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull, reason: 'Failed for $fillType + $borderType');
        }
      }
    });

    testWidgets('AppSearchField and labeled AppDropdown match height across all label placements and size factors', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);

      for (final placement in InputLabelPlacement.values) {
        for (final sizeFactor in InputSizeFactor.values) {
          final style = BuiltInStyleThemes.findById('style_windows_10')!.copyWith(
            inputLabelPlacement: placement,
            inputSizeFactor: sizeFactor,
          );
          final (:light, :dark) = buildAppThemes(
            seedColor: const Color(0xFF9BA2FF),
            themeMode: ThemeMode.light,
            styleTheme: style,
          );

          await tester.pumpWidget(
            MaterialApp(
              theme: light,
              darkTheme: dark,
              home: Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: AppSearchField(
                          key: const Key('parity_search'),
                          controller: controller,
                          labelText: 'Search',
                          hintText: 'Find...',
                          onChanged: (_) {},
                          onClear: () {},
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppDropdown<String>(
                          key: const Key('parity_dropdown'),
                          labelText: 'Category',
                          isExpanded: true,
                          value: 'All',
                          items: const [AppDropdownOption(value: 'All', label: 'All')],
                          onChanged: (_) {},
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final searchRect = tester.getRect(find.byKey(const Key('parity_search')));
          final dropdownRect = tester.getRect(find.byKey(const Key('parity_dropdown')));
          expect(
            searchRect.height,
            closeTo(dropdownRect.height, 0.01),
            reason: 'Height mismatch for $placement / $sizeFactor',
          );
        }
      }
    });

    testWidgets('renders all PopupTabStyle modes, PageSelectorStyle modes, BeOS cutout bar, and styled Logs page', (
      tester,
    ) async {
      final state = HomeState(
        themeStorageService: _InMemoryThemeStorageService(),
        styleThemeStorageService: _InMemoryStyleThemeStorageService(),
      );
      state.log('Test log line');
      addTearDown(state.dispose);

      for (final tabStyle in PopupTabStyle.values) {
        final style = BuiltInStyleThemes.findById('style_windows_classic')!.copyWith(popupTabStyle: tabStyle);
        final (:light, :dark) = buildAppThemes(
          seedColor: const Color(0xFF9BA2FF),
          themeMode: ThemeMode.light,
          styleTheme: style,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: light,
            darkTheme: dark,
            home: const Scaffold(
              body: DefaultTabController(
                length: 2,
                child: Column(
                  children: [
                    StyledPopupTabBar(tabs: [Tab(text: 'A'), Tab(text: 'B')]),
                    Expanded(child: TabBarView(children: [Text('Tab A'), Text('Tab B')])),
                  ],
                ),
              ),
            ),
          ),
        );
        expect(find.byKey(const Key('styled_popup_tab_bar')), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      for (final selectorStyle in PageSelectorStyle.values) {
        final style = BuiltInStyleThemes.findById('style_beos')!.copyWith(pageSelectorStyle: selectorStyle);
        final (:light, :dark) = buildAppThemes(
          seedColor: const Color(0xFF9BA2FF),
          themeMode: ThemeMode.light,
          styleTheme: style,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: light,
            darkTheme: dark,
            home: Scaffold(
              appBar: StyledWindowTitleBar(
                title: 'FlatBag',
                styleOverride: style,
                isBeosCutoutActive: true,
                enableWindowDrag: false,
              ),
              body: Row(
                children: [
                  SideNavigation(state: state),
                  Expanded(child: MessageView(state: state)),
                ],
              ),
            ),
          ),
        );
        expect(find.byKey(const Key('beos_cutout_transparent_area')), findsOneWidget);
        expect(find.byKey(const Key('logs_page_styled_container')), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('per-view item regions (selected & unselected) style List, Grid, Icon, Updates, and Processes items', (
      tester,
    ) async {
      final state = HomeState(
        themeStorageService: _InMemoryThemeStorageService(),
        styleThemeStorageService: _InMemoryStyleThemeStorageService(),
      );
      addTearDown(state.dispose);

      final app1 = FlatpakApp(
        name: 'Alpha App',
        application: 'org.example.Alpha',
        version: '1.0',
        branch: 'stable',
        arch: 'x86_64',
        origin: 'flathub',
        installation: 'user',
        ref: 'app/org.example.Alpha/x86_64/stable',
        active: 'abc',
        latest: 'abc',
        size: '10 MB',
        runtime: 'org.gnome.Platform',
        description: 'First app',
        categories: ['Utility'],
        keywords: const [],
        permissions: const [],
      );
      final app2 = FlatpakApp(
        name: 'Beta App',
        application: 'org.example.Beta',
        version: '2.0',
        branch: 'stable',
        arch: 'x86_64',
        origin: 'flathub',
        installation: 'user',
        ref: 'app/org.example.Beta/x86_64/stable',
        active: 'def',
        latest: 'def',
        size: '20 MB',
        runtime: 'org.gnome.Platform',
        description: 'Second app',
        categories: ['Utility'],
        keywords: const [],
        permissions: const [],
      );
      state.isLoading = false;
      state.flatpakInstalledApps = [app1, app2];
      state.flatpakUpdates = [app1, app2];
      state.selectedAppId = app1.uniqueId;
      state.completedTasks = [
        BackgroundTask(id: 't1', name: 'Alpha App', type: TaskType.update, status: TaskStatus.success),
      ];
      state.selectedTaskId = 't1';

      // Default iconItem is borderless/transparent when unselected (Option A),
      // while iconItemSelected has a visible border & surface.
      final defaultStyle = BuiltInStyleThemes.defaultStyle;
      expect(defaultStyle.resolveRegion(ThemeRegionId.iconItem).border.hasVisibleBorder, isFalse);
      expect(defaultStyle.resolveRegion(ThemeRegionId.iconItemSelected).border.hasVisibleBorder, isTrue);

      final baseColorTheme = BuiltInColorThemes.classicPresets.first;
      expect(baseColorTheme.resolveRegion(ThemeRegionId.iconItem).surface1.a, 0.0);
      expect(baseColorTheme.resolveRegion(ThemeRegionId.iconItemSelected).surface1.a, greaterThan(0.9));

      // Custom per-view styles for all 6 item regions (including boxed unselected icon items).
      final customStyle = BuiltInStyleThemes.findById('style_beos')!.copyWith(
        id: 'custom_items_style',
        name: 'Custom Items',
        isBuiltIn: false,
        regionStyles: {
          ThemeRegionId.listItem: const RegionStyleSpec(
            surface: SurfaceStyleSpec(type: SurfaceFillType.stripedPattern),
            border: BorderStyleSpec(type: RegionBorderType.dashed, width: 1.5, cornerRadius: 4.0),
          ),
          ThemeRegionId.listItemSelected: const RegionStyleSpec(
            surface: SurfaceStyleSpec(type: SurfaceFillType.glossy),
            border: BorderStyleSpec(type: RegionBorderType.doubleLine, width: 2.0, cornerRadius: 8.0),
          ),
          ThemeRegionId.gridItem: const RegionStyleSpec(
            surface: SurfaceStyleSpec(type: SurfaceFillType.linearGradient, useColor2: true),
            border: BorderStyleSpec(type: RegionBorderType.bevelRaised, width: 2.0, cornerRadius: 6.0),
          ),
          ThemeRegionId.gridItemSelected: const RegionStyleSpec(
            surface: SurfaceStyleSpec(type: SurfaceFillType.glossy),
            border: BorderStyleSpec(type: RegionBorderType.solid, width: 2.5, cornerRadius: 12.0),
          ),
          ThemeRegionId.iconItem: const RegionStyleSpec(
            surface: SurfaceStyleSpec(type: SurfaceFillType.dotsPattern),
            border: BorderStyleSpec(type: RegionBorderType.solid, width: 1.0, cornerRadius: 6.0),
          ),
          ThemeRegionId.iconItemSelected: const RegionStyleSpec(
            surface: SurfaceStyleSpec(type: SurfaceFillType.glossy),
            border: BorderStyleSpec(type: RegionBorderType.bevelRaised, width: 2.0, cornerRadius: 10.0),
          ),
        },
      );
      final customColor = baseColorTheme.copyWith(
        id: 'custom_items_color',
        name: 'Custom Item Colors',
        isBuiltIn: false,
        regionOverrides: const {
          ThemeRegionId.iconItem: RegionColorPalette(surface1: 0xFFEEEEEE, borderTop: 0xFF333333),
          ThemeRegionId.listItemSelected: RegionColorPalette(surface1: 0xFF1E3A8A, text: 0xFFFFFFFF),
        },
      );
      final (:light, :dark) = buildAppThemes(
        seedColor: const Color(0xFF9BA2FF),
        themeMode: ThemeMode.light,
        customTheme: customColor,
        styleTheme: customStyle,
      );

      // Verify List, Grid, and Icon views of InstalledAppsView all render cleanly with distinct StyledSurface specs.
      for (final viewType in [0, 1, 2]) {
        state.installedAppsViewType = viewType;
        await tester.pumpWidget(
          MaterialApp(
            theme: light,
            darkTheme: dark,
            home: Scaffold(body: InstalledAppsView(state: state)),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(StyledSurface), findsAtLeastNWidgets(2), reason: 'Expected styled items for viewType=$viewType');
        expect(tester.takeException(), isNull);
      }

      // Verify UpdatesView and ProcessesView both apply listItem / listItemSelected cleanly.
      await tester.pumpWidget(
        MaterialApp(
          theme: light,
          darkTheme: dark,
          home: Scaffold(body: UpdatesView(state: state)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(StyledSurface), findsAtLeastNWidgets(2));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        MaterialApp(
          theme: light,
          darkTheme: dark,
          home: Scaffold(body: ProcessesView(state: state)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(StyledSurface), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('vertical AppScrollbar thumb drags smoothly on SettingsView under BeOS theme', (tester) async {
      tester.view.physicalSize = const Size(1100, 650);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = HomeState(
        themeStorageService: _InMemoryThemeStorageService(),
        styleThemeStorageService: _InMemoryStyleThemeStorageService(),
      );
      addTearDown(state.dispose);

      final beosStyle = BuiltInStyleThemes.findById('style_beos')!;
      final beosColor = BuiltInColorThemes.findById('preset_classic_beos')!;
      final (:light, :dark) = buildAppThemes(
        seedColor: const Color(0xFF9BA2FF),
        themeMode: ThemeMode.light,
        customTheme: beosColor,
        styleTheme: beosStyle,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: light,
          darkTheme: dark,
          home: Scaffold(
            body: AppScrollbar(
              controller: state.scrollController,
              child: SettingsView(state: state),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(state.scrollController.offset, 0.0);
      final thumb = find.byKey(AppScrollbar.verticalThumbKey);
      expect(thumb, findsOneWidget);

      await tester.drag(thumb, const Offset(0, 180));
      await tester.pumpAndSettle();

      expect(state.scrollController.offset, greaterThan(100.0));
    });

    test('WindowShapeService.setCornerRadius clamps and deduplicates channel calls', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      WindowShapeService.resetTestCache(composited: true);
      final calls = <double>[];
      const channel = MethodChannel('io.github.undarbiko.flatbag/window_shape');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'setCornerRadius') {
          final args = call.arguments as Map;
          calls.add((args['radius'] as num).toDouble());
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
        WindowShapeService.resetTestCache();
      });

      await WindowShapeService.setCornerRadius(12.0);
      await WindowShapeService.setCornerRadius(12.0); // deduped
      await WindowShapeService.setCornerRadius(99.0); // clamped to 40.0
      await WindowShapeService.setCornerRadius(0.0);

      expect(calls, [12.0, 40.0, 0.0]);
    });

    testWidgets('StyledPopupTabBar scales tab height with InputSizeFactor (wide = 46px)', (tester) async {
      final heights = <InputSizeFactor, double>{};

      for (final factor in InputSizeFactor.values) {
        final style = BuiltInStyleThemes.findById('style_windows_10')!.copyWith(
          inputSizeFactor: factor,
          popupTabStyle: PopupTabStyle.underline,
        );
        final (:light, :dark) = buildAppThemes(
          seedColor: const Color(0xFF9BA2FF),
          themeMode: ThemeMode.light,
          styleTheme: style,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: light,
            darkTheme: dark,
            home: const Scaffold(
              body: DefaultTabController(
                length: 2,
                child: Column(
                  children: [
                    StyledPopupTabBar(tabs: [Tab(text: 'Details'), Tab(text: 'Stats')]),
                    Expanded(child: TabBarView(children: [SizedBox(), SizedBox()])),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        heights[factor] = tester.getSize(find.byType(TabBar)).height;
      }

      expect(heights[InputSizeFactor.wide], closeTo(46.0, 2.0));
      expect(heights[InputSizeFactor.normal]!, lessThan(heights[InputSizeFactor.wide]!));
      expect(heights[InputSizeFactor.compact]!, lessThan(heights[InputSizeFactor.normal]!));
      expect(heights[InputSizeFactor.veryCompact]!, lessThan(heights[InputSizeFactor.compact]!));
    });

    testWidgets('frameButtonIconOnHoverOnly works independently for any frame button shape and persists in JSON', (
      tester,
    ) async {
      final macStyle = BuiltInStyleThemes.findById('style_macos')!;
      expect(macStyle.frameButtonIconOnHoverOnly, isTrue);

      final customSquare = BuiltInStyleThemes.findById('style_windows_10')!.copyWith(
        id: 'custom_hover_square',
        name: 'Hover Square',
        isBuiltIn: false,
        frameButtonIconOnHoverOnly: true,
      );
      expect(AppStyleTheme.fromJson(customSquare.toJson()).frameButtonIconOnHoverOnly, isTrue);

      // macOS circle button with hover-only disabled shows icons immediately without hover.
      final macAlwaysVisible = macStyle.copyWith(frameButtonIconOnHoverOnly: false);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: StyledWindowTitleBar(
              title: 'FlatBag',
              styleOverride: macAlwaysVisible,
              enableWindowDrag: false,
            ),
          ),
        ),
      );
      expect(find.byIcon(Icons.close), findsOneWidget);
      expect(find.byIcon(Icons.minimize), findsOneWidget);
      expect(find.byIcon(Icons.crop_square), findsOneWidget);

      // Square button with hover-only enabled hides icons until hovered.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: StyledWindowTitleBar(
              title: 'FlatBag',
              styleOverride: customSquare,
              enableWindowDrag: false,
            ),
          ),
        ),
      );
      expect(find.byIcon(Icons.close), findsNothing);
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(find.byKey(const Key('frame_btn_close'))));
      await tester.pump();
      expect(find.byIcon(Icons.close), findsOneWidget);
    });

    test('new macOS Dark, GTK3, and Skeuomorphic/Neumorphism presets have dual shadows and valid links', () {
      expect(BuiltInColorThemes.findById('preset_classic_macos_dark')?.effectiveBrightness, Brightness.dark);
      expect(BuiltInStyleThemes.findById('style_macos')?.linkedColorThemeId, 'preset_classic_macos');

      final gtk3 = BuiltInStyleThemes.findById('style_gtk3')!;
      expect(gtk3.linkedColorThemeId, 'preset_classic_gtk3');
      expect(BuiltInColorThemes.findById(gtk3.linkedColorThemeId!), isNotNull);

      for (final id in ['style_skeuomorphic', 'style_skeuo_leather', 'style_neumorphism']) {
        final style = BuiltInStyleThemes.findById(id)!;
        expect(style.neumorphicDualShadows, isTrue, reason: '$id should enable dual shadows');
        expect(BuiltInColorThemes.findById(style.linkedColorThemeId!), isNotNull);
        expect(style.buildShadows().length, 2, reason: '$id should emit highlight + drop shadows');
        final roundTripped = AppStyleTheme.fromJson(style.toJson());
        expect(roundTripped.neumorphicDualShadows, isTrue);
      }

      expect(BuiltInColorThemes.findById('preset_softui_ice'), isNotNull);
      expect(BuiltInColorThemes.findById('preset_softui_amber'), isNotNull);
    });

    test('fontFamily and highContrastMode round-trip JSON and apply to ThemeData', () {
      final style = BuiltInStyleThemes.findById('style_windows_10')!.copyWith(
        id: 'custom_a11y_style',
        name: 'Accessible Mono',
        isBuiltIn: false,
        fontFamily: StyleFontFamily.monospace,
        highContrastMode: true,
      );
      final decoded = AppStyleTheme.fromJson(style.toJson());
      expect(decoded.fontFamily, StyleFontFamily.monospace);
      expect(decoded.highContrastMode, isTrue);

      final (:light, :dark) = buildAppThemes(
        seedColor: const Color(0xFF9BA2FF),
        themeMode: ThemeMode.light,
        styleTheme: decoded,
      );
      expect(light.textTheme.bodyMedium?.fontFamily, 'monospace');
      expect(light.dividerColor, Colors.black);
      expect(dark.dividerColor, Colors.white);
    });
  });
}
