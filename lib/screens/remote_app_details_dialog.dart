import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../components/app_scrollbar.dart';
import '../components/remote_statistics_tab.dart';
import '../components/research_app_button.dart';
import '../components/styled_dialog_shell.dart';
import '../l10n/l10n_helper.dart';
import '../models/app_color_theme.dart';
import '../models/app_settings.dart';
import '../models/flatpak_remote_app.dart';
import '../services/flathub_service.dart';
import '../utils/app_research_launcher.dart';
import 'screenshot_viewer_dialog.dart';
import 'custom_action_button.dart';
import '../main.dart'; // Import to access SemanticColors

/// A dialog displaying comprehensive details, safety data, and screenshots for a remote Flathub application.
class RemoteAppDetailsDialog extends StatefulWidget {
  final FlatpakRemoteApp app;
  final VoidCallback? onInstall;
  final Future<Map<String, dynamic>?>? dataFetcher;
  final AppSettings? settings;
  final ExternalUrlLauncher? urlLauncher;
  final PromptClipboardWriter? clipboardWriter;
  final RemoteStatsLoader? loadStatistics;

  const RemoteAppDetailsDialog({
    super.key,
    required this.app,
    this.onInstall,
    this.dataFetcher,
    this.settings,
    this.urlLauncher,
    this.clipboardWriter,
    this.loadStatistics,
  });

  @override
  State<RemoteAppDetailsDialog> createState() => _RemoteAppDetailsDialogState();
}

