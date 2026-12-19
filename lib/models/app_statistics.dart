import 'dart:convert';

/// Remote download and installation statistics fetched from Flathub API v2 (`/api/v2/stats/{app_id}`).
class FlathubAppStats {
  final String appId;
  final int installsTotal;
  final int installsLastMonth;
  final int installsLast7Days;

  /// Daily install counts keyed by `YYYY-MM-DD`, sorted chronologically ascending.
  final List<DailyInstallStat> dailyInstalls;

  const FlathubAppStats({
    required this.appId,
    required this.installsTotal,
    required this.installsLastMonth,
    required this.installsLast7Days,
    required this.dailyInstalls,
  });

  factory FlathubAppStats.fromJson(String appId, Map<String, dynamic> json) {
    final total = (json['installs_total'] as num?)?.toInt() ?? 0;
    final lastMonth = (json['installs_last_month'] as num?)?.toInt() ?? 0;
    final last7Days = (json['installs_last_7_days'] as num?)?.toInt() ?? 0;

    final daily = <DailyInstallStat>[];
    final rawPerDay = json['installs_per_day'];
    if (rawPerDay is Map) {
      final entries = <DailyInstallStat>[];
      for (final entry in rawPerDay.entries) {
        final dateKey = entry.key.toString().trim();
        final count = (entry.value as num?)?.toInt();
        if (dateKey.isNotEmpty && count != null && count >= 0) {
          entries.add(DailyInstallStat(date: dateKey, installs: count));
        }
      }
      entries.sort((a, b) => a.date.compareTo(b.date));
      daily.addAll(entries);
    }

    return FlathubAppStats(
      appId: json['id']?.toString().trim().isNotEmpty == true ? json['id'].toString().trim() : appId,
      installsTotal: total,
      installsLastMonth: lastMonth,
      installsLast7Days: last7Days,
      dailyInstalls: List.unmodifiable(daily),
    );
  }
}

/// A single day's Flathub install count.
class DailyInstallStat {
  final String date;
  final int installs;

  const DailyInstallStat({required this.date, required this.installs});
}

/// A single application launch session recorded by FlatBag or parsed from the systemd user journal.
class AppLaunchSession {
  final DateTime startedAt;
  final DateTime? endedAt;
  final Duration? duration;
  final String? peakMemory;

  const AppLaunchSession({
    required this.startedAt,
    this.endedAt,
    this.duration,
    this.peakMemory,
  });

  Duration? get effectiveDuration {
    if (duration != null) return duration;
    if (endedAt != null && !endedAt!.isBefore(startedAt)) {
      return endedAt!.difference(startedAt);
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'startedAt': startedAt.toUtc().toIso8601String(),
    if (endedAt != null) 'endedAt': endedAt!.toUtc().toIso8601String(),
    if (effectiveDuration != null) 'durationMs': effectiveDuration!.inMilliseconds,
  };

  factory AppLaunchSession.fromJson(Map<String, dynamic> json) {
    final started = DateTime.parse(json['startedAt'].toString()).toLocal();
    final endedRaw = json['endedAt']?.toString();
    final ended = endedRaw != null && endedRaw.isNotEmpty ? DateTime.tryParse(endedRaw)?.toLocal() : null;
    final durationMs = (json['durationMs'] as num?)?.toInt();
    return AppLaunchSession(
      startedAt: started,
      endedAt: ended,
      duration: durationMs != null && durationMs >= 0 ? Duration(milliseconds: durationMs) : null,
    );
  }
}

/// Aggregated launch summary computed from a list of [AppLaunchSession] records.
class LocalUsageSummary {
  final List<AppLaunchSession> sessions;
  final DateTime? lastLaunched;
  final int totalLaunches;
  final int launchesLast30Days;
  final Duration totalDuration;

  const LocalUsageSummary({
    required this.sessions,
    required this.lastLaunched,
    required this.totalLaunches,
    required this.launchesLast30Days,
    required this.totalDuration,
  });

