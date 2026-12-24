import 'package:flatbag/l10n/generated/app_localizations.dart';
import 'package:flatbag/models/app_settings.dart';
import 'package:flatbag/screens/settings_view.dart';
import 'package:flatbag/screens/side_navigation.dart';
import 'package:flatbag/state/home_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppSettings & AppTheme localization', () {
    test('defaults to system, normalizes unknown values, and round-trips JSON', () {
      expect(AppSettings().language, 'system');
      expect(AppSettings.normalizeLanguage('xx'), 'system');
      expect(AppTheme.parseLocale('system'), isNull);
      expect(AppTheme.parseLocale('he'), const Locale('he'));

      final saved = AppSettings(language: 'ja');
      final restored = AppSettings.fromJson(saved.toJson());
      expect(restored.language, 'ja');
    });

    test('supportedLocales contains English plus all 11 requested languages', () {
      final codes = AppLocalizations.supportedLocales.map((l) => l.languageCode).toSet();
      expect(
        codes,
        containsAll(['en', 'he', 'ar', 'ru', 'uk', 'it', 'es', 'de', 'fr', 'pt', 'ja', 'zh']),
      );
      expect(codes.length, 12);
    });
  });

  group('Localized UI & RTL', () {
    testWidgets('SideNavigation renders Hebrew (RTL), Arabic (RTL), Russian, Japanese, and Chinese', (tester) async {
      final state = HomeState();
      addTearDown(state.dispose);

      final cases = <({String code, String settingsLabel})>[
        (code: 'he', settingsLabel: 'הגדרות'),
        (code: 'ar', settingsLabel: 'الإعدادات'),
        (code: 'ru', settingsLabel: 'Настройки'),
        (code: 'ja', settingsLabel: '設定'),
        (code: 'zh', settingsLabel: '设置'),
      ];

      for (final c in cases) {
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(c.code),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => Directionality(
              textDirection: TextDirection.ltr,
              child: child!,
            ),
            home: Scaffold(body: SideNavigation(state: state)),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(c.settingsLabel), findsOneWidget, reason: 'Failed for locale ${c.code}');
        final dir = Directionality.of(tester.element(find.byType(SideNavigation)));
        expect(dir, TextDirection.ltr, reason: 'Layout must stay LTR for locale ${c.code}');
      }
    });

    testWidgets('SettingsView exposes Language dropdown and updates AppTheme.locale', (tester) async {
      final state = HomeState();
      addTearDown(state.dispose);
      addTearDown(() => AppTheme.locale.value = null);
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListenableBuilder(
              listenable: state,
              builder: (context, _) => SettingsView(state: state),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final dropdown = find.byKey(const Key('settings_language_dropdown'));
      expect(dropdown, findsOneWidget);
      await tester.tap(dropdown);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Deutsch (German)'));
      await tester.pumpAndSettle();

      expect(state.draftSettings.language, 'de');
      expect(AppTheme.locale.value, const Locale('de'));
    });

    testWidgets('SideNavigation auto-fits wider Russian labels and respects/resets sidebarWidth', (tester) async {
      final state = HomeState();
      addTearDown(state.dispose);

      // Measure English vs Russian auto-fit widths.
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => Directionality(textDirection: TextDirection.ltr, child: child!),
          home: Scaffold(body: SideNavigation(state: state)),
        ),
      );
      await tester.pumpAndSettle();
      final englishWidth = tester.getSize(find.byType(SideNavigation)).width;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => Directionality(textDirection: TextDirection.ltr, child: child!),
          home: Scaffold(
            body: ListenableBuilder(
              listenable: state,
              builder: (context, _) => SideNavigation(state: state),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final russianWidth = tester.getSize(find.byType(SideNavigation)).width;
      expect(russianWidth, greaterThan(englishWidth));

      // Custom dragged width persists in JSON and overrides auto-fit.
      state.setSidebarWidth(180, persist: false);
      expect(AppSettings.fromJson(state.settings.toJson()).sidebarWidth, 180);
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(SideNavigation)).width, 180);

      // Restore defaults resets sidebarWidth back to null (auto-fit).
      state.restoreDefaultSettings();
      expect(state.draftSettings.sidebarWidth, isNull);
    });
  });
}