class _RemoteAppDetailsDialogState extends State<RemoteAppDetailsDialog> with SingleTickerProviderStateMixin {
  final ScrollController _detailsController = ScrollController();
  final ScrollController _screenshotsController = ScrollController();
  final ScrollController _onlineDataController = ScrollController();
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this, animationDuration: Duration.zero);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _detailsController.dispose();
    _screenshotsController.dispose();
    _onlineDataController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return StyledDialogShell(
      title: l10nOf(context).dialogAppDetailsTitle,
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
                    if (widget.app.iconUrl != null)
                      CachedNetworkImage(
                        imageUrl: widget.app.iconUrl!,
                        width: 64,
                        height: 64,
                        errorWidget: (context, url, error) => const Icon(Icons.broken_image, size: 64),
                      )
                    else
                      const Icon(Icons.public, size: 64),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(child: SelectableText(widget.app.name, style: Theme.of(context).textTheme.headlineSmall)),
                              if (!widget.app.isInstalled && widget.onInstall != null)
                                Padding(
                                  padding: const EdgeInsets.only(left: 8.0),
                                  child: CustomActionButton(
                                    icon: Icons.download,
                                    label: l10nOf(context).btnInstall,
                                    color: Theme.of(context).extension<SemanticColors>()!.successButton,
                                    onPressed: () {
                                      Navigator.pop(context);
                                      widget.onInstall!();
                                    },
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            widget.app.summary,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                          ),
                          const SizedBox(height: 12),
                          if (widget.app.categories.isNotEmpty)
                            Wrap(spacing: 8, children: widget.app.categories.map((c) => Chip(label: Text(c))).toList()),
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
                  Tab(text: l10nOf(context).tabScreenshots),
                  Tab(text: l10nOf(context).tabOnlineData),
                  Tab(text: l10nOf(context).tabStatistics),
                ],
              ),
              // --- Tab Views ---
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildRemoteDetailsTab(context),
                    _buildRemoteScreenshotsTab(context),
                    _buildRemoteOnlineDataTab(context),
                    RemoteStatisticsTab(
                      appId: widget.app.flatpakAppId,
                      appName: widget.app.name,
                      loadStatistics: widget.loadStatistics ??
                          ({bool forceRefresh = false}) =>
                              FlathubService().getAppStatistics(widget.app.flatpakAppId, forceRefresh: forceRefresh),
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
                              name: widget.app.name,
                              appId: widget.app.flatpakAppId,
                              summary: widget.app.summary,
                              categories: widget.app.categories,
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

  Widget _buildRemoteDetailsTab(BuildContext context) {
    // Helper to strip basic HTML tags from descriptions.
    String cleanDescription(String html) {
      String parsed = html
          .replaceAll(RegExp(r'<br\s*/?>'), '\n')
          .replaceAll(RegExp(r'<p.*?>'), '') // Handle <p> tags (even if they have attributes)
          .replaceAll(RegExp(r'</p>'), '\n\n')
          .replaceAll(RegExp(r'<li.*?>'), '• ')
          .replaceAll(RegExp(r'</li>'), '\n')
          .replaceAll(RegExp(r'<[^>]*>'), ''); // Strip all remaining HTML tags

      parsed = parsed.split('\n').map((line) => line.trim()).join('\n');

      parsed = parsed.replaceAll(RegExp(r'\n{3,}'), '\n\n');

      return parsed.trim();
    }

    return AppScrollbar(
      controller: _detailsController,
      child: SingleChildScrollView(
        controller: _detailsController,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10nOf(context).detailsDescriptionTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            SelectableText(cleanDescription(widget.app.description ?? 'No description available.')),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),
            Text(l10nOf(context).safetyTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            if (widget.dataFetcher != null) ...[
              FutureBuilder<Map<String, dynamic>?>(
                future: widget.dataFetcher,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (!snapshot.hasData || snapshot.data == null || snapshot.data!.isEmpty) {
                    return Text(l10nOf(context).safetyUnavailable, style: const TextStyle(color: Colors.grey));
                  }

                  final data = snapshot.data!;
                  final metadata = data['metadata'] as Map<String, dynamic>? ?? {};

                  final tags = metadata['tags'] as List<dynamic>? ?? [];
                  final bool isProprietary = tags.contains('proprietary') || data['is_free_license'] == false;
                  final bool isFreeLicense = !isProprietary;

                  final bool isVerified =
                      metadata['flathub::verification::verified'] == 'true' || metadata['flathub::verification::verified'] == true;

                  final permissions = data['permissions'] as Map<String, dynamic>? ?? {};

                  final List<dynamic> shared = permissions['shared'] ?? [];
                  final List<dynamic> sockets = permissions['sockets'] ?? [];
                  final List<dynamic> filesystems = permissions['filesystems'] ?? [];
                  final List<dynamic> devices = permissions['devices'] ?? [];

                  final bool hasNetwork = shared.contains('network');
                  final bool hasLegacyX11 = sockets.contains('x11') || sockets.contains('fallback-x11');
                  final bool hasAudio = sockets.contains('pulseaudio');
                  final bool hasDevices = devices.contains('all');

                  List<Widget> safetyWidgets = [];

                  safetyWidgets.add(
                    _SafetyBadge(
                      icon: isVerified ? Icons.verified : Icons.people_alt,
                      iconColor: isVerified ? Colors.blue : Colors.grey[600]!,
                      title: isVerified ? l10nOf(context).safetyVerifiedTitle : l10nOf(context).safetyCommunityTitle,
                      subtitle: isVerified
                          ? l10nOf(context).safetyVerifiedDesc
                          : l10nOf(context).safetyCommunityDesc,
                    ),
                  );
                  safetyWidgets.add(const SizedBox(height: 12));

                  safetyWidgets.add(
                    _SafetyBadge(
                      icon: isFreeLicense ? Icons.code : Icons.privacy_tip,
                      iconColor: isFreeLicense ? Colors.green : Colors.orange,
                      title: isFreeLicense ? l10nOf(context).safetyOpenSourceTitle : l10nOf(context).safetyProprietaryTitle,
                      subtitle: isFreeLicense
                          ? l10nOf(context).safetyOpenSourceDesc
                          : l10nOf(context).safetyProprietaryDesc,
                    ),
                  );
                  safetyWidgets.add(const SizedBox(height: 12));

                  if (hasNetwork) {
                    safetyWidgets.add(
                      _SafetyBadge(icon: Icons.wifi, iconColor: Colors.orange, title: l10nOf(context).safetyNetworkTitle, subtitle: l10nOf(context).safetyNetworkDesc),
                    );
                  } else {
                    safetyWidgets.add(
                      _SafetyBadge(
                        icon: Icons.wifi_off,
                        iconColor: Colors.green,
                        title: l10nOf(context).safetyNoNetworkTitle,
                        subtitle: l10nOf(context).safetyNoNetworkDesc,
                      ),
                    );
                  }
                  safetyWidgets.add(const SizedBox(height: 12));

                  if (hasAudio) {
                    safetyWidgets.add(
                      _SafetyBadge(
                        icon: Icons.mic,
                        iconColor: Colors.orange,
                        title: l10nOf(context).safetyAudioTitle,
                        subtitle: l10nOf(context).safetyAudioDesc,
                      ),
                    );
                    safetyWidgets.add(const SizedBox(height: 12));
                  }

                  if (hasDevices) {
                    safetyWidgets.add(
                      _SafetyBadge(
                        icon: Icons.camera_alt,
                        iconColor: Colors.orange,
                        title: l10nOf(context).safetyDevicesTitle,
                        subtitle: l10nOf(context).safetyDevicesDesc,
                      ),
                    );
                  } else {
                    safetyWidgets.add(
                      _SafetyBadge(
                        icon: Icons.videocam_off,
                        iconColor: Colors.green,
                        title: l10nOf(context).safetyNoDevicesTitle,
                        subtitle: l10nOf(context).safetyNoDevicesDesc,
                      ),
                    );
                  }
                  safetyWidgets.add(const SizedBox(height: 12));

                  if (hasLegacyX11) {
                    safetyWidgets.add(
                      _SafetyBadge(
                        icon: Icons.warning_amber,
                        iconColor: Colors.orange,
                        title: l10nOf(context).safetyX11Title,
                        subtitle: l10nOf(context).safetyX11Desc,
                      ),
                    );
                    safetyWidgets.add(const SizedBox(height: 12));
                  } else {
                    safetyWidgets.add(
                      _SafetyBadge(
                        icon: Icons.shield,
                        iconColor: Colors.green,
                        title: l10nOf(context).safetyWaylandTitle,
                        subtitle: l10nOf(context).safetyWaylandDesc,
                      ),
                    );
                    safetyWidgets.add(const SizedBox(height: 12));
                  }

                  // Process filesystem permissions into readable safety badges.
                  for (var fsRaw in filesystems) {
                    final String fs = fsRaw.toString();
                    final bool isReadOnly = fs.endsWith(':ro');
                    final String cleanFs = fs.replaceAll(':ro', '').replaceAll(':create', '');

                    String title = '';
                    String subtitle = isReadOnly ? 'Can read data in the directory' : 'Can read and write all data in the directory';
                    IconData icon = Icons.folder_open;
                    Color color = Colors.orange;

                    if (cleanFs == 'home' || cleanFs == '~') {
                      title = 'Home folder';
                      icon = Icons.home;
                    } else if (cleanFs == 'host' || cleanFs == 'host-os' || cleanFs == 'host-etc') {
                      title = 'Host system folders';
                      icon = Icons.computer;
                    } else if (cleanFs == 'xdg-download') {
                      title = 'Download folder';
                      icon = Icons.download;
                    } else if (cleanFs == 'xdg-documents') {
                      title = 'Documents folder';
                      icon = Icons.description;
                    } else if (cleanFs == 'xdg-music') {
                      title = 'Music folder';
                      icon = Icons.library_music;
                    } else if (cleanFs == 'xdg-pictures') {
                      title = 'Pictures folder';
                      icon = Icons.photo_library;
                    } else if (cleanFs == 'xdg-videos') {
                      title = 'Videos folder';
                      icon = Icons.video_library;
                    } else if (cleanFs == 'xdg-desktop') {
                      title = 'Desktop folder';
                      icon = Icons.desktop_windows;
                    } else if (cleanFs.startsWith('xdg-run/')) {
                      title = 'User runtime subfolder ${cleanFs.replaceAll('xdg-run/', '')}';
                      icon = Icons.settings_applications;
                    } else if (cleanFs.startsWith('xdg-config/')) {
                      title = 'Configuration subfolder ${cleanFs.replaceAll('xdg-config/', '')}';
                      icon = Icons.settings;
                    } else {
                      title = 'Folder $cleanFs';
                    }

                    safetyWidgets.add(_SafetyBadge(icon: icon, iconColor: color, title: title, subtitle: subtitle));
                    safetyWidgets.add(const SizedBox(height: 12));
                  }

                  if (safetyWidgets.isNotEmpty) {
                    safetyWidgets.removeLast(); // Remove the trailing spacing
                  }

                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: safetyWidgets);
                },
              ),
            ] else ...[
              Text(l10nOf(context).safetyUnavailable, style: const TextStyle(color: Colors.grey)),
            ],
            const SizedBox(height: 16),
            Text(l10nOf(context).btnDetails, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 16),
            _DetailRow(label: l10nOf(context).detailsAppId, value: widget.app.flatpakAppId),
            if (widget.app.currentReleaseVersion != null) _DetailRow(label: l10nOf(context).detailsVersion, value: widget.app.currentReleaseVersion!),
            if (widget.app.currentReleaseDate != null)
              _DetailRow(label: l10nOf(context).detailsReleaseDate, value: widget.app.currentReleaseDate!.toIso8601String().split('T').first),
            if (widget.app.developerName != null) _DetailRow(label: l10nOf(context).detailsDeveloper, value: widget.app.developerName!),
            if (widget.app.projectLicense != null) _DetailRow(label: l10nOf(context).detailsLicense, value: widget.app.projectLicense!),
            if (widget.app.size != null) _DetailRow(label: l10nOf(context).detailsDownloadSize, value: widget.app.size!),
          ],
        ),
      ),
    );
  }

  Widget _buildRemoteScreenshotsTab(BuildContext context) {
    if (widget.app.screenshots.isEmpty) {
      return Center(child: Text(l10nOf(context).detailsNoScreenshots));
    }

    return AppScrollbar(
      controller: _screenshotsController,
      child: GridView.builder(
        controller: _screenshotsController,
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 300,
          childAspectRatio: 16 / 9,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        itemCount: widget.app.screenshots.length,
        itemBuilder: (context, index) {
          final s = widget.app.screenshots[index];
          final url = s.imgDesktopUrl;
          if (url.isEmpty) return const SizedBox.shrink();

          return InkWell(
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => ScreenshotViewerDialog(screenshots: widget.app.screenshots, initialIndex: index),
              );
            },
            borderRadius: BorderRadius.circular(8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CachedNetworkImage(
                imageUrl: url,
                placeholder: (context, url) => Container(
                  color: Colors.grey[200],
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (context, url, error) => Container(
                  color: Colors.grey[300],
                  child: const Center(child: Icon(Icons.broken_image)),
                ),
                fit: BoxFit.cover,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRemoteOnlineDataTab(BuildContext context) {
    if (widget.dataFetcher == null) return const Center(child: Text('No data source provided.'));

    return FutureBuilder<Map<String, dynamic>?>(
      future: widget.dataFetcher,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData || snapshot.data == null) {
          return const Center(child: Text('No data available.'));
        }

        final data = snapshot.data!;
        final Map<String, String> links = {};

        if (data['homepageUrl'] != null) links['Homepage'] = data['homepageUrl'];
        if (data['bugtrackerUrl'] != null) links['Bug Tracker'] = data['bugtrackerUrl'];
        if (data['helpUrl'] != null) links['Help / Documentation'] = data['helpUrl'];
        if (data['donationUrl'] != null) links['Donation'] = data['donationUrl'];
        if (data['translateUrl'] != null) links['Translate'] = data['translateUrl'];

        final appId = data['flatpakAppId'] ?? data['id'];
        if (appId != null) {
          links['Flathub Page'] = 'https://flathub.org/apps/$appId';
        }

        if (links.isEmpty) {
          return const Center(child: Text('No online links found.'));
        }

        return AppScrollbar(
          controller: _onlineDataController,
          child: ListView(
            controller: _onlineDataController,
            padding: const EdgeInsets.all(16),
            children: links.entries.map((e) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.key,
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () => launchUrl(Uri.parse(e.value), mode: LaunchMode.externalApplication),
                      child: Text(
                        e.value,
                        style: const TextStyle(color: Colors.blue, decoration: TextDecoration.underline),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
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
            width: 120,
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

/// A badge component for displaying a specific safety or permission attribute.
class _SafetyBadge extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _SafetyBadge({required this.icon, required this.iconColor, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: iconColor, size: 28),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
            ],
          ),
        ),
      ],
    );
  }
}
