import 'package:flutter/material.dart';
import '../main.dart';
import '../models/app_color_theme.dart';
import '../models/app_settings.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';
import '../utils/app_research_launcher.dart';
import 'styled_surface.dart';

/// Split action button that opens an external AI/web search query for an app in one click,
/// with a dropdown menu to pick another provider on the fly or copy the rendered prompt.
class ResearchAppButton extends StatelessWidget {
  static const Key primaryButtonKey = Key('research_app_primary_button');
  static const Key menuButtonKey = Key('research_app_menu_button');

  final AppResearchTarget target;
  final AppSettings settings;
  final ExternalUrlLauncher? urlLauncher;
  final PromptClipboardWriter? clipboardWriter;

  const ResearchAppButton({
    super.key,
    required this.target,
    required this.settings,
    this.urlLauncher,
    this.clipboardWriter,
  });

  @override
  Widget build(BuildContext context) {
    final defaultProvider = AiSearchProvider.fromId(settings.aiSearchProvider);
    final theme = Theme.of(context);
    final semanticColors = theme.extension<SemanticColors>();
    final customColors = theme.extension<AppCustomThemeColors>();
    final style = AppStyleThemeData.of(context);
    final bool useCustomRegion = !style.isDefault ||
        (customColors?.regionOverrides.containsKey(ThemeRegionId.askWebButton) ?? false);
    final askSpec = style.resolveRegion(ThemeRegionId.askWebButton);
    final askColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.askWebButton);

    final Color backgroundColor = useCustomRegion
        ? askColors.surface1
        : (semanticColors?.infoButton ?? theme.colorScheme.secondaryContainer);
    final Color foregroundColor = useCustomRegion ? askColors.text : Colors.black;
    final bool includeCustomOption =
        settings.aiSearchCustomUrl.trim().isNotEmpty || defaultProvider == AiSearchProvider.custom;

    final innerRow = IntrinsicHeight(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Tooltip(
            message: 'Research ${target.name} with ${defaultProvider.displayName}',
            child: InkWell(
              key: primaryButtonKey,
              onTap: () => _handleLaunch(context, defaultProvider),
              child: Padding(
                padding: const EdgeInsets.only(left: 14.0, right: 10.0, top: 8.0, bottom: 8.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.travel_explore, size: 18, color: foregroundColor),
                    const SizedBox(width: 8),
                    Text(
                      defaultProvider.buttonLabel,
                      style: TextStyle(fontWeight: FontWeight.w500, color: foregroundColor),
                    ),
                  ],
                ),
              ),
            ),
          ),
          VerticalDivider(width: 1, thickness: 1, color: foregroundColor.withValues(alpha: 0.25)),
          PopupMenuButton<String>(
            key: menuButtonKey,
            tooltip: 'Choose research provider or copy prompt',
            offset: const Offset(0, -8),
            position: PopupMenuPosition.over,
            constraints: const BoxConstraints(minWidth: 220, maxWidth: 340),
            onSelected: (value) {
              if (value == '_copy_prompt') {
                _handleCopyPrompt(context);
              } else {
                _handleLaunch(context, AiSearchProvider.fromId(value));
              }
            },
            itemBuilder: (context) => [
              for (final provider in AiSearchProvider.values)
                if (provider != AiSearchProvider.custom || includeCustomOption)
                  PopupMenuItem<String>(
                    value: provider.id,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 20,
                          child: provider == defaultProvider
                              ? Icon(Icons.check, size: 16, color: theme.colorScheme.primary)
                              : null,
                        ),
                        const SizedBox(width: 6),
                        Flexible(child: Text(provider.displayName, overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                  ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: '_copy_prompt',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(width: 20, child: Icon(Icons.copy, size: 16)),
                    SizedBox(width: 6),
                    Flexible(child: Text('Copy Prompt', overflow: TextOverflow.ellipsis)),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
              child: Icon(Icons.arrow_drop_down, size: 20, color: foregroundColor),
            ),
          ),
        ],
      ),
    );

    if (!useCustomRegion) {
      return Material(
        color: backgroundColor,
        elevation: 3.0,
        shadowColor: Colors.black,
        shape: const StadiumBorder(side: BorderSide(color: Colors.black45, width: 1.0)),
        clipBehavior: Clip.antiAlias,
        child: innerRow,
      );
    }

    return StyledSurface(
      styleOverride: style,
      customColorsOverride: customColors,
      regionStyle: askSpec,
      regionColors: askColors,
      color: backgroundColor,
      radius: askSpec.border.cornerRadius,
      allowPill: true,
      shadowScale: 0.75,
      child: Material(type: MaterialType.transparency, child: innerRow),
    );
  }

  Future<void> _handleLaunch(BuildContext context, AiSearchProvider provider) async {
    final result = await AppResearchLauncher.launchResearch(
      target: target,
      provider: provider,
      promptTemplate: settings.aiSearchPromptTemplate,
      customUrlTemplate: settings.aiSearchCustomUrl,
      urlLauncher: urlLauncher,
      clipboardWriter: clipboardWriter,
    );
    if (!context.mounted || result.message == null) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(result.message!), behavior: SnackBarBehavior.floating));
  }

  Future<void> _handleCopyPrompt(BuildContext context) async {
    final result = await AppResearchLauncher.copyPrompt(
      target: target,
      promptTemplate: settings.aiSearchPromptTemplate,
      clipboardWriter: clipboardWriter,
    );
    if (!context.mounted || result.message == null) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(result.message!), behavior: SnackBarBehavior.floating));
  }
}
