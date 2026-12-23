import 'package:flutter/material.dart';

import '../components/styled_surface.dart';
import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/theme_surface_spec.dart';
import '../../state/home_state.dart';

/// A view that displays the raw application system logs, supporting dedicated
/// `ThemeRegionId.logsPage` surface, border, and text color customization.
class MessageView extends StatelessWidget {
  final HomeState state;
  const MessageView({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final style = AppStyleThemeData.of(context);
    final customColors = Theme.of(context).extension<AppCustomThemeColors>();
    final bool hasCustomLogs = !style.isDefault ||
        (customColors?.regionOverrides.containsKey(ThemeRegionId.logsPage) ?? false);

    if (!hasCustomLogs) {
      if (state.appLogger.logs.isEmpty) {
        return const Center(child: Text('No messages logged.'));
      }
      return Container(
        color: const Color(0xFF1E1E1E),
        padding: const EdgeInsets.all(8.0),
        width: double.infinity,
        child: SingleChildScrollView(
          controller: state.scrollController,
          child: SelectableText(
            state.appLogger.logs.join('\n'),
            style: const TextStyle(color: Color(0xFF7AE190), fontFamily: 'monospace', fontSize: 13),
          ),
        ),
      );
    }

    final logsColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.logsPage);
    final bool hasExplicitLogsOverride = customColors?.regionOverrides.containsKey(ThemeRegionId.logsPage) ?? false;
    final effectiveLogsColors = hasExplicitLogsOverride
        ? logsColors
        : logsColors.copyWith(
            surface1: customColors?.fieldBackground ?? const Color(0xFF1E1E1E),
            text: customColors != null ? customColors.primaryText : const Color(0xFF7AE190),
          );

    return Padding(
      padding: EdgeInsets.all(style.elementMargin.clamp(4.0, 14.0)),
      child: StyledRegionBox(
        key: const Key('logs_page_styled_container'),
        region: ThemeRegionId.logsPage,
        regionColorsOverride: effectiveLogsColors,
        width: double.infinity,
        padding: EdgeInsets.all(style.internalPadding.clamp(6.0, 16.0)),
        showShadow: false,
        showGloss: false,
        child: state.appLogger.logs.isEmpty
            ? Center(
                child: Text(
                  'No messages logged.',
                  style: TextStyle(color: effectiveLogsColors.subText),
                ),
              )
            : SingleChildScrollView(
                controller: state.scrollController,
                child: SelectableText(
                  state.appLogger.logs.join('\n'),
                  style: TextStyle(color: effectiveLogsColors.text, fontFamily: 'monospace', fontSize: 13),
                ),
              ),
      ),
    );
  }
}
