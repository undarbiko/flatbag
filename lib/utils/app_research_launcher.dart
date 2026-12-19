import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/app_settings.dart';

/// Supported browser-based AI and web research providers.
enum AiSearchProvider {
  google(id: 'google', displayName: 'Google Search', shortLabel: 'Google', buttonLabel: 'Ask Google'),
  bing(id: 'bing', displayName: 'Bing Search', shortLabel: 'Bing', buttonLabel: 'Ask Bing'),
  perplexity(id: 'perplexity', displayName: 'Perplexity', shortLabel: 'Perplexity', buttonLabel: 'Ask Perplexity'),
  chatgpt(id: 'chatgpt', displayName: 'ChatGPT', shortLabel: 'ChatGPT', buttonLabel: 'Ask ChatGPT'),
  claude(id: 'claude', displayName: 'Claude', shortLabel: 'Claude', buttonLabel: 'Ask Claude'),
  custom(id: 'custom', displayName: 'Custom URL', shortLabel: 'Custom URL', buttonLabel: 'Ask Custom');

  final String id;
  final String displayName;
  final String shortLabel;
  final String buttonLabel;

  const AiSearchProvider({
    required this.id,
    required this.displayName,
    required this.shortLabel,
    required this.buttonLabel,
  });

  static AiSearchProvider fromId(String? id) {
    for (final provider in values) {
      if (provider.id == id) return provider;
    }
    return AiSearchProvider.google;
  }
}

/// Application metadata substituted into research prompt templates.
class AppResearchTarget {
  final String name;
  final String appId;
  final String summary;
  final List<String> categories;

  const AppResearchTarget({
    required this.name,
    required this.appId,
    this.summary = '',
    this.categories = const [],
  });
}

/// Outcome of launching or copying an application research query.
class AppResearchResult {
  final bool launched;
  final bool copiedToClipboard;
  final String prompt;
  final Uri? uri;
  final String? message;

  const AppResearchResult({
    required this.launched,
    required this.copiedToClipboard,
    required this.prompt,
    this.uri,
    this.message,
  });
}

typedef ExternalUrlLauncher = Future<bool> Function(Uri uri);
typedef PromptClipboardWriter = Future<void> Function(String text);

/// Renders research prompt templates, validates provider URLs, and launches queries in the user's browser.
class AppResearchLauncher {
  static final RegExp _placeholderPattern = RegExp(r'\{(name|appId|summary|categories)\}');

  /// Renders [template] using metadata from [target] in a single pass and normalizes whitespace.
  /// Falls back to [AppSettings.defaultAiSearchPromptTemplate] if [template] is blank.
  static String renderPrompt({
    required String template,
    required AppResearchTarget target,
  }) {
    final effectiveTemplate = template.trim().isEmpty ? AppSettings.defaultAiSearchPromptTemplate : template;
    final cleanSummary = target.summary.replaceAll(RegExp(r'\s+'), ' ').trim();
    final cleanCategories = target.categories
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .join(', ');

    final expanded = effectiveTemplate.replaceAllMapped(_placeholderPattern, (match) {
      switch (match.group(1)) {
        case 'name':
          return target.name.trim();
        case 'appId':
          return target.appId.trim();
        case 'summary':
          return cleanSummary;
        case 'categories':
          return cleanCategories;
        default:
          return match.group(0)!;
      }
    });

    return expanded.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Validates a user-configured custom provider URL template.
  /// Returns null when valid, or a descriptive error message when invalid.
  static String? validateCustomUrl(String customUrlTemplate) {
    final trimmed = customUrlTemplate.trim();
    if (trimmed.isEmpty) {
      return 'Enter a custom http:// or https:// URL (use {prompt} where the query should be inserted).';
    }
    final probe = trimmed.replaceAll('{prompt}', 'sample');
    final uri = Uri.tryParse(probe);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https') || uri.host.isEmpty) {
      return 'Custom URL must start with http:// or https:// and include a valid host.';
    }
    return null;
  }

  /// Returns whether [provider] requires copying the prompt to the clipboard before opening the URL.
  static bool requiresClipboardCopy(AiSearchProvider provider, {String customUrlTemplate = ''}) {
    return provider == AiSearchProvider.custom && !customUrlTemplate.contains('{prompt}');
  }

