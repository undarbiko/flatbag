import 'package:flutter/material.dart';
import '../main.dart';
import '../models/app_settings.dart';
import '../utils/app_research_launcher.dart';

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
    final semanticColors = Theme.of(context).extension<SemanticColors>();
    final Color backgroundColor = semanticColors?.infoButton ?? Theme.of(context).colorScheme.secondaryContainer;
    const Color foregroundColor = Colors.black;
    final bool includeCustomOption =
        settings.aiSearchCustomUrl.trim().isNotEmpty || defaultProvider == AiSearchProvider.custom;

    return Material(
      color: backgroundColor,
      elevation: 3.0,
      shadowColor: Colors.black,
      shape: const StadiumBorder(side: BorderSide(color: Colors.black45, width: 1.0)),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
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
                      const Icon(Icons.travel_explore, size: 18, color: foregroundColor),
                      const SizedBox(width: 8),
                      Text(
                        defaultProvider.buttonLabel,
                        style: const TextStyle(fontWeight: FontWeight.w500, color: foregroundColor),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const VerticalDivider(width: 1, thickness: 1, color: Colors.black26),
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
                                ? Icon(Icons.check, size: 16, color: Theme.of(context).colorScheme.primary)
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
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
                child: Icon(Icons.arrow_drop_down, size: 20, color: foregroundColor),
              ),
            ),
          ],
        ),
      ),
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
