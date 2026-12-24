// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'FlatBag';

  @override
  String get navInstalled => 'Installed';

  @override
  String get navRemote => 'Remote';

  @override
  String get navUpdates => 'Updates';

  @override
  String get navProcesses => 'Processes';

  @override
  String get navSettings => 'Settings';

  @override
  String get navLogs => 'Logs';

  @override
  String get btnRetry => 'Retry';

  @override
  String get btnGoOnline => 'Go Online';

  @override
  String get btnCancel => 'Cancel';

  @override
  String get btnClose => 'Close';

  @override
  String get btnApply => 'Apply';

  @override
  String get btnRestoreDefaults => 'Restore Defaults';

  @override
  String get btnAbout => 'About';

  @override
  String get btnCopy => 'Copy';

  @override
  String get btnExecute => 'Execute';

  @override
  String get btnDetails => 'Details';

  @override
  String get btnUninstall => 'Uninstall';

  @override
  String get btnInstall => 'Install';

  @override
  String get btnDelete => 'Delete';

  @override
  String get btnRefresh => 'Refresh';

  @override
  String get btnClear => 'Clear';

  @override
  String get btnDismiss => 'Dismiss';

  @override
  String get statusReady => 'Ready';

  @override
  String get statusOfflineMode => 'Offline Mode';

  @override
  String get statusOfflineRetry => 'Offline — Retry';

  @override
  String get offlineBannerPrefix => 'Offline: showing cached Flathub catalog.';

  @override
  String get offlineWarningTitle => 'You Appear to Be Offline';

  @override
  String get offlineProceedAnyway => 'Proceed Anyway';

  @override
  String get offlineInstallAnyway => 'Install Anyway';

  @override
  String get toolbarSearch => 'Search';

  @override
  String get toolbarSearchFlathub => 'Search Flathub';

  @override
  String get toolbarFindApp => 'Find an app...';

  @override
  String get toolbarFindUpdate => 'Find an update...';

  @override
  String get toolbarCategory => 'Category';

  @override
  String get toolbarSortBy => 'Sort By';

  @override
  String get toolbarViewList => 'List';

  @override
  String get toolbarViewGrid => 'Grid Cards';

  @override
  String get toolbarViewIcons => 'Icons';

  @override
  String get toolbarCategoryAll => 'All';

  @override
  String get toolbarSortAlphabet => 'Alphabet';

  @override
  String get toolbarSortDate => 'Date';

  @override
  String get toolbarSortSize => 'Size';

  @override
  String get toolbarSortCategory => 'Category';

  @override
  String get settingsTitle => 'Application Settings';

  @override
  String get settingsHeaderTitle => 'Settings';

  @override
  String get settingsHeaderSubtitle => 'Configure application behavior';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageDesc => 'Choose the interface display language.';

  @override
  String get settingsLanguageSystem => 'System Default';

  @override
  String get settingsPersistWindowSize => 'Persist Window Size on Exit';

  @override
  String get settingsPersistWindowSizeDesc =>
      'Restore the application window to its last used size upon startup.';

  @override
  String get settingsAutoCheckUpdates => 'Auto-Check for Updates';

  @override
  String get settingsAutoCheckUpdatesDesc =>
      'Fetch remote app data in the background upon startup.';

  @override
  String get settingsOfflineMode => 'Offline Mode';

  @override
  String get settingsOfflineModeDesc =>
      'Skip background Flathub syncs and network metadata fetches. Installed apps remain fully manageable.';

  @override
  String get settingsDoubleClickAction => 'Perform Main Action on Double-Click';

  @override
  String get settingsDoubleClickActionDesc =>
      'Run installed apps or install remote apps when double-clicking an item.';

  @override
  String get settingsAnimateScroll => 'Animate Scroll to Selected App';

  @override
  String get settingsAnimateScrollDesc =>
      'Smoothly animate instead of jumping immediately when clicking the selected app name in the header.';

  @override
  String get settingsDefaultInstallScope => 'Default Installation Scope';

  @override
  String get settingsDefaultInstallScopeDesc =>
      'Select the default scope when installing new applications.';

  @override
  String get settingsScopeAsk => 'Ask every time';

  @override
  String get settingsScopeUser => 'Current User';

  @override
  String get settingsScopeSystem => 'System-wide';

  @override
  String get settingsDefaultInstalledView => 'Default Installed Apps View';

  @override
  String get settingsDefaultInstalledViewDesc =>
      'Select how installed applications are displayed by default.';

  @override
  String get settingsDefaultRemoteView => 'Default Remote Apps View';

  @override
  String get settingsDefaultRemoteViewDesc =>
      'Select how available remote applications are displayed by default.';

  @override
  String get settingsViewRememberLast => 'Remember Last Used';

  @override
  String get settingsSectionAiSearch => 'AI / Web Research';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsSectionScrollbar => 'Scrollbar';

  @override
  String get settingsSectionIconView => 'Icon View';

  @override
  String get settingsSectionGridView => 'Grid View';

  @override
  String get settingsSectionListView => 'List View';

  @override
  String get settingsSectionRepositories => 'Repositories & Backup';

  @override
  String get updatesChecking => 'Checking for updates...';

  @override
  String get updatesNoneAvailable => 'No updates available';

  @override
  String get updatesCheckAgain => 'Check Again';

  @override
  String get updatesProcessSelected => 'Process Selected';

  @override
  String get updatesProcessAll => 'Process All Shown';

  @override
  String get updatesNoneSelected => 'No Update Selected';

  @override
  String get updatesUnableToCheck => 'Unable to check for updates';

  @override
  String get processesCancelQueued => 'Cancel';

  @override
  String get processesOutputTitle => 'Task Output';

  @override
  String get processesNoOutput => 'No output captured yet.';

  @override
  String get logsCopyAll => 'Copy Logs';

  @override
  String get remoteUnableToLoad => 'Unable to load Flathub catalog';

  @override
  String get actionNoAppSelected => 'No App Selected';

  @override
  String get actionSelectAppPrompt => 'Select an app from the list';

  @override
  String get actionNoTaskSelected => 'No Task Selected';

  @override
  String get actionSelectTaskPrompt => 'Select a task from the list';

  @override
  String get processesShowLog => 'Show Log';

  @override
  String get processesRemoveEntry => 'Remove Entry';

  @override
  String get processesEmptySession =>
      'No background tasks have run in this session.';

  @override
  String get processesCompleted => 'Completed';

  @override
  String get processesRunning => 'Running';

  @override
  String get processesQueued => 'Queued';

  @override
  String get detailsTechnicalTitle => 'Technical Details';

  @override
  String get detailsKeywordsTitle => 'Keywords';

  @override
  String get detailsPermissionsTitle => 'Sandbox Permissions';

  @override
  String get detailsDescriptionTitle => 'Description';

  @override
  String get detailsAppId => 'App ID';

  @override
  String get detailsVersion => 'Version';

  @override
  String get detailsBranch => 'Branch';

  @override
  String get detailsArchitecture => 'Architecture';

  @override
  String get detailsRuntime => 'Runtime';

  @override
  String get detailsOrigin => 'Origin';

  @override
  String get detailsInstallation => 'Installation';

  @override
  String get detailsSize => 'Size';

  @override
  String get detailsDownloadSize => 'Download Size';

  @override
  String get detailsReleaseDate => 'Release Date';

  @override
  String get detailsInstalledDate => 'Installed';

  @override
  String get detailsDeveloper => 'Developer';

  @override
  String get detailsLicense => 'License';

  @override
  String get detailsNoScreenshots => 'No screenshots available.';

  @override
  String get remoteManageTitle => 'Manage Flatpak Remotes';

  @override
  String get remoteAddTitle => 'Add Remote';

  @override
  String get remotePrefillBeta => 'Prefill Flathub Beta';

  @override
  String get remoteScopeUser => 'User';

  @override
  String get remoteScopeSystem => 'System';

  @override
  String get remoteAddButton => 'Add';

  @override
  String get remoteRemoveTitle => 'Remove Remote';

  @override
  String get remoteRemoveButton => 'Remove';

  @override
  String get jsonSaveFile => 'Save File';

  @override
  String get jsonCopyJson => 'Copy JSON';

  @override
  String get jsonLoadFile => 'Load File';

  @override
  String get jsonImport => 'Import';

  @override
  String get themeSave => 'Save';

  @override
  String get themeUseTheme => 'Use Theme';

  @override
  String get themeUseStyle => 'Use Style';

  @override
  String get themeSaveAndUse => 'Save & Use';

  @override
  String get dialogAppDetailsTitle => 'App Details';

  @override
  String get dialogInstalledAppDetailsTitle => 'Installed App Details';

  @override
  String get dialogManageColorThemesTitle => 'Manage Interface Color Themes';

  @override
  String get dialogManageStyleThemesTitle => 'Manage Interface Style Themes';

  @override
  String get tabDetails => 'Details';

  @override
  String get tabPermissions => 'Permissions';

  @override
  String get tabStatistics => 'Statistics';

  @override
  String get tabScreenshots => 'Screenshots';

  @override
  String get tabOnlineData => 'Online Data';

  @override
  String get tabBasePalette => 'Base Palette & Text';

  @override
  String get tabRegionOverrides => 'Region Overrides';

  @override
  String get tabGlobalFrame => 'Global & Frame';

  @override
  String get tabControlsPopups => 'Controls & Popups';

  @override
  String get tabRegionSurface => 'Region Surface & Border';

  @override
  String get aboutTitle => 'About FlatBag';

  @override
  String get aboutDescription =>
      'A graphical interface for managing Flatpak applications on Linux.';

  @override
  String get aboutDisclaimer =>
      'Disclaimer: The author takes no responsibility for any harm, data loss, or failures. Use at your own risk.';

  @override
  String get aboutLicense => 'License: MIT';

  @override
  String get permResetTitle => 'Reset Permissions to Defaults';

  @override
  String get permResetConfirm => 'Reset';

  @override
  String get permUnableToLoad => 'Unable to load sandbox permissions';

  @override
  String get permResetDefaults => 'Reset to Defaults';

  @override
  String get permDiscard => 'Discard';

  @override
  String get permApplyAnyway => 'Apply Anyway';

  @override
  String get permSectionShare => 'Share';

  @override
  String get permSectionSockets => 'Sockets';

  @override
  String get permSectionDevices => 'Devices';

  @override
  String get permSectionFsSystem => 'Filesystem - System & Home';

  @override
  String get permSectionFsXdg => 'Filesystem - User Folders (XDG)';

  @override
  String get permSectionFsCustom => 'Filesystem - Custom Paths';

  @override
  String get permSectionEnv => 'Environment Variables';

  @override
  String get permSet => 'Set';

  @override
  String get statsLocalTitle => 'FlatBag Launch History';

  @override
  String get statsClearHistory => 'Clear History';

  @override
  String get statsLastLaunched => 'Last Launched';

  @override
  String get statsLaunches30d => 'Launches (30 Days)';

  @override
  String get statsTrackedTime => 'Tracked Time';

  @override
  String get statsRecentLaunches => 'Recent FlatBag Launches';

  @override
  String get statsSystemTitle => 'System Launch History (systemd journal)';

  @override
  String get statsLast7d => 'Last 7 Days';

  @override
  String get statsLast30d => 'Last 30 Days';

  @override
  String get statsLast90d => 'Last 90 Days';

  @override
  String get statsLastSystemRun => 'Last System Run';

  @override
  String get statsTotalWallTime => 'Total Wall-Clock Time';

  @override
  String get statsRecentSystemSessions => 'Recent System Journal Sessions';

  @override
  String get statsRemoteLoading => 'Loading Flathub statistics...';

  @override
  String get statsRemoteError => 'Unable to load Flathub statistics';

  @override
  String get statsRemoteEmpty =>
      'No Flathub statistics available for this application yet.';

  @override
  String get statsRemoteTitle => 'Flathub Download Statistics';

  @override
  String get statsTotalInstalls => 'Total Installs';

  @override
  String get safetyTitle => 'Safety & Development';

  @override
  String get safetyUnavailable => 'Safety details not available.';

  @override
  String get safetyVerifiedTitle => 'Software developer is verified';

  @override
  String get safetyVerifiedDesc =>
      'The software developer has verified their identity, which makes the app more likely to be safe.';

  @override
  String get safetyCommunityTitle => 'Community Built';

  @override
  String get safetyCommunityDesc =>
      'This app is packaged and maintained by the Flathub community.';

  @override
  String get safetyOpenSourceTitle => 'Open Source';

  @override
  String get safetyOpenSourceDesc =>
      'The source code is public and can be independently audited.';

  @override
  String get safetyProprietaryTitle => 'Proprietary code';

  @override
  String get safetyProprietaryDesc =>
      'The source code is not public, so it cannot be independently audited and might be unsafe.';

  @override
  String get safetyNetworkTitle => 'Network access';

  @override
  String get safetyNetworkDesc => 'Has network access';

  @override
  String get safetyNoNetworkTitle => 'No network access';

  @override
  String get safetyNoNetworkDesc => 'This app runs entirely offline.';

  @override
  String get safetyAudioTitle => 'Microphone access and audio playback';

  @override
  String get safetyAudioDesc =>
      'Can listen using microphones and play audio without asking permission';

  @override
  String get safetyDevicesTitle => 'User device access';

  @override
  String get safetyDevicesDesc => 'Can access webcams or gaming controllers';

  @override
  String get safetyNoDevicesTitle => 'No user device access';

  @override
  String get safetyNoDevicesDesc =>
      'The app cannot access any user devices such as webcams or gaming controllers';

  @override
  String get safetyX11Title => 'Legacy Windowing (X11)';

  @override
  String get safetyX11Desc =>
      'This app uses a legacy windowing system which cannot isolate it from reading other active windows.';

  @override
  String get safetyWaylandTitle => 'Modern Windowing (Wayland)';

  @override
  String get safetyWaylandDesc =>
      'This app uses modern display protocols with strong visual isolation.';
}