  /// Builds the target browser [Uri] for [provider] and [prompt], or returns null for an invalid custom URL.
  static Uri? buildProviderUri({
    required AiSearchProvider provider,
    required String prompt,
    String customUrlTemplate = '',
  }) {
    final encodedPrompt = Uri.encodeQueryComponent(prompt);
    switch (provider) {
      case AiSearchProvider.google:
        return Uri.parse('https://www.google.com/search?q=$encodedPrompt');
      case AiSearchProvider.bing:
        return Uri.parse('https://www.bing.com/search?q=$encodedPrompt');
      case AiSearchProvider.perplexity:
        return Uri.parse('https://www.perplexity.ai/search?q=$encodedPrompt');
      case AiSearchProvider.chatgpt:
        return Uri.parse('https://chatgpt.com/?q=$encodedPrompt');
      case AiSearchProvider.claude:
        return Uri.parse('https://claude.ai/new?q=$encodedPrompt');
      case AiSearchProvider.custom:
        if (validateCustomUrl(customUrlTemplate) != null) return null;
        final trimmed = customUrlTemplate.trim();
        final resolved = trimmed.contains('{prompt}') ? trimmed.replaceAll('{prompt}', encodedPrompt) : trimmed;
        return Uri.tryParse(resolved);
    }
  }

  /// Copies the rendered prompt for [target] to the clipboard without opening a browser.
  static Future<AppResearchResult> copyPrompt({
    required AppResearchTarget target,
    required String promptTemplate,
    PromptClipboardWriter? clipboardWriter,
  }) async {
    final prompt = renderPrompt(template: promptTemplate, target: target);
    final writeClipboard = clipboardWriter ?? _defaultClipboardWriter;
    await writeClipboard(prompt);
    return AppResearchResult(
      launched: false,
      copiedToClipboard: true,
      prompt: prompt,
      message: 'Prompt copied to clipboard.',
    );
  }

  /// Launches an external browser research query for [target] using [provider].
  /// Flow:
  /// 1. Render the prompt template with app metadata.
  /// 2. Validate and construct the provider URL (returning early on invalid custom URLs).
  /// 3. Copy the prompt to the clipboard when the provider does not support URL query pre-fill.
  /// 4. Open the URL via the system browser and report status for UI feedback.
  static Future<AppResearchResult> launchResearch({
    required AppResearchTarget target,
    required AiSearchProvider provider,
    required String promptTemplate,
    String customUrlTemplate = '',
    ExternalUrlLauncher? urlLauncher,
    PromptClipboardWriter? clipboardWriter,
  }) async {
    final prompt = renderPrompt(template: promptTemplate, target: target);
    final uri = buildProviderUri(
      provider: provider,
      prompt: prompt,
      customUrlTemplate: customUrlTemplate,
    );

    if (uri == null) {
      return AppResearchResult(
        launched: false,
        copiedToClipboard: false,
        prompt: prompt,
        message: validateCustomUrl(customUrlTemplate) ?? 'Invalid custom URL.',
      );
    }

    final needsCopy = requiresClipboardCopy(provider, customUrlTemplate: customUrlTemplate);
    if (needsCopy) {
      final writeClipboard = clipboardWriter ?? _defaultClipboardWriter;
      await writeClipboard(prompt);
    }

    final openUrl = urlLauncher ?? _defaultUrlLauncher;
    bool launched = false;
    try {
      launched = await openUrl(uri);
    } catch (_) {
      launched = false;
    }

    String? message;
    if (launched && needsCopy) {
      message = 'Prompt copied to clipboard. Paste it into ${provider.shortLabel}.';
    } else if (!launched && needsCopy) {
      message = 'Could not open browser, but the prompt was copied to clipboard.';
    } else if (!launched) {
      message = 'Could not open browser for ${provider.shortLabel}.';
    }

    return AppResearchResult(
      launched: launched,
      copiedToClipboard: needsCopy,
      prompt: prompt,
      uri: uri,
      message: message,
    );
  }

  static Future<bool> _defaultUrlLauncher(Uri uri) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<void> _defaultClipboardWriter(String text) {
    return Clipboard.setData(ClipboardData(text: text));
  }
}