  factory LocalUsageSummary.fromSessions(List<AppLaunchSession> rawSessions, {DateTime? now}) {
    final sorted = List<AppLaunchSession>.from(rawSessions)
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final referenceNow = now ?? DateTime.now();
    final cutoff30Days = referenceNow.subtract(const Duration(days: 30));

    int last30 = 0;
    int totalMs = 0;
    for (final session in sorted) {
      if (!session.startedAt.isBefore(cutoff30Days)) {
        last30++;
      }
      final dur = session.effectiveDuration;
      if (dur != null && dur.inMilliseconds > 0) {
        totalMs += dur.inMilliseconds;
      }
    }

    return LocalUsageSummary(
      sessions: List.unmodifiable(sorted),
      lastLaunched: sorted.isNotEmpty ? sorted.first.startedAt : null,
      totalLaunches: sorted.length,
      launchesLast30Days: last30,
      totalDuration: Duration(milliseconds: totalMs),
    );
  }
}

/// Result of an explicit on-demand `journalctl --user` scan for a Flatpak application.
class SystemJournalUsageResult {
  final int lookbackDays;
  final LocalUsageSummary summary;
  final String? error;

  const SystemJournalUsageResult({
    required this.lookbackDays,
    required this.summary,
    this.error,
  });
}

/// Utilities for formatting statistics and parsing systemd user journal Flatpak scope entries.
class AppStatisticsFormatter {
  /// Formats an integer with comma thousands separators (e.g. `1234567` -> `1,234,567`).
  static String formatCount(int value) {
    final negative = value < 0;
    final digits = value.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }
    return negative ? '-${buffer.toString()}' : buffer.toString();
  }

  /// Formats a [Duration] into a concise human-readable label (e.g. `2h 14m`, `5m 12s`, `18s`).
  static String formatDuration(Duration duration) {
    if (duration.inSeconds < 1) {
      return '< 1s';
    }
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    if (hours > 0) {
      return minutes > 0 ? '${hours}h ${minutes}m' : '${hours}h';
    }
    if (minutes > 0) {
      return seconds > 0 ? '${minutes}m ${seconds}s' : '${minutes}m';
    }
    return '${seconds}s';
  }

  /// Formats a local [DateTime] as `YYYY-MM-DD HH:MM`.
  static String formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  /// Escapes a Flatpak [appId] into a regex fragment matching systemd's `app-flatpak-<escaped>-<id>.scope`
  /// unit name (systemd escapes `-` inside unit name components as `\x2d`).
  static String buildSystemdScopeRegex(String appId) {
    final buffer = StringBuffer('app-flatpak-');
    for (final codeUnit in appId.trim().codeUnits) {
      final ch = String.fromCharCode(codeUnit);
      if (ch == '-') {
        buffer.write(r'\\x2d');
      } else if (ch == '.') {
        buffer.write(r'\.');
      } else if (RegExp(r'[A-Za-z0-9_]').hasMatch(ch)) {
        buffer.write(ch);
      } else {
        final hex = codeUnit.toRadixString(16).padLeft(2, '0');
        buffer.write('\\\\x$hex');
      }
    }
    buffer.write(r'-[0-9]+\.scope');
    return buffer.toString();
  }

  /// Parses `journalctl --user --output=short-unix` lines for a Flatpak app's systemd scopes.
  /// Correlates `Started <scope>.` and `<scope>: Consumed ... over <wall> wall clock time, <mem> memory peak.`
  /// entries into chronological [AppLaunchSession] records.
  static List<AppLaunchSession> parseSystemdJournalOutput(String output, String appId) {
    final scopeRegex = RegExp(buildSystemdScopeRegex(appId));
    final startedPattern = RegExp(r'^(\d+(?:\.\d+)?)\s+\S+\s+systemd\[\d+\]:\s+Started\s+(app-flatpak-\S+\.scope)\.?$');
    final consumedPattern = RegExp(
      r'^(\d+(?:\.\d+)?)\s+\S+\s+systemd\[\d+\]:\s+(app-flatpak-\S+\.scope):\s+Consumed\s+(.+)$',
    );
    final wallClockPattern = RegExp(r'over\s+(.+?)\s+wall clock time');
    final memoryPeakPattern = RegExp(r',\s*([0-9.]+\s*[KMGTP]?B?)\s+memory peak');

    final startsByScope = <String, DateTime>{};
    final endsByScope = <String, DateTime>{};
    final wallDurationByScope = <String, Duration>{};
    final peakMemByScope = <String, String>{};
    final seenScopes = <String>[];

    void recordScope(String scope) {
      if (!seenScopes.contains(scope)) {
        seenScopes.add(scope);
      }
    }

    for (final rawLine in const LineSplitter().convert(output)) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('-- ')) continue;

