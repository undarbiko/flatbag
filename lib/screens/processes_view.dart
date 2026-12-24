import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../components/app_scrollbar.dart';
import '../components/styled_surface.dart';
import '../l10n/l10n_helper.dart';
import '../models/background_task.dart';
import '../models/theme_surface_spec.dart';
import '../state/home_state.dart';

/// The main view responsible for displaying queued, running, and completed background tasks.
class ProcessesView extends StatelessWidget {
  final HomeState state;
  const ProcessesView({super.key, required this.state});

  BackgroundTask? _findSelectedTask() {
    final id = state.selectedTaskId;
    if (id == null) return null;
    if (state.currentTask?.id == id) return state.currentTask;
    for (final t in state.taskQueue) {
      if (t.id == id) return t;
    }
    for (final t in state.completedTasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final runningTask = state.currentTask;
    final queuedTasks = state.taskQueue;
    final completedTasks = state.completedTasks;
    final selectedTask = _findSelectedTask();

    final listView = ListView(
      controller: state.scrollController,
      padding: const EdgeInsets.all(16),
      children: [
        if (runningTask == null && queuedTasks.isEmpty && completedTasks.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Text(l10n.processesEmptySession, style: const TextStyle(color: Colors.grey)),
            ),
          ),

        // --- Completed Tasks ---
        if (completedTasks.isNotEmpty) ...[
          Text(l10n.processesCompleted, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          ...completedTasks.map((task) => _TaskCard(task: task, isSelected: state.selectedTaskId == task.id, onTap: () => state.selectTask(task.id))),
          const Divider(height: 32),
        ],

        // --- Running Task ---
        if (runningTask != null) ...[
          Text(l10n.processesRunning, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          _TaskCard(
            task: runningTask,
            isRunning: true,
            isSelected: state.selectedTaskId == runningTask.id,
            onTap: () => state.selectTask(runningTask.id),
          ),
          const Divider(height: 32),
        ],

        // --- Queued Tasks ---
        if (queuedTasks.isNotEmpty) ...[
          Text('${l10n.processesQueued} (${queuedTasks.length})', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          ...queuedTasks.map((task) => _TaskCard(task: task, isSelected: state.selectedTaskId == task.id, onTap: () => state.selectTask(task.id))),
        ],
      ],
    );

    if (selectedTask == null) return listView;

    return Column(
      children: [
        Expanded(child: listView),
        _TaskOutputDrawer(
          key: const Key('processes_log_drawer'),
          task: selectedTask,
          onClose: () => state.selectTask(null),
          onCancelQueued: selectedTask.status == TaskStatus.queued
              ? () => state.cancelQueuedTask(selectedTask.id)
              : null,
        ),
      ],
    );
  }
}

/// Inline collapsible output drawer shown below the task list when a task is selected.
class _TaskOutputDrawer extends StatefulWidget {
  final BackgroundTask task;
  final VoidCallback onClose;
  final VoidCallback? onCancelQueued;

  const _TaskOutputDrawer({
    super.key,
    required this.task,
    required this.onClose,
    this.onCancelQueued,
  });

  @override
  State<_TaskOutputDrawer> createState() => _TaskOutputDrawerState();
}

class _TaskOutputDrawerState extends State<_TaskOutputDrawer> {
  final ScrollController _logController = ScrollController();

  @override
  void dispose() {
    _logController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final task = widget.task;
    return Container(
      height: 190,
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border(top: BorderSide(color: theme.dividerColor, width: 1.0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: theme.dividerColor.withValues(alpha: 0.6), width: 1.0)),
            ),
            child: Row(
              children: [
                const Icon(Icons.terminal, size: 15),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Output: ${task.name} (${task.status.name})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
                if (widget.onCancelQueued != null)
                  TextButton.icon(
                    onPressed: widget.onCancelQueued,
                    icon: const Icon(Icons.cancel_outlined, size: 15),
                    label: const Text('Cancel Task', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: theme.colorScheme.error,
                    ),
                  ),
                IconButton(
                  tooltip: 'Copy output',
                  icon: const Icon(Icons.copy, size: 15),
                  visualDensity: VisualDensity.compact,
                  onPressed: task.log.isNotEmpty
                      ? () => Clipboard.setData(ClipboardData(text: task.log.join('\n')))
                      : null,
                ),
                IconButton(
                  tooltip: 'Close output drawer',
                  icon: const Icon(Icons.close, size: 16),
                  visualDensity: VisualDensity.compact,
                  onPressed: widget.onClose,
                ),
              ],
            ),
          ),
          Expanded(
            child: task.log.isNotEmpty
                ? AppScrollbar(
                    controller: _logController,
                    child: SingleChildScrollView(
                      controller: _logController,
                      padding: const EdgeInsets.all(10),
                      child: SelectableText(
                        task.log.join('\n'),
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
                      ),
                    ),
                  )
                : Center(
                    child: Text(
                      task.status == TaskStatus.queued
                          ? 'Task is queued and waiting to start.'
                          : 'No command output captured.',
                      style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// A visual card representing a single background task and its current status.
class _TaskCard extends StatelessWidget {
  final BackgroundTask task;
  final bool isRunning;
  final bool isSelected;
  final VoidCallback onTap;

  const _TaskCard({required this.task, this.isRunning = false, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    IconData statusIcon;
    Color statusColor;
    String statusText;

    switch (task.status) {
      case TaskStatus.running:
        statusIcon = Icons.sync;
        statusColor = Colors.blue;
        statusText = 'In Progress';
        break;
      case TaskStatus.queued:
        statusIcon = Icons.hourglass_empty;
        statusColor = Colors.grey;
        statusText = 'Queued';
        break;
      case TaskStatus.success:
        statusIcon = Icons.check_circle;
        statusColor = Colors.green;
        statusText = 'Succeeded';
        break;
      case TaskStatus.failed:
        statusIcon = Icons.error;
        statusColor = Colors.red;
        statusText = 'Failed';
        break;
      case TaskStatus.canceled:
        statusIcon = Icons.cancel;
        statusColor = Colors.orange;
        statusText = 'Canceled';
        break;
    }

    final itemSpec = ViewItemVisualSpec.resolve(
      context,
      region: isSelected ? ThemeRegionId.listItemSelected : ThemeRegionId.listItem,
      isSelected: isSelected,
    );
    final Color titleColor = itemSpec.titleColor;
    final Color badgeColor = itemSpec.metaColor;
    final Color effectiveStatusColor = isSelected && itemSpec.useStyledSurface ? titleColor : statusColor;

    final tile = ListTile(
      dense: true,
      onTap: onTap,
      leading: Icon(statusIcon, color: effectiveStatusColor, size: 20),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: badgeColor.withValues(alpha: 0.35)),
            ),
            child: Text(
              task.type.name.toUpperCase(),
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: titleColor),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              task.name,
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: titleColor),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isRunning) ...[
            SizedBox(width: 50, child: LinearProgressIndicator(value: task.progress, minHeight: 4)),
            const SizedBox(width: 12),
          ],
          Text(
            statusText,
            style: TextStyle(color: effectiveStatusColor, fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );

    if (!itemSpec.useStyledSurface) {
      return Card(
        margin: const EdgeInsets.only(bottom: 8),
        clipBehavior: Clip.antiAlias,
        elevation: isSelected ? 4 : 1,
        shape: isSelected
            ? RoundedRectangleBorder(
                side: BorderSide(color: Theme.of(context).colorScheme.primary, width: 1.5),
                borderRadius: BorderRadius.circular(8),
              )
            : RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: tile,
      );
    }

    return StyledSurface(
      regionStyle: itemSpec.regionStyle,
      regionColors: itemSpec.regionColors,
      color: itemSpec.regionColors.surface1,
      radius: itemSpec.regionStyle.border.cornerRadius,
      margin: EdgeInsets.only(bottom: itemSpec.style.elementMargin.clamp(4.0, 12.0)),
      shadowScale: isSelected ? 1.1 : 0.7,
      glossScale: 0.45,
      child: Material(type: MaterialType.transparency, child: tile),
    );
  }
}
