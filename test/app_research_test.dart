import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flatbag/components/app_dropdown.dart';
import 'package:flatbag/components/research_app_button.dart';
import 'package:flatbag/main.dart';
import 'package:flatbag/models/app_settings.dart';
import 'package:flatbag/models/flatpak_app.dart';
import 'package:flatbag/models/flatpak_remote_app.dart';
import 'package:flatbag/screens/installed_app_details_dialog.dart';
import 'package:flatbag/screens/remote_app_details_dialog.dart';
import 'package:flatbag/screens/settings_view.dart';
import 'package:flatbag/state/home_state.dart';
import 'package:flatbag/utils/app_research_launcher.dart';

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

FlatpakApp _makeInstalledApp() {
  return FlatpakApp(
    name: 'Boxes',
    description: 'Simple remote and virtual machines',
    application: 'org.gnome.Boxes',
    version: '47.0',
    branch: 'stable',
    arch: 'x86_64',
    runtime: 'org.gnome.Platform',
    origin: 'flathub',
    installation: 'user',
    ref: 'app/org.gnome.Boxes/x86_64/stable',
    active: '1',
    latest: '1',
    size: '120 MB',
    permissions: const ['network'],
    categories: const ['System', 'Emulator'],
    keywords: const ['vm'],
  );
}

FlatpakRemoteApp _makeRemoteApp() {
  return FlatpakRemoteApp(
    flatpakAppId: 'org.gimp.GIMP',
    name: 'GIMP',
    summary: 'Create images and edit photographs',
    categories: const ['Graphics', 'Photography'],
    screenshots: const [],
    releases: const [],
    isInstalled: false,
  );
}