      final startMatch = startedPattern.firstMatch(line);
      if (startMatch != null) {
        final scope = startMatch.group(2)!;
        if (!scopeRegex.hasMatch(scope)) continue;
        final ts = _parseUnixTimestamp(startMatch.group(1)!);
        if (ts != null) {
          recordScope(scope);
          startsByScope[scope] = ts;
        }
        continue;
      }

      final consumedMatch = consumedPattern.firstMatch(line);
      if (consumedMatch != null) {
        final scope = consumedMatch.group(2)!;
        if (!scopeRegex.hasMatch(scope)) continue;
        final ts = _parseUnixTimestamp(consumedMatch.group(1)!);
        final details = consumedMatch.group(3)!;
        recordScope(scope);
        if (ts != null) {
          endsByScope[scope] = ts;
        }
        final wallMatch = wallClockPattern.firstMatch(details);
        if (wallMatch != null) {
          final parsedWall = parseSystemdDuration(wallMatch.group(1)!);
          if (parsedWall != null) {
            wallDurationByScope[scope] = parsedWall;
          }
        }
        final memMatch = memoryPeakPattern.firstMatch(details);
        if (memMatch != null) {
          peakMemByScope[scope] = memMatch.group(1)!.trim();
        }
      }
    }

    final sessions = <AppLaunchSession>[];
    for (final scope in seenScopes) {
      final start = startsByScope[scope];
      final end = endsByScope[scope];
      final wall = wallDurationByScope[scope];
      final mem = peakMemByScope[scope];

      if (start != null) {
        sessions.add(
          AppLaunchSession(
            startedAt: start,
            endedAt: end,
            duration: wall ?? (end != null && !end.isBefore(start) ? end.difference(start) : null),
            peakMemory: mem,
          ),
        );
      } else if (end != null) {
        final estimatedStart = wall != null ? end.subtract(wall) : end;
        sessions.add(
          AppLaunchSession(
            startedAt: estimatedStart,
            endedAt: end,
            duration: wall,
            peakMemory: mem,
          ),
        );
      }
    }

    sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return sessions;
  }

  /// Parses systemd human-readable duration strings such as `9.018s`, `1min 23.450s`, `2h 5min 10s`, or `450ms`.
  static Duration? parseSystemdDuration(String raw) {
    final tokenPattern = RegExp(r'(\d+(?:\.\d+)?)\s*(d|h|min|ms|us|s)\b');
    final matches = tokenPattern.allMatches(raw.trim()).toList();
    if (matches.isEmpty) return null;

    double totalMs = 0;
    for (final match in matches) {
      final value = double.tryParse(match.group(1)!);
      if (value == null) continue;
      switch (match.group(2)) {
        case 'd':
          totalMs += value * 86400000.0;
        case 'h':
          totalMs += value * 3600000.0;
        case 'min':
          totalMs += value * 60000.0;
        case 's':
          totalMs += value * 1000.0;
        case 'ms':
          totalMs += value;
        case 'us':
          totalMs += value / 1000.0;
      }
    }

    return Duration(milliseconds: totalMs.round());
  }

  static DateTime? _parseUnixTimestamp(String raw) {
    final seconds = double.tryParse(raw);
    if (seconds == null) return null;
    return DateTime.fromMillisecondsSinceEpoch((seconds * 1000).round());
  }
}
