import 'package:flutter/material.dart';
import '../components/app_scrollbar.dart';
import '../components/local_statistics_tab.dart';
import '../components/permissions_editor_tab.dart';
import '../components/research_app_button.dart';
import '../components/styled_dialog_shell.dart';
import '../l10n/l10n_helper.dart';
import '../models/app_color_theme.dart';
import '../models/app_settings.dart';
import '../models/flatpak_app.dart';
import '../services/app_usage_service.dart';
import '../services/flatpak_service.dart';
import '../utils/app_research_launcher.dart';
import 'app_icon.dart';
import 'custom_action_button.dart';

/// A dialog displaying comprehensive technical details and an interactive sandbox permissions editor
/// for an installed Flatpak application.
class InstalledAppDetailsDialog extends StatefulWidget {
  final FlatpakApp app;
  final AppSettings? settings;
  final ExternalUrlLauncher? urlLauncher;
  final PromptClipboardWriter? clipboardWriter;
  final PermissionsLoader? loadPermissions;
  final PermissionsApplier? applyPermissionOverrides;
  final PermissionsResetter? resetPermissionOverrides;
  final ValueChanged<List<String>>? onPermissionsUpdated;
  final LocalUsageLoader? loadLocalUsage;
  final LocalUsageClearer? clearLocalUsage;
  final SystemJournalScanner? scanSystemJournal;

  const InstalledAppDetailsDialog({
    super.key,
    required this.app,
    this.settings,
    this.urlLauncher,
    this.clipboardWriter,
    this.loadPermissions,
    this.applyPermissionOverrides,
    this.resetPermissionOverrides,
    this.onPermissionsUpdated,
    this.loadLocalUsage,
    this.clearLocalUsage,
    this.scanSystemJournal,
  });

  @override
  State<InstalledAppDetailsDialog> createState() => _InstalledAppDetailsDialogState();
}