void main() {
  group('AppSettings AI / Web Research serialization', () {
    test('defaults to google as first option and restores cleanly from legacy JSON', () {
      final defaults = AppSettings();
      expect(AiSearchProvider.values.first, AiSearchProvider.google);
      expect(defaults.showWebSearch, isTrue);
      expect(defaults.aiSearchProvider, 'google');
      expect(defaults.aiSearchCustomUrl, '');
      expect(defaults.aiSearchPromptTemplate, AppSettings.defaultAiSearchPromptTemplate);

      final custom = AppSettings(
        showWebSearch: false,
        aiSearchProvider: 'custom',
        aiSearchCustomUrl: 'https://duckduckgo.com/?q={prompt}',
        aiSearchPromptTemplate: 'Tell me about {name} ({appId})',
      );
      final restored = AppSettings.fromJson(custom.toJson());
      expect(restored.showWebSearch, isFalse);
      expect(restored.aiSearchProvider, 'custom');
      expect(restored.aiSearchCustomUrl, 'https://duckduckgo.com/?q={prompt}');
      expect(restored.aiSearchPromptTemplate, 'Tell me about {name} ({appId})');

      // Unknown provider falls back to google; missing keys fall back to defaults.
      final fallback = AppSettings.fromJson({'aiSearchProvider': 'unknown_provider'});
      expect(fallback.showWebSearch, isTrue);
      expect(fallback.aiSearchProvider, 'google');
      expect(fallback.aiSearchCustomUrl, '');
      expect(fallback.aiSearchPromptTemplate, AppSettings.defaultAiSearchPromptTemplate);
    });
  });

  group('AppResearchLauncher', () {
    test('renderPrompt expands placeholders in a single pass and falls back when blank', () {
      const target = AppResearchTarget(
        name: 'MyApp',
        appId: 'org.example.MyApp',
        summary: 'Supports {appId} templates\nwith  spacing',
        categories: ['Utility', 'Development'],
      );

      final customRendered = AppResearchLauncher.renderPrompt(
        template: 'App: {name} | ID: {appId} | Desc: {summary} | Cats: {categories}',
        target: target,
      );
      expect(
        customRendered,
        'App: MyApp | ID: org.example.MyApp | Desc: Supports {appId} templates with spacing | Cats: Utility, Development',
      );

      final blankFallback = AppResearchLauncher.renderPrompt(template: '   ', target: target);
      expect(blankFallback, contains('MyApp'));
      expect(blankFallback, contains('org.example.MyApp'));
    });

    test('validateCustomUrl enforces http/https and valid host', () {
      expect(AppResearchLauncher.validateCustomUrl(''), isNotNull);
      expect(AppResearchLauncher.validateCustomUrl('javascript:alert(1)'), isNotNull);
      expect(AppResearchLauncher.validateCustomUrl('file:///etc/passwd'), isNotNull);
      expect(AppResearchLauncher.validateCustomUrl('https://'), isNotNull);
      expect(AppResearchLauncher.validateCustomUrl('https://duckduckgo.com/?q={prompt}'), isNull);
      expect(AppResearchLauncher.validateCustomUrl('http://localhost:8080/search?q={prompt}'), isNull);
      expect(AppResearchLauncher.validateCustomUrl('https://kagi.com/assistant'), isNull);
    });

    test('builds provider URLs and handles copy-and-open providers', () async {
      const target = AppResearchTarget(name: 'GIMP', appId: 'org.gimp.GIMP');
      final openedUris = <Uri>[];
      final copiedTexts = <String>[];

      Future<bool> fakeLauncher(Uri uri) async {
        openedUris.add(uri);
        return true;
      }

      Future<void> fakeClipboard(String text) async {
        copiedTexts.add(text);
      }

      final perplexityResult = await AppResearchLauncher.launchResearch(
        target: target,
        provider: AiSearchProvider.perplexity,
        promptTemplate: 'Review {name} ({appId})',
        urlLauncher: fakeLauncher,
        clipboardWriter: fakeClipboard,
      );
      expect(perplexityResult.launched, isTrue);
      expect(perplexityResult.copiedToClipboard, isFalse);
      expect(openedUris.last.host, 'www.perplexity.ai');
      expect(openedUris.last.queryParameters['q'], 'Review GIMP (org.gimp.GIMP)');

      final googleResult = await AppResearchLauncher.launchResearch(
        target: target,
        provider: AiSearchProvider.google,
        promptTemplate: 'Review {name}',
        urlLauncher: fakeLauncher,
        clipboardWriter: fakeClipboard,
      );
      expect(googleResult.launched, isTrue);
      expect(openedUris.last.host, 'www.google.com');
      expect(openedUris.last.queryParameters['q'], 'Review GIMP');

      final bingResult = await AppResearchLauncher.launchResearch(
        target: target,
        provider: AiSearchProvider.bing,
        promptTemplate: 'Review {name}',
        urlLauncher: fakeLauncher,
        clipboardWriter: fakeClipboard,
      );
      expect(bingResult.launched, isTrue);
      expect(bingResult.copiedToClipboard, isFalse);
      expect(openedUris.last.host, 'www.bing.com');
      expect(openedUris.last.queryParameters['q'], 'Review GIMP');

      // Custom URL with {prompt} substitutes query directly without clipboard copy.
      final customWithPlaceholder = await AppResearchLauncher.launchResearch(
        target: target,
        provider: AiSearchProvider.custom,
        promptTemplate: 'Review {name}',
        customUrlTemplate: 'https://duckduckgo.com/?q={prompt}',
        urlLauncher: fakeLauncher,
        clipboardWriter: fakeClipboard,
      );
      expect(customWithPlaceholder.launched, isTrue);
      expect(customWithPlaceholder.copiedToClipboard, isFalse);
      expect(openedUris.last.host, 'duckduckgo.com');
      expect(openedUris.last.queryParameters['q'], 'Review GIMP');

      // Custom URL without {prompt} copies prompt and opens URL.
      final customNoPlaceholder = await AppResearchLauncher.launchResearch(
        target: target,
        provider: AiSearchProvider.custom,
        promptTemplate: 'Review {name}',
        customUrlTemplate: 'https://example.org/chat',
        urlLauncher: fakeLauncher,
        clipboardWriter: fakeClipboard,
      );
      expect(customNoPlaceholder.launched, isTrue);
      expect(customNoPlaceholder.copiedToClipboard, isTrue);
      expect(openedUris.last.toString(), 'https://example.org/chat');

      // Invalid custom URL fails safely without launching.
      final invalidCountBefore = openedUris.length;
      final invalidResult = await AppResearchLauncher.launchResearch(
        target: target,
        provider: AiSearchProvider.custom,
        promptTemplate: 'Review {name}',
        customUrlTemplate: 'javascript:alert(1)',
        urlLauncher: fakeLauncher,
        clipboardWriter: fakeClipboard,
      );
      expect(invalidResult.launched, isFalse);
      expect(openedUris.length, invalidCountBefore);
      expect(invalidResult.message, isNotNull);
    });
  });

  group('ResearchAppButton and Details Dialog integration', () {
    testWidgets('split button launches default provider and menu supports override, custom URL, and Copy Prompt', (tester) async {
      final settings = AppSettings(
        aiSearchProvider: 'perplexity',
        aiSearchCustomUrl: 'https://duckduckgo.com/?q={prompt}',
        aiSearchPromptTemplate: 'Explain {name} ({appId})',
      );
      final openedUris = <Uri>[];
      final copiedTexts = <String>[];

      await tester.pumpWidget(
        _wrapWithApp(
          Center(
            child: ResearchAppButton(
              target: const AppResearchTarget(name: 'GIMP', appId: 'org.gimp.GIMP'),
              settings: settings,
              urlLauncher: (uri) async {
                openedUris.add(uri);
                return true;
              },
              clipboardWriter: (text) async {
                copiedTexts.add(text);
              },
            ),
          ),
        ),
      );

      expect(find.text('Ask Perplexity'), findsOneWidget);

      // Clicking primary button opens Perplexity directly.
      await tester.tap(find.byKey(ResearchAppButton.primaryButtonKey));
      await tester.pumpAndSettle();
      expect(openedUris.length, 1);
      expect(openedUris.single.host, 'www.perplexity.ai');
      expect(openedUris.single.queryParameters['q'], 'Explain GIMP (org.gimp.GIMP)');

      // Opening menu shows built-in providers, Custom URL (because configured), and Copy Prompt.
      await tester.tap(find.byKey(ResearchAppButton.menuButtonKey));
      await tester.pumpAndSettle();
      expect(find.text('Google Search'), findsOneWidget);
      expect(find.text('Bing Search'), findsOneWidget);
      expect(find.text('Custom URL'), findsOneWidget);
      expect(find.text('Copy Prompt'), findsOneWidget);

      // Selecting Bing Search from the menu launches Bing directly.
      await tester.tap(find.text('Bing Search'));
      await tester.pumpAndSettle();
      expect(openedUris.last.host, 'www.bing.com');
      expect(openedUris.last.queryParameters['q'], 'Explain GIMP (org.gimp.GIMP)');

      // Selecting Copy Prompt copies without launching a browser.
      final launchesBeforeCopy = openedUris.length;
      await tester.tap(find.byKey(ResearchAppButton.menuButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copy Prompt'));
      await tester.pumpAndSettle();
      expect(openedUris.length, launchesBeforeCopy);
      expect(copiedTexts.single, 'Explain GIMP (org.gimp.GIMP)');
      expect(find.text('Prompt copied to clipboard.'), findsOneWidget);
    });

    testWidgets('RemoteAppDetailsDialog and InstalledAppDetailsDialog both render ResearchAppButton', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final openedUris = <Uri>[];
      final settings = AppSettings(aiSearchProvider: 'google', aiSearchPromptTemplate: 'Check {name} {appId}');

      await tester.pumpWidget(
        _wrapWithApp(
          RemoteAppDetailsDialog(
            app: _makeRemoteApp(),
            settings: settings,
            urlLauncher: (uri) async {
              openedUris.add(uri);
              return true;
            },
          ),
        ),
      );

      expect(find.text('Ask Google'), findsOneWidget);
      await tester.tap(find.byKey(ResearchAppButton.primaryButtonKey));
      await tester.pump();
      expect(openedUris.last.queryParameters['q'], 'Check GIMP org.gimp.GIMP');

      await tester.pumpWidget(
        _wrapWithApp(
          InstalledAppDetailsDialog(
            app: _makeInstalledApp(),
            settings: settings,
            urlLauncher: (uri) async {
              openedUris.add(uri);
              return true;
            },
          ),
        ),
      );

      expect(find.text('Ask Google'), findsOneWidget);
      await tester.tap(find.byKey(ResearchAppButton.primaryButtonKey));
      await tester.pump();
      expect(openedUris.last.queryParameters['q'], 'Check Boxes org.gnome.Boxes');

      // When showWebSearch is disabled, both details dialogs hide the ResearchAppButton.
      final hiddenSettings = AppSettings(showWebSearch: false);
      await tester.pumpWidget(_wrapWithApp(RemoteAppDetailsDialog(app: _makeRemoteApp(), settings: hiddenSettings)));
      expect(find.byType(ResearchAppButton), findsNothing);

      await tester.pumpWidget(_wrapWithApp(InstalledAppDetailsDialog(app: _makeInstalledApp(), settings: hiddenSettings)));
      expect(find.byType(ResearchAppButton), findsNothing);
    });
  });

  group('SettingsView AI / Web Research section', () {
    testWidgets('updates provider, validates custom URL, edits/resets prompt, toggles visibility, and syncs on cancel', (tester) async {
      final state = HomeState();
      addTearDown(state.dispose);

      await tester.pumpWidget(
        _wrapWithApp(
          ListenableBuilder(
            listenable: state,
            builder: (context, _) => SettingsView(state: state),
          ),
        ),
      );

      final showToggle = find.byKey(const Key('settings_show_web_search_toggle'));
      final providerDropdown = find.byKey(const Key('settings_ai_search_provider_dropdown'));
      final customUrlField = find.byKey(const Key('settings_ai_search_custom_url_field'));
      final promptField = find.byKey(const Key('settings_ai_search_prompt_template_field'));

      // Disabling Show Web Search disables dependent controls; re-enabling unlocks them.
      await tester.ensureVisible(showToggle);
      await tester.pumpAndSettle();
      await tester.tap(showToggle);
      await tester.pumpAndSettle();
      expect(state.draftSettings.showWebSearch, isFalse);
      expect(tester.widget<AppDropdown<String>>(providerDropdown).enabled, isFalse);
      expect(tester.widget<TextField>(customUrlField).enabled, isFalse);
      expect(tester.widget<TextField>(promptField).enabled, isFalse);

      await tester.tap(showToggle);
      await tester.pumpAndSettle();
      expect(state.draftSettings.showWebSearch, isTrue);
      expect(tester.widget<AppDropdown<String>>(providerDropdown).enabled, isTrue);

      await tester.ensureVisible(providerDropdown);
      await tester.pumpAndSettle();

      // Switch provider to Custom URL -> validation message appears while URL is empty.
      await tester.tap(providerDropdown);
      await tester.pumpAndSettle();
      expect(find.byKey(AppDropdown.popupSurfaceKey), findsOneWidget);
      await tester.tap(find.text('Custom URL').last);
      await tester.pumpAndSettle();
      expect(state.draftSettings.aiSearchProvider, 'custom');
      expect(find.textContaining('Enter a custom http:// or https:// URL'), findsOneWidget);

      // Enter invalid scheme -> scheme validation error shown.
      await tester.ensureVisible(customUrlField);
      await tester.enterText(customUrlField, 'ftp://example.com/?q={prompt}');
      await tester.pump();
      expect(find.textContaining('must start with http:// or https://'), findsOneWidget);

      // Enter valid URL -> validation error clears.
      await tester.enterText(customUrlField, 'https://duckduckgo.com/?q={prompt}');
      await tester.pump();
      expect(state.draftSettings.aiSearchCustomUrl, 'https://duckduckgo.com/?q={prompt}');
      expect(find.textContaining('must start with http:// or https://'), findsNothing);

      // Edit prompt template and reset back to default.
      await tester.ensureVisible(promptField);
      await tester.enterText(promptField, 'Custom prompt for {name}');
      await tester.pump();
      expect(state.draftSettings.aiSearchPromptTemplate, 'Custom prompt for {name}');

      final resetButton = find.byKey(const Key('settings_ai_search_prompt_reset_button'));
      await tester.ensureVisible(resetButton);
      await tester.tap(resetButton);
      await tester.pump();
      expect(state.draftSettings.aiSearchPromptTemplate, AppSettings.defaultAiSearchPromptTemplate);

      // Cancel settings syncs custom URL TextField back to saved empty value.
      state.cancelSettings();
      await tester.pump();
      expect(state.draftSettings.aiSearchProvider, 'google');
      expect(state.draftSettings.aiSearchCustomUrl, '');
      final urlTextFieldWidget = tester.widget<TextField>(customUrlField);
      expect(urlTextFieldWidget.controller?.text, '');
    });
  });
}
