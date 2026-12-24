import 'package:flutter/material.dart';
import '../components/app_scrollbar.dart';
import '../components/styled_surface.dart';
import '../l10n/l10n_helper.dart';
import '../models/app_color_theme.dart';
import '../models/app_style_theme.dart';
import '../models/background_task.dart';
import '../models/theme_surface_spec.dart';
import '../state/home_state.dart';
import '../main.dart'; // Import to access SemanticColors
import 'custom_action_button.dart';

/// A contextual action panel for the process manager that provides controls for the selected background task.
class ProcessesActionPanel extends StatelessWidget {
  final HomeState state;
  const ProcessesActionPanel({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final selectedTaskId = state.selectedTaskId;
    BackgroundTask? selectedTask;
    if (selectedTaskId != null) {
      final allTasks = [if (state.currentTask != null) state.currentTask!, ...state.taskQueue, ...state.completedTasks];
      try {
        selectedTask = allTasks.firstWhere((t) => t.id == selectedTaskId);
      } catch (e) {
        selectedTask = null;
      }
    }

    final bool hasSelection = selectedTask != null;
    final bool isRunning = hasSelection && selectedTask.status == TaskStatus.running;
    final bool isQueued = hasSelection && selectedTask.status == TaskStatus.queued;
    final theme = Theme.of(context);
    final semanticColors = theme.extension<SemanticColors>()!;
    final customColors = theme.extension<AppCustomThemeColors>();
    final style = AppStyleThemeData.of(context);
    final regionColors = AppCustomThemeColors.resolveForContext(context, ThemeRegionId.actionsBar);
    final effectiveRegionColors = (customColors == null && !hasSelection)
        ? regionColors.copyWith(
            surface1: theme.brightness == Brightness.dark ? Colors.grey[800]! : Colors.grey[300]!,
          )
        : regionColors;
    final vPad = style.isDefault ? 8.0 : (style.internalPadding * 0.75).clamp(4.0, 14.0);
    final gap = style.isDefault ? 8.0 : style.elementMargin.clamp(4.0, 14.0);

    return StyledRegionBox(
      region: ThemeRegionId.actionsBar,
      regionColorsOverride: effectiveRegionColors,
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: vPad),
      showShadow: false,
      showGloss: false,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasSelection ? selectedTask.name : l10n.actionNoTaskSelected,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: hasSelection
                        ? (customColors?.actionBarTitleText ?? theme.colorScheme.onSurface)
                        : (customColors?.actionBarSubtitleText ?? theme.colorScheme.onSurfaceVariant),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  hasSelection ? selectedTask.type.name.toUpperCase() : l10n.actionSelectTaskPrompt,
                  style: TextStyle(fontSize: 12, color: customColors?.actionBarSubtitleText ?? theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          CustomActionButton(
            icon: Icons.description_outlined,
            label: l10n.processesShowLog,
            color: semanticColors.infoButton,
            onPressed: hasSelection ? () => _showLogDialog(context, selectedTask!) : null,
          ),
          SizedBox(width: gap),
          CustomActionButton(
            key: const Key('processes_cancel_queued_button'),
            icon: Icons.cancel_outlined,
            label: l10n.processesCancelQueued,
            color: semanticColors.warningButton,
            onPressed: isQueued ? () => state.cancelQueuedTask(selectedTask!.id) : null,
          ),
          SizedBox(width: gap),
          CustomActionButton(
            icon: Icons.delete_outline,
            label: l10n.processesRemoveEntry,
            color: semanticColors.warningButton,
            onPressed: (hasSelection && !isRunning) ? () => state.deleteTask(selectedTask!.id) : null,
          ),
        ],
      ),
    );
  }

  void _showLogDialog(BuildContext context, BackgroundTask task) {
    showDialog(
      context: context,
      builder: (context) => _TaskLogDialog(task: task),
    );
  }
}

/// Dialog displaying the raw log output of a background task with proper controller lifecycle.
class _TaskLogDialog extends StatefulWidget {
  final BackgroundTask task;

  const _TaskLogDialog({required this.task});

  @override
  State<_TaskLogDialog> createState() => _TaskLogDialogState();
}

class _TaskLogDialogState extends State<_TaskLogDialog> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Log for ${widget.task.name}'),
      content: SizedBox(
        width: double.maxFinite,
        height: 400,
        child: widget.task.log.isNotEmpty
            ? AppScrollbar(
                controller: _controller,
                child: SingleChildScrollView(
                  controller: _controller,
                  child: SelectableText(widget.task.log.join('\n'), style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
                ),
              )
            : const Center(child: Text('No log entries.')),
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close'))],
    );
  }
}