class _InstalledAppDetailsDialogState extends State<InstalledAppDetailsDialog> with SingleTickerProviderStateMixin {
  final ScrollController _detailsController = ScrollController();
  late final TabController _tabController;
  late List<String> _permissionsSummary;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this, animationDuration: Duration.zero);
    _permissionsSummary = List<String>.from(widget.app.permissions);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final app = widget.app;
    final dateStr = app.installDate != null
        ? '${app.installDate!.year}-${app.installDate!.month.toString().padLeft(2, '0')}-${app.installDate!.day.toString().padLeft(2, '0')}'
        : 'Unknown';
    final permissionsStr = _permissionsSummary.map((p) => '• $p').join('\n');

    return StyledDialogShell(
      title: l10nOf(context).dialogInstalledAppDetailsTitle,
      width: size.width * 0.8,
      height: size.height * 0.8,
      child: Column(
          children: [
            // --- App Info Header ---
            Padding(
              padding: const EdgeInsets.only(top: 12.0, left: 16.0, right: 16.0, bottom: 16.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppIcon(iconPath: app.iconPath, size: 64),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SelectableText(app.name, style: Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 4),
                          SelectableText(
                            app.description,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 12),
                          if (app.categories.isNotEmpty) Wrap(spacing: 8, children: app.categories.map((c) => Chip(label: Text(c))).toList()),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // --- Tab Navigation ---
              StyledPopupTabBar(
                controller: _tabController,
                tabs: [
                  Tab(text: l10nOf(context).tabDetails),
                  Tab(text: l10nOf(context).tabPermissions),
                  Tab(text: l10nOf(context).tabStatistics),
                ],
              ),
              // --- Tab Views ---
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildDetailsTab(app: app, dateStr: dateStr, permissionsStr: permissionsStr),
                    PermissionsEditorTab(
                      appId: app.application,
                      appName: app.name,
                      loadPermissions: widget.loadPermissions ??
                          () => FlatpakService().getAppPermissionsState(app.application, installation: app.installation),
                      applyOverrides: widget.applyPermissionOverrides ??
                          (args) => FlatpakService().applyPermissionOverrides(app.application, args),
                      resetOverrides: widget.resetPermissionOverrides ??
                          () => FlatpakService().resetPermissionOverrides(app.application),
                      onPermissionsUpdated: (updated) {
                        if (mounted) {
                          setState(() => _permissionsSummary = updated);
                        }
                        widget.onPermissionsUpdated?.call(updated);
                      },
                    ),
                    LocalStatisticsTab(
                      appId: app.application,
                      appName: app.name,
                      loadLocalUsage: widget.loadLocalUsage ??
                          () => AppUsageService().getLocalUsageSummary(app.application),
                      clearLocalUsage: widget.clearLocalUsage ??
                          () => AppUsageService().clearAppHistory(app.application),
                      scanSystemJournal: widget.scanSystemJournal ??
                          ({required int lookbackDays}) =>
                              FlatpakService().scanSystemJournalUsage(app.application, lookbackDays: lookbackDays),
                    ),
                  ],
                ),
              ),
              // --- Footer ---
              Padding(
                padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 16.0, top: 8.0),
                child: Builder(
                  builder: (context) {
                    final activeSettings = widget.settings ?? AppSettings();
                    return Row(
                      mainAxisAlignment: activeSettings.showWebSearch ? MainAxisAlignment.spaceBetween : MainAxisAlignment.end,
                      children: [
                        if (activeSettings.showWebSearch)
                          ResearchAppButton(
                            target: AppResearchTarget(
                              name: app.name,
                              appId: app.application,
                              summary: app.description,
                              categories: app.categories,
                            ),
                            settings: activeSettings,
                            urlLauncher: widget.urlLauncher,
                            clipboardWriter: widget.clipboardWriter,
                          ),
                        CustomActionButton(
                          icon: Icons.exit_to_app,
                          label: l10nOf(context).btnClose,
                          color: Theme.of(context).extension<AppCustomThemeColors>()?.buttonNormal ??
                              (Theme.of(context).brightness == Brightness.dark ? Colors.grey[800]! : Colors.grey[300]!),
                          textColor: Theme.of(context).extension<AppCustomThemeColors>()?.buttonText ??
                              Theme.of(context).colorScheme.onSurface,
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
    );
  }

  Widget _buildDetailsTab({
    required FlatpakApp app,
    required String dateStr,
    required String permissionsStr,
  }) {
    final l10n = l10nOf(context);
    return AppScrollbar(
      controller: _detailsController,
      child: SingleChildScrollView(
        controller: _detailsController,
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.detailsTechnicalTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            _DetailRow(label: l10n.detailsAppId, value: app.application),
            if (app.version.isNotEmpty) _DetailRow(label: l10n.detailsVersion, value: app.version),
            if (app.branch.isNotEmpty) _DetailRow(label: l10n.detailsBranch, value: app.branch),
            if (app.arch.isNotEmpty) _DetailRow(label: l10n.detailsArchitecture, value: app.arch),
            if (app.runtime.isNotEmpty) _DetailRow(label: l10n.detailsRuntime, value: app.runtime),
            if (app.origin.isNotEmpty) _DetailRow(label: l10n.detailsOrigin, value: app.origin),
            if (app.installation.isNotEmpty) _DetailRow(label: l10n.detailsInstallation, value: app.installation),
            if (app.ref.isNotEmpty) _DetailRow(label: 'Ref', value: app.ref),
            if (app.active.isNotEmpty) _DetailRow(label: 'Commit Active', value: app.active),
            if (app.latest.isNotEmpty) _DetailRow(label: 'Commit Latest', value: app.latest),
            if (app.size.isNotEmpty) _DetailRow(label: l10n.detailsSize, value: app.size),
            if (app.downloadSize != null && app.downloadSize!.isNotEmpty)
              _DetailRow(label: l10n.detailsDownloadSize, value: app.downloadSize!),
            if (app.releaseDate != null)
              _DetailRow(
                label: l10n.detailsReleaseDate,
                value:
                    '${app.releaseDate!.year}-${app.releaseDate!.month.toString().padLeft(2, '0')}-${app.releaseDate!.day.toString().padLeft(2, '0')}',
              ),
            _DetailRow(label: l10n.detailsInstalledDate, value: dateStr),
            const SizedBox(height: 24),
            if (app.keywords.isNotEmpty) ...[
              Text(l10n.detailsKeywordsTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              SelectableText(app.keywords.join(', ')),
              const SizedBox(height: 24),
            ],
            if (_permissionsSummary.isNotEmpty) ...[
              Text(l10n.detailsPermissionsTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              SelectableText(permissionsStr),
            ],
          ],
        ),
      ),
    );
  }
}

/// A reusable row component for displaying a key-value pair in the details list.
class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
