import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/components/app_scrollbar.dart';
import 'package:flatbag/models/app_settings.dart';
import 'package:flatbag/screens/installed_apps_toolbar.dart';
import 'package:flatbag/screens/remote_apps_toolbar.dart';
import 'package:flatbag/screens/updates_toolbar.dart';
import 'package:flatbag/state/home_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const windowManagerChannel = MethodChannel('window_manager');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      windowManagerChannel,
      (_) async => null,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(windowManagerChannel, null);
    AppTheme.scrollbarConfig.value = const AppScrollbarConfig();
  });

  group('AppSettings scrollbar persistence and HomeState sync', () {
    test('defaults enable scrollbar arrows and use 16px width', () {
      const config = AppScrollbarConfig();
      final settings = AppSettings();

      expect(config.showArrows, isTrue);
      expect(config.width, 16.0);
      expect(settings.scrollbarShowArrows, isTrue);
      expect(settings.scrollbarWidth, 16.0);
    });

    test('serializes, deserializes, and clamps scrollbar settings safely', () {
      final saved = AppSettings(
        scrollbarShowArrows: false,
        scrollbarWidth: 18.0,
        scrollbarHandleStyle: 'beveled',
        scrollbarTrackClickBehavior: 'jump',
      );
      final restored = AppSettings.fromJson(saved.toJson());

      expect(restored.scrollbarShowArrows, isFalse);
      expect(restored.scrollbarWidth, 18.0);
      expect(restored.scrollbarHandleStyle, 'beveled');
      expect(restored.scrollbarTrackClickBehavior, 'jump');

      final malformed = AppSettings.fromJson({
        'scrollbarWidth': 99.0,
        'scrollbarHandleStyle': 'unknown_style',
        'scrollbarTrackClickBehavior': 'unknown_mode',
      });
      expect(malformed.scrollbarShowArrows, isTrue);
      expect(malformed.scrollbarWidth, AppScrollbarConfig.maxWidth);
      expect(malformed.scrollbarHandleStyle, 'pill');
      expect(malformed.scrollbarTrackClickBehavior, 'page');
    });

    test('HomeState previews scrollbar draft changes and reverts on cancel', () {
      final state = HomeState();
      addTearDown(state.dispose);

      state.updateDraftSettings(
        scrollbarShowArrows: false,
        scrollbarWidth: 20.0,
        scrollbarHandleStyle: 'classicGrip',
        scrollbarTrackClickBehavior: 'jump',
      );

      expect(state.settingsHasChanges, isTrue);
      expect(AppTheme.scrollbarConfig.value.showArrows, isFalse);
      expect(AppTheme.scrollbarConfig.value.width, 20.0);
      expect(AppTheme.scrollbarConfig.value.handleStyle, ScrollbarHandleStyle.classicGrip);
      expect(AppTheme.scrollbarConfig.value.trackClickBehavior, ScrollbarTrackClickBehavior.jump);

      state.cancelSettings();

      expect(state.settingsHasChanges, isFalse);
      expect(AppTheme.scrollbarConfig.value, const AppScrollbarConfig());

      state.updateDraftSettings(scrollbarShowArrows: false, scrollbarWidth: 22.0);
      expect(AppTheme.scrollbarConfig.value.showArrows, isFalse);

      state.restoreDefaultSettings();
      expect(AppTheme.scrollbarConfig.value, const AppScrollbarConfig());
    });
  });

  group('AppScrollbar widget behavior', () {
    Widget buildScrollableApp({
      required ScrollController controller,
      AppScrollbarConfig? config,
      int itemCount = 100,
      Brightness brightness = Brightness.light,
    }) {
      return MaterialApp(
        theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF9BA2FF), brightness: brightness)),
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 300,
            child: AppScrollbar(
              controller: controller,
              config: config,
              child: ListView.builder(
                controller: controller,
                itemCount: itemCount,
                itemExtent: 50,
                itemBuilder: (context, index) => Text('Item $index'),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('respects gutter width and reacts to AppTheme.scrollbarConfig changes', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      AppTheme.scrollbarConfig.value = const AppScrollbarConfig(width: 10.0, showArrows: false);
      await tester.pumpWidget(buildScrollableApp(controller: controller));
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byKey(AppScrollbar.gutterKey)).width, 10.0);
      expect(find.byKey(AppScrollbar.upArrowKey), findsNothing);
      expect(find.byKey(AppScrollbar.downArrowKey), findsNothing);

      AppTheme.scrollbarConfig.value = const AppScrollbarConfig(width: 22.0, showArrows: true);
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byKey(AppScrollbar.gutterKey)).width, 22.0);
      expect(find.byKey(AppScrollbar.upArrowKey), findsOneWidget);
      expect(find.byKey(AppScrollbar.downArrowKey), findsOneWidget);
    });

    testWidgets('arrow buttons scroll down and up on tap and repeat on hold', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        buildScrollableApp(
          controller: controller,
          config: const AppScrollbarConfig(showArrows: true, width: 16.0),
        ),
      );
      await tester.pumpAndSettle();

      expect(controller.offset, 0.0);

      await tester.tap(find.byKey(AppScrollbar.downArrowKey));
      await tester.pumpAndSettle();
      final afterOneStep = controller.offset;
      expect(afterOneStep, greaterThan(0.0));

      // Press and hold down arrow past initial repeat delay to verify continuous scrolling.
      final downCenter = tester.getCenter(find.byKey(AppScrollbar.downArrowKey));
      final gesture = await tester.startGesture(downCenter);
      await tester.pump(const Duration(milliseconds: 550));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(controller.offset, greaterThan(afterOneStep + 48.0));

      final beforeUpTap = controller.offset;
      await tester.tap(find.byKey(AppScrollbar.upArrowKey));
      await tester.pumpAndSettle();
      expect(controller.offset, lessThan(beforeUpTap));
    });

    testWidgets('dragging thumb moves scroll offset proportionally', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        buildScrollableApp(
          controller: controller,
          config: const AppScrollbarConfig(showArrows: false, width: 14.0),
        ),
      );
      await tester.pumpAndSettle();

      expect(controller.offset, 0.0);
      await tester.drag(find.byKey(AppScrollbar.thumbKey), const Offset(0, 120));
      await tester.pumpAndSettle();

      expect(controller.offset, greaterThan(1000.0));
      expect(controller.offset, lessThan(controller.position.maxScrollExtent));
    });

    testWidgets('track click pages in page mode and jumps in jump mode', (tester) async {
      final pageController = ScrollController();
      addTearDown(pageController.dispose);

      await tester.pumpWidget(
        buildScrollableApp(
          controller: pageController,
          config: const AppScrollbarConfig(trackClickBehavior: ScrollbarTrackClickBehavior.page),
        ),
      );
      await tester.pumpAndSettle();

      final trackRect = tester.getRect(find.byKey(AppScrollbar.trackKey));
      await tester.tapAt(Offset(trackRect.center.dx, trackRect.bottom - 10));
      await tester.pumpAndSettle();

      // Viewport is 300px, so one page step is ~255px (well short of maxScrollExtent = 4700).
      expect(pageController.offset, closeTo(255.0, 5.0));

      final jumpController = ScrollController();
      addTearDown(jumpController.dispose);

      await tester.pumpWidget(
        buildScrollableApp(
          controller: jumpController,
          config: const AppScrollbarConfig(trackClickBehavior: ScrollbarTrackClickBehavior.jump),
        ),
      );
      await tester.pumpAndSettle();

      final jumpTrackRect = tester.getRect(find.byKey(AppScrollbar.trackKey));
      await tester.tapAt(Offset(jumpTrackRect.center.dx, jumpTrackRect.bottom - 10));
      await tester.pumpAndSettle();

      expect(jumpController.offset, greaterThan(4000.0));
    });

    testWidgets('renders all five handle styles in light and dark themes', (tester) async {
      for (final brightness in [Brightness.light, Brightness.dark]) {
        for (final style in ScrollbarHandleStyle.values) {
          final controller = ScrollController();
          await tester.pumpWidget(
            buildScrollableApp(
              controller: controller,
              brightness: brightness,
              config: AppScrollbarConfig(showArrows: true, width: 16.0, handleStyle: style),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byKey(AppScrollbar.thumbKey), findsOneWidget);
          controller.dispose();
        }
      }
    });

    testWidgets('hides thumb when content fits within viewport', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        buildScrollableApp(
          controller: controller,
          itemCount: 2,
          config: const AppScrollbarConfig(showArrows: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(AppScrollbar.gutterKey), findsOneWidget);
      expect(find.byKey(AppScrollbar.thumbKey), findsNothing);
    });

    testWidgets('arrow buttons render a 1px border on all sides', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        buildScrollableApp(
          controller: controller,
          config: const AppScrollbarConfig(showArrows: true, width: 16.0),
        ),
      );
      await tester.pumpAndSettle();

      for (final key in [AppScrollbar.upArrowKey, AppScrollbar.downArrowKey]) {
        final container = tester.widget<Container>(find.descendant(of: find.byKey(key), matching: find.byType(Container)));
        final decoration = container.decoration as BoxDecoration;
        final border = decoration.border as Border;
        expect(border.top.width, 1.0);
        expect(border.bottom.width, 1.0);
        expect(border.left.width, 1.0);
        expect(border.right.width, 1.0);
      }
    });
  });

  group('Horizontal AppScrollbar and AppDualScrollbar behavior', () {
    testWidgets('horizontal scrollbar arrows and thumb scroll content horizontally', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              height: 120,
              child: AppScrollbar(
                axis: Axis.horizontal,
                controller: controller,
                config: const AppScrollbarConfig(showArrows: true, width: 16.0),
                child: SingleChildScrollView(
                  controller: controller,
                  scrollDirection: Axis.horizontal,
                  child: const SizedBox(width: 1200, height: 100),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(AppScrollbar.horizontalGutterKey), findsOneWidget);
      expect(find.byKey(AppScrollbar.leftArrowKey), findsOneWidget);
      expect(find.byKey(AppScrollbar.rightArrowKey), findsOneWidget);
      expect(find.byKey(AppScrollbar.horizontalThumbKey), findsOneWidget);
      expect(controller.offset, 0.0);

      await tester.tap(find.byKey(AppScrollbar.rightArrowKey));
      await tester.pumpAndSettle();
      final afterArrow = controller.offset;
      expect(afterArrow, greaterThan(0.0));

      await tester.drag(find.byKey(AppScrollbar.horizontalThumbKey), const Offset(80, 0));
      await tester.pumpAndSettle();
      expect(controller.offset, greaterThan(afterArrow));

      final beforeLeft = controller.offset;
      await tester.tap(find.byKey(AppScrollbar.leftArrowKey));
      await tester.pumpAndSettle();
      expect(controller.offset, lessThan(beforeLeft));
    });

    testWidgets('AppDualScrollbar toggles horizontal gutter and corner junction', (tester) async {
      final vController = ScrollController();
      final hController = ScrollController();
      addTearDown(vController.dispose);
      addTearDown(hController.dispose);

      Widget buildDual({required bool showHorizontal}) {
        return MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              height: 200,
              child: AppDualScrollbar(
                verticalController: vController,
                horizontalController: hController,
                showHorizontal: showHorizontal,
                config: const AppScrollbarConfig(showArrows: true, width: 16.0),
                child: SingleChildScrollView(
                  controller: hController,
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: 800,
                    child: ListView.builder(
                      controller: vController,
                      itemCount: 30,
                      itemExtent: 40,
                      itemBuilder: (context, index) => Text('Row $index'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(buildDual(showHorizontal: true));
      await tester.pumpAndSettle();
      expect(find.byKey(AppScrollbar.verticalGutterKey), findsOneWidget);
      expect(find.byKey(AppScrollbar.horizontalGutterKey), findsOneWidget);
      expect(find.byKey(AppDualScrollbar.cornerKey), findsOneWidget);

      await tester.pumpWidget(buildDual(showHorizontal: false));
      await tester.pumpAndSettle();
      expect(find.byKey(AppScrollbar.verticalGutterKey), findsOneWidget);
      expect(find.byKey(AppScrollbar.horizontalGutterKey), findsNothing);
      expect(find.byKey(AppDualScrollbar.cornerKey), findsNothing);
    });
  });

  group('Search/sort toolbars bottom border', () {
    testWidgets('Installed, Remote, and Updates toolbars render a 1px bottom border', (tester) async {
      final state = HomeState();
      addTearDown(state.dispose);

      for (final toolbar in [
        InstalledAppsToolbar(state: state),
        RemoteAppsToolbar(state: state),
        UpdatesToolbar(state: state),
      ]) {
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: toolbar)));
        final container = tester.widget<Container>(find.descendant(of: find.byWidget(toolbar), matching: find.byType(Container)).first);
        final decoration = container.decoration as BoxDecoration;
        final border = decoration.border as Border;
        expect(border.bottom.width, 1.0);
      }
    });
  });
}
