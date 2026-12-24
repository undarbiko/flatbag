import 'package:flutter/material.dart';
import '../l10n/l10n_helper.dart';
import '../models/app_statistics.dart';
import 'app_dropdown.dart';
import 'app_scrollbar.dart';

typedef LocalUsageLoader = Future<LocalUsageSummary> Function();
typedef LocalUsageClearer = Future<void> Function();
typedef SystemJournalScanner = Future<SystemJournalUsageResult> Function({required int lookbackDays});

/// Displays local usage statistics for an installed application:
/// 1. Persistent FlatBag-tracked launch history (loaded immediately).
/// 2. Explicit on-demand systemd user journal scan (`journalctl --user`) triggered only by button click.
class LocalStatisticsTab extends StatefulWidget {
  static const Key clearHistoryButtonKey = Key('local_stats_clear_history_button');
  static const Key lookbackDropdownKey = Key('local_stats_journal_lookback_dropdown');
  static const Key scanJournalButtonKey = Key('local_stats_scan_journal_button');

  final String appId;
  final String appName;
  final LocalUsageLoader loadLocalUsage;
  final LocalUsageClearer clearLocalUsage;
  final SystemJournalScanner scanSystemJournal;

  const LocalStatisticsTab({
    super.key,
    required this.appId,
    required this.appName,
    required this.loadLocalUsage,
    required this.clearLocalUsage,
    required this.scanSystemJournal,
  });

  @override
  State<LocalStatisticsTab> createState() => _LocalStatisticsTabState();
}

