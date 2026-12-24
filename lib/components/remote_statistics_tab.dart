import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../l10n/l10n_helper.dart';
import '../models/app_statistics.dart';
import 'app_scrollbar.dart';

typedef RemoteStatsLoader = Future<FlathubAppStats?> Function({bool forceRefresh});

/// Displays Flathub download/installation statistics for a remote application.
/// Loaded lazily only when the user switches to the Statistics tab.
class RemoteStatisticsTab extends StatefulWidget {
  static const Key refreshButtonKey = Key('remote_stats_refresh_button');
  static const Key retryButtonKey = Key('remote_stats_retry_button');

  final String appId;
  final String appName;
  final RemoteStatsLoader loadStatistics;

  const RemoteStatisticsTab({
    super.key,
    required this.appId,
    required this.appName,
    required this.loadStatistics,
  });

  @override
  State<RemoteStatisticsTab> createState() => _RemoteStatisticsTabState();
}

class _RemoteStatisticsTabState extends State<RemoteStatisticsTab> with AutomaticKeepAliveClientMixin {
  final ScrollController _scrollController = ScrollController();

  bool _isLoading = true;
  String? _error;
  FlathubAppStats? _stats;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetch({bool forceRefresh = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final result = await widget.loadStatistics(forceRefresh: forceRefresh);
      if (!mounted) return;
      setState(() {
        _stats = result;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(l10nOf(context).statsRemoteLoading),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off, size: 42, color: Colors.orange),
              const SizedBox(height: 12),
              Text(l10nOf(context).statsRemoteError, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                key: RemoteStatisticsTab.retryButtonKey,
                onPressed: () => _fetch(forceRefresh: true),
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(l10nOf(context).btnRetry),
              ),
            ],
          ),
        ),
      );
    }

    final stats = _stats;
    if (stats == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.bar_chart_outlined, size: 42, color: Colors.grey),
              const SizedBox(height: 12),
              Text(l10nOf(context).statsRemoteEmpty, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    final recentDays = stats.dailyInstalls.length > 30
        ? stats.dailyInstalls.sublist(stats.dailyInstalls.length - 30)
        : stats.dailyInstalls;

    return AppScrollbar(
      controller: _scrollController,
      child: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10nOf(context).statsRemoteTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    Text(
                      'Cumulative installs and updates reported by flathub.org',
                      style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
                IconButton(
                  key: RemoteStatisticsTab.refreshButtonKey,
                  icon: const Icon(Icons.refresh, size: 20),
                  tooltip: 'Refresh statistics',
                  onPressed: () => _fetch(forceRefresh: true),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // --- Summary Metric Cards ---
            Row(
              children: [
                Expanded(
                  child: _StatMetricCard(
                    icon: Icons.download_outlined,
                    label: l10nOf(context).statsTotalInstalls,
                    value: AppStatisticsFormatter.formatCount(stats.installsTotal),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatMetricCard(
                    icon: Icons.calendar_month_outlined,
                    label: l10nOf(context).statsLast30d,
                    value: AppStatisticsFormatter.formatCount(stats.installsLastMonth),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatMetricCard(
                    icon: Icons.trending_up,
                    label: l10nOf(context).statsLast7d,
                    value: AppStatisticsFormatter.formatCount(stats.installsLast7Days),
                  ),
                ),
              ],
            ),

            if (recentDays.isNotEmpty) ...[
              const SizedBox(height: 24),
              _DailyInstallsChartCard(days: recentDays),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatMetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatMetricCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14.0),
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
              Icon(icon, size: 16, color: colorScheme.primary),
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
          const SizedBox(height: 8),
          SelectableText(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _DailyInstallsChartCard extends StatelessWidget {
  final List<DailyInstallStat> days;

  const _DailyInstallsChartCard({required this.days});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    int maxInstalls = 0;
    DailyInstallStat peak = days.first;
    for (final d in days) {
      if (d.installs > maxInstalls) {
        maxInstalls = d.installs;
        peak = d;
      }
    }
    final safeMax = math.max(1, maxInstalls);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14.0),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: theme.brightness == Brightness.dark ? 0.25 : 0.35),
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Daily Installs (Last ${days.length} ${days.length == 1 ? 'Day' : 'Days'})',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              Text(
                'Peak: ${AppStatisticsFormatter.formatCount(peak.installs)} on ${peak.date}',
                style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final day in days)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                      child: Tooltip(
                        message: '${day.date}: ${AppStatisticsFormatter.formatCount(day.installs)} installs',
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: (day.installs / safeMax).clamp(0.04, 1.0),
                            widthFactor: 1.0,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: colorScheme.primary.withValues(alpha: 0.8),
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(3.0)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(days.first.date, style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant)),
              Text(days.last.date, style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant)),
            ],
          ),
        ],
      ),
    );
  }
}