class _LocalStatisticsTabState extends State<LocalStatisticsTab> with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();

  bool _isLoadingLocal = true;
  LocalUsageSummary? _localSummary;

  int _lookbackDays = 30;
  bool _isScanningJournal = false;
  SystemJournalUsageResult? _journalResult;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadLocal();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadLocal() async {
    setState(() => _isLoadingLocal = true);
    try {
      final summary = await widget.loadLocalUsage();
      if (!mounted) return;
      setState(() {
        _localSummary = summary;
        _isLoadingLocal = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _localSummary = LocalUsageSummary.fromSessions(const []);
        _isLoadingLocal = false;
      });
    }
  }

  Future<void> _handleClearLocalHistory() async {
    await widget.clearLocalUsage();
    if (!mounted) return;
    await _loadLocal();
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Cleared FlatBag launch history for ${widget.appName}.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _handleScanJournal() async {
    if (_isScanningJournal) return;
    setState(() => _isScanningJournal = true);
    final result = await widget.scanSystemJournal(lookbackDays: _lookbackDays);
    if (!mounted) return;
    setState(() {
      _journalResult = result;
      _isScanningJournal = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AppScrollbar(
      controller: _scrollController,
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Section 1: FlatBag Launch History ---
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10nOf(context).statsLocalTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(
                        'Recorded when launching ${widget.appName} from FlatBag. Single-instance apps may report short handoff durations.',
                        style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if ((_localSummary?.totalLaunches ?? 0) > 0) ...[
                  const SizedBox(width: 8),
                  TextButton.icon(
                    key: LocalStatisticsTab.clearHistoryButtonKey,
                    onPressed: _handleClearLocalHistory,
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: Text(l10nOf(context).statsClearHistory),
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),

            if (_isLoadingLocal)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20.0),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_localSummary == null || _localSummary!.totalLaunches == 0)
              _EmptyStatsCard(
                icon: Icons.history,
                message: 'No launches recorded from FlatBag yet. Double-click or press Execute on ${widget.appName} to start tracking.',
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: _LocalMetricCard(
                      icon: Icons.schedule,
                      label: l10nOf(context).statsLastLaunched,
                      value: AppStatisticsFormatter.formatDateTime(_localSummary!.lastLaunched!),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _LocalMetricCard(
                      icon: Icons.play_circle_outline,
                      label: l10nOf(context).statsLaunches30d,
                      value: AppStatisticsFormatter.formatCount(_localSummary!.launchesLast30Days),
                      footnote: 'Total recorded: ${AppStatisticsFormatter.formatCount(_localSummary!.totalLaunches)}',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _LocalMetricCard(
                      icon: Icons.timer_outlined,
                      label: l10nOf(context).statsTrackedTime,
                      value: _localSummary!.totalDuration.inMilliseconds > 0
                          ? AppStatisticsFormatter.formatDuration(_localSummary!.totalDuration)
                          : 'N/A',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _SessionHistoryCard(
                title: l10nOf(context).statsRecentLaunches,
                sessions: _localSummary!.sessions.take(10).toList(),
              ),
            ],

            const SizedBox(height: 24),
            Divider(height: 1, color: theme.dividerColor),
            const SizedBox(height: 20),

            // --- Section 2: System Journal On-Demand Scan ---
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10nOf(context).statsSystemTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(
                        'Scans the host systemd user journal on demand to include launches from your Start Menu, dock, or terminal. Measures process lifetime (not active focused screen time).',
                        style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppDropdown<int>(
                  key: LocalStatisticsTab.lookbackDropdownKey,
                  width: 150,
                  triggerHeight: 34,
                  fontSize: 13,
                  borderRadius: 6.0,
                  enabled: !_isScanningJournal,
                  triggerBackgroundColor: theme.cardColor,
                  value: _lookbackDays,
                  items: [
                    AppDropdownOption(value: 7, label: l10nOf(context).statsLast7d),
                    AppDropdownOption(value: 30, label: l10nOf(context).statsLast30d),
                    AppDropdownOption(value: 90, label: l10nOf(context).statsLast90d),
                  ],
                  onChanged: (days) => setState(() => _lookbackDays = days),
                ),
                ElevatedButton.icon(
                  key: LocalStatisticsTab.scanJournalButtonKey,
                  onPressed: _isScanningJournal ? null : _handleScanJournal,
                  icon: _isScanningJournal
                      ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.manage_search, size: 18),
                  label: Text(_isScanningJournal ? 'Scanning...' : 'Scan System Journal'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (_journalResult == null && !_isScanningJournal)
              const _EmptyStatsCard(
                icon: Icons.search,
                message: 'System journal scanning is manual to avoid unnecessary disk reads. Click "Scan System Journal" above to query recent launches.',
              )
            else if (_journalResult != null && _journalResult!.error != null)
              _EmptyStatsCard(
                icon: Icons.warning_amber_rounded,
                iconColor: Colors.orange,
                message: 'System journal scan unavailable: ${_journalResult!.error}',
              )
            else if (_journalResult != null && _journalResult!.summary.totalLaunches == 0)
              _EmptyStatsCard(
                icon: Icons.event_note_outlined,
                message: 'No systemd Flatpak scope entries found for ${widget.appName} in the last ${_journalResult!.lookbackDays} days. '
                    'Some distributions clear user journals on reboot or do not launch Flatpaks via systemd scopes.',
              )
            else if (_journalResult != null) ...[
              Row(
                children: [
                  Expanded(
                    child: _LocalMetricCard(
                      icon: Icons.schedule,
                      label: l10nOf(context).statsLastSystemRun,
                      value: AppStatisticsFormatter.formatDateTime(_journalResult!.summary.lastLaunched!),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _LocalMetricCard(
                      icon: Icons.analytics_outlined,
                      label: 'Runs (Last ${_journalResult!.lookbackDays}d)',
                      value: AppStatisticsFormatter.formatCount(_journalResult!.summary.totalLaunches),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _LocalMetricCard(
                      icon: Icons.timer_outlined,
                      label: l10nOf(context).statsTotalWallTime,
                      value: _journalResult!.summary.totalDuration.inMilliseconds > 0
                          ? AppStatisticsFormatter.formatDuration(_journalResult!.summary.totalDuration)
                          : 'N/A',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _SessionHistoryCard(
                title: l10nOf(context).statsRecentSystemSessions,
                sessions: _journalResult!.summary.sessions.take(15).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LocalMetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? footnote;

  const _LocalMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    this.footnote,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: theme.brightness == Brightness.dark ? 0.35 : 0.5),
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: colorScheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SelectableText(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          if (footnote != null) ...[
            const SizedBox(height: 2),
            Text(footnote!, style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }
}

class _EmptyStatsCard extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String message;

  const _EmptyStatsCard({
    required this.icon,
    this.iconColor,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: theme.brightness == Brightness.dark ? 0.2 : 0.3),
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: iconColor ?? colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: TextStyle(fontSize: 12.5, color: colorScheme.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}

class _SessionHistoryCard extends StatelessWidget {
  final String title;
  final List<AppLaunchSession> sessions;

  const _SessionHistoryCard({required this.title, required this.sessions});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hairline = theme.dividerColor.withValues(alpha: 0.45);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
          Divider(height: 1, thickness: 0.5, color: hairline),
          for (int i = 0; i < sessions.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 7.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      AppStatisticsFormatter.formatDateTime(sessions[i].startedAt),
                      style: const TextStyle(fontSize: 12.5, fontFamily: 'monospace'),
                    ),
                  ),
                  if (sessions[i].peakMemory != null) ...[
                    Text(
                      'Peak ${sessions[i].peakMemory}',
                      style: TextStyle(fontSize: 11.5, color: colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Text(
                    sessions[i].effectiveDuration != null
                        ? AppStatisticsFormatter.formatDuration(sessions[i].effectiveDuration!)
                        : 'In progress / handoff',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: colorScheme.onSurface),
                  ),
                ],
              ),
            ),
            if (i < sessions.length - 1) Divider(height: 1, thickness: 0.5, color: hairline),
          ],
        ],
      ),
    );
  }
}
