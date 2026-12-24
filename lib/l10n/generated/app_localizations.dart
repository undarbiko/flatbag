import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_he.dart';
import 'app_localizations_it.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_uk.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('he'),
    Locale('it'),
    Locale('ja'),
    Locale('pt'),
    Locale('ru'),
    Locale('uk'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'FlatBag'**
  String get appTitle;

  /// No description provided for @navInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get navInstalled;

  /// No description provided for @navRemote.
  ///
  /// In en, this message translates to:
  /// **'Remote'**
  String get navRemote;

  /// No description provided for @navUpdates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get navUpdates;

  /// No description provided for @navProcesses.
  ///
  /// In en, this message translates to:
  /// **'Processes'**
  String get navProcesses;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navLogs.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get navLogs;

  /// No description provided for @btnRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get btnRetry;

  /// No description provided for @btnGoOnline.
  ///
  /// In en, this message translates to:
  /// **'Go Online'**
  String get btnGoOnline;

  /// No description provided for @btnCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get btnCancel;

  /// No description provided for @btnClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get btnClose;

  /// No description provided for @btnApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get btnApply;

  /// No description provided for @btnRestoreDefaults.
  ///
  /// In en, this message translates to:
  /// **'Restore Defaults'**
  String get btnRestoreDefaults;

  /// No description provided for @btnAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get btnAbout;

  /// No description provided for @btnCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get btnCopy;

  /// No description provided for @btnExecute.
  ///
  /// In en, this message translates to:
  /// **'Execute'**
  String get btnExecute;

  /// No description provided for @btnDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get btnDetails;

  /// No description provided for @btnUninstall.
  ///
  /// In en, this message translates to:
  /// **'Uninstall'**
  String get btnUninstall;

  /// No description provided for @btnInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get btnInstall;

  /// No description provided for @btnDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get btnDelete;

  /// No description provided for @btnRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get btnRefresh;

  /// No description provided for @btnClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get btnClear;

  /// No description provided for @btnDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get btnDismiss;

  /// No description provided for @statusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get statusReady;

  /// No description provided for @statusOfflineMode.
  ///
  /// In en, this message translates to:
  /// **'Offline Mode'**
  String get statusOfflineMode;

  /// No description provided for @statusOfflineRetry.
  ///
  /// In en, this message translates to:
  /// **'Offline — Retry'**
  String get statusOfflineRetry;

  /// No description provided for @offlineBannerPrefix.
  ///
  /// In en, this message translates to:
  /// **'Offline: showing cached Flathub catalog.'**
  String get offlineBannerPrefix;

  /// No description provided for @offlineWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'You Appear to Be Offline'**
  String get offlineWarningTitle;

  /// No description provided for @offlineProceedAnyway.
  ///
  /// In en, this message translates to:
  /// **'Proceed Anyway'**
  String get offlineProceedAnyway;

  /// No description provided for @offlineInstallAnyway.
  ///
  /// In en, this message translates to:
  /// **'Install Anyway'**
  String get offlineInstallAnyway;

  /// No description provided for @toolbarSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get toolbarSearch;

  /// No description provided for @toolbarSearchFlathub.
  ///
  /// In en, this message translates to:
  /// **'Search Flathub'**
  String get toolbarSearchFlathub;

  /// No description provided for @toolbarFindApp.
  ///
  /// In en, this message translates to:
  /// **'Find an app...'**
  String get toolbarFindApp;

  /// No description provided for @toolbarFindUpdate.
  ///
  /// In en, this message translates to:
  /// **'Find an update...'**
  String get toolbarFindUpdate;

  /// No description provided for @toolbarCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get toolbarCategory;

  /// No description provided for @toolbarSortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort By'**
  String get toolbarSortBy;

  /// No description provided for @toolbarViewList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get toolbarViewList;

  /// No description provided for @toolbarViewGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid Cards'**
  String get toolbarViewGrid;

  /// No description provided for @toolbarViewIcons.
  ///
  /// In en, this message translates to:
  /// **'Icons'**
  String get toolbarViewIcons;

  /// No description provided for @toolbarCategoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get toolbarCategoryAll;

  /// No description provided for @toolbarSortAlphabet.
  ///
  /// In en, this message translates to:
  /// **'Alphabet'**
  String get toolbarSortAlphabet;

  /// No description provided for @toolbarSortDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get toolbarSortDate;

  /// No description provided for @toolbarSortSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get toolbarSortSize;

  /// No description provided for @toolbarSortCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get toolbarSortCategory;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Application Settings'**
  String get settingsTitle;

  /// No description provided for @settingsHeaderTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsHeaderTitle;

  /// No description provided for @settingsHeaderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Configure application behavior'**
  String get settingsHeaderSubtitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageDesc.
  ///
  /// In en, this message translates to:
  /// **'Choose the interface display language.'**
  String get settingsLanguageDesc;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsPersistWindowSize.
  ///
  /// In en, this message translates to:
  /// **'Persist Window Size on Exit'**
  String get settingsPersistWindowSize;

  /// No description provided for @settingsPersistWindowSizeDesc.
  ///
  /// In en, this message translates to:
  /// **'Restore the application window to its last used size upon startup.'**
  String get settingsPersistWindowSizeDesc;

  /// No description provided for @settingsAutoCheckUpdates.
  ///
  /// In en, this message translates to:
  /// **'Auto-Check for Updates'**
  String get settingsAutoCheckUpdates;

  /// No description provided for @settingsAutoCheckUpdatesDesc.
  ///
  /// In en, this message translates to:
  /// **'Fetch remote app data in the background upon startup.'**
  String get settingsAutoCheckUpdatesDesc;

  /// No description provided for @settingsOfflineMode.
  ///
  /// In en, this message translates to:
  /// **'Offline Mode'**
  String get settingsOfflineMode;

  /// No description provided for @settingsOfflineModeDesc.
  ///
  /// In en, this message translates to:
  /// **'Skip background Flathub syncs and network metadata fetches. Installed apps remain fully manageable.'**
  String get settingsOfflineModeDesc;

  /// No description provided for @settingsDoubleClickAction.
  ///
  /// In en, this message translates to:
  /// **'Perform Main Action on Double-Click'**
  String get settingsDoubleClickAction;

  /// No description provided for @settingsDoubleClickActionDesc.
  ///
  /// In en, this message translates to:
  /// **'Run installed apps or install remote apps when double-clicking an item.'**
  String get settingsDoubleClickActionDesc;

  /// No description provided for @settingsAnimateScroll.
  ///
  /// In en, this message translates to:
  /// **'Animate Scroll to Selected App'**
  String get settingsAnimateScroll;

  /// No description provided for @settingsAnimateScrollDesc.
  ///
  /// In en, this message translates to:
  /// **'Smoothly animate instead of jumping immediately when clicking the selected app name in the header.'**
  String get settingsAnimateScrollDesc;

  /// No description provided for @settingsDefaultInstallScope.
  ///
  /// In en, this message translates to:
  /// **'Default Installation Scope'**
  String get settingsDefaultInstallScope;

  /// No description provided for @settingsDefaultInstallScopeDesc.
  ///
  /// In en, this message translates to:
  /// **'Select the default scope when installing new applications.'**
  String get settingsDefaultInstallScopeDesc;

  /// No description provided for @settingsScopeAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask every time'**
  String get settingsScopeAsk;

  /// No description provided for @settingsScopeUser.
  ///
  /// In en, this message translates to:
  /// **'Current User'**
  String get settingsScopeUser;

  /// No description provided for @settingsScopeSystem.
  ///
  /// In en, this message translates to:
  /// **'System-wide'**
  String get settingsScopeSystem;

  /// No description provided for @settingsDefaultInstalledView.
  ///
  /// In en, this message translates to:
  /// **'Default Installed Apps View'**
  String get settingsDefaultInstalledView;

  /// No description provided for @settingsDefaultInstalledViewDesc.
  ///
  /// In en, this message translates to:
  /// **'Select how installed applications are displayed by default.'**
  String get settingsDefaultInstalledViewDesc;

  /// No description provided for @settingsDefaultRemoteView.
  ///
  /// In en, this message translates to:
  /// **'Default Remote Apps View'**
  String get settingsDefaultRemoteView;

  /// No description provided for @settingsDefaultRemoteViewDesc.
  ///
  /// In en, this message translates to:
  /// **'Select how available remote applications are displayed by default.'**
  String get settingsDefaultRemoteViewDesc;

  /// No description provided for @settingsViewRememberLast.
  ///
  /// In en, this message translates to:
  /// **'Remember Last Used'**
  String get settingsViewRememberLast;

  /// No description provided for @settingsSectionAiSearch.
  ///
  /// In en, this message translates to:
  /// **'AI / Web Research'**
  String get settingsSectionAiSearch;

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsSectionAppearance;

  /// No description provided for @settingsSectionScrollbar.
  ///
  /// In en, this message translates to:
  /// **'Scrollbar'**
  String get settingsSectionScrollbar;

  /// No description provided for @settingsSectionIconView.
  ///
  /// In en, this message translates to:
  /// **'Icon View'**
  String get settingsSectionIconView;

  /// No description provided for @settingsSectionGridView.
  ///
  /// In en, this message translates to:
  /// **'Grid View'**
  String get settingsSectionGridView;

  /// No description provided for @settingsSectionListView.
  ///
  /// In en, this message translates to:
  /// **'List View'**
  String get settingsSectionListView;

  /// No description provided for @settingsSectionRepositories.
  ///
  /// In en, this message translates to:
  /// **'Repositories & Backup'**
  String get settingsSectionRepositories;

  /// No description provided for @updatesChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates...'**
  String get updatesChecking;

  /// No description provided for @updatesNoneAvailable.
  ///
  /// In en, this message translates to:
  /// **'No updates available'**
  String get updatesNoneAvailable;

  /// No description provided for @updatesCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check Again'**
  String get updatesCheckAgain;

  /// No description provided for @updatesProcessSelected.
  ///
  /// In en, this message translates to:
  /// **'Process Selected'**
  String get updatesProcessSelected;

  /// No description provided for @updatesProcessAll.
  ///
  /// In en, this message translates to:
  /// **'Process All Shown'**
  String get updatesProcessAll;

  /// No description provided for @updatesNoneSelected.
  ///
  /// In en, this message translates to:
  /// **'No Update Selected'**
  String get updatesNoneSelected;

  /// No description provided for @updatesUnableToCheck.
  ///
  /// In en, this message translates to:
  /// **'Unable to check for updates'**
  String get updatesUnableToCheck;

  /// No description provided for @processesCancelQueued.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get processesCancelQueued;

  /// No description provided for @processesOutputTitle.
  ///
  /// In en, this message translates to:
  /// **'Task Output'**
  String get processesOutputTitle;

  /// No description provided for @processesNoOutput.
  ///
  /// In en, this message translates to:
  /// **'No output captured yet.'**
  String get processesNoOutput;

  /// No description provided for @logsCopyAll.
  ///
  /// In en, this message translates to:
  /// **'Copy Logs'**
  String get logsCopyAll;

  /// No description provided for @remoteUnableToLoad.
  ///
  /// In en, this message translates to:
  /// **'Unable to load Flathub catalog'**
  String get remoteUnableToLoad;

  /// No description provided for @actionNoAppSelected.
  ///
  /// In en, this message translates to:
  /// **'No App Selected'**
  String get actionNoAppSelected;

  /// No description provided for @actionSelectAppPrompt.
  ///
  /// In en, this message translates to:
  /// **'Select an app from the list'**
  String get actionSelectAppPrompt;

  /// No description provided for @actionNoTaskSelected.
  ///
  /// In en, this message translates to:
  /// **'No Task Selected'**
  String get actionNoTaskSelected;

  /// No description provided for @actionSelectTaskPrompt.
  ///
  /// In en, this message translates to:
  /// **'Select a task from the list'**
  String get actionSelectTaskPrompt;

  /// No description provided for @processesShowLog.
  ///
  /// In en, this message translates to:
  /// **'Show Log'**
  String get processesShowLog;

  /// No description provided for @processesRemoveEntry.
  ///
  /// In en, this message translates to:
  /// **'Remove Entry'**
  String get processesRemoveEntry;

  /// No description provided for @processesEmptySession.
  ///
  /// In en, this message translates to:
  /// **'No background tasks have run in this session.'**
  String get processesEmptySession;

  /// No description provided for @processesCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get processesCompleted;

  /// No description provided for @processesRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get processesRunning;

  /// No description provided for @processesQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get processesQueued;

  /// No description provided for @detailsTechnicalTitle.
  ///
  /// In en, this message translates to:
  /// **'Technical Details'**
  String get detailsTechnicalTitle;

  /// No description provided for @detailsKeywordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Keywords'**
  String get detailsKeywordsTitle;

  /// No description provided for @detailsPermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sandbox Permissions'**
  String get detailsPermissionsTitle;

  /// No description provided for @detailsDescriptionTitle.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get detailsDescriptionTitle;

  /// No description provided for @detailsAppId.
  ///
  /// In en, this message translates to:
  /// **'App ID'**
  String get detailsAppId;

  /// No description provided for @detailsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get detailsVersion;

  /// No description provided for @detailsBranch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get detailsBranch;

  /// No description provided for @detailsArchitecture.
  ///
  /// In en, this message translates to:
  /// **'Architecture'**
  String get detailsArchitecture;

  /// No description provided for @detailsRuntime.
  ///
  /// In en, this message translates to:
  /// **'Runtime'**
  String get detailsRuntime;

  /// No description provided for @detailsOrigin.
  ///
  /// In en, this message translates to:
  /// **'Origin'**
  String get detailsOrigin;

  /// No description provided for @detailsInstallation.
  ///
  /// In en, this message translates to:
  /// **'Installation'**
  String get detailsInstallation;

  /// No description provided for @detailsSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get detailsSize;

  /// No description provided for @detailsDownloadSize.
  ///
  /// In en, this message translates to:
  /// **'Download Size'**
  String get detailsDownloadSize;

  /// No description provided for @detailsReleaseDate.
  ///
  /// In en, this message translates to:
  /// **'Release Date'**
  String get detailsReleaseDate;

  /// No description provided for @detailsInstalledDate.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get detailsInstalledDate;

  /// No description provided for @detailsDeveloper.
  ///
  /// In en, this message translates to:
  /// **'Developer'**
  String get detailsDeveloper;

  /// No description provided for @detailsLicense.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get detailsLicense;

  /// No description provided for @detailsNoScreenshots.
  ///
  /// In en, this message translates to:
  /// **'No screenshots available.'**
  String get detailsNoScreenshots;

  /// No description provided for @remoteManageTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage Flatpak Remotes'**
  String get remoteManageTitle;

  /// No description provided for @remoteAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Remote'**
  String get remoteAddTitle;

  /// No description provided for @remotePrefillBeta.
  ///
  /// In en, this message translates to:
  /// **'Prefill Flathub Beta'**
  String get remotePrefillBeta;

  /// No description provided for @remoteScopeUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get remoteScopeUser;

  /// No description provided for @remoteScopeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get remoteScopeSystem;

  /// No description provided for @remoteAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get remoteAddButton;

  /// No description provided for @remoteRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove Remote'**
  String get remoteRemoveTitle;

  /// No description provided for @remoteRemoveButton.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remoteRemoveButton;

  /// No description provided for @jsonSaveFile.
  ///
  /// In en, this message translates to:
  /// **'Save File'**
  String get jsonSaveFile;

  /// No description provided for @jsonCopyJson.
  ///
  /// In en, this message translates to:
  /// **'Copy JSON'**
  String get jsonCopyJson;

  /// No description provided for @jsonLoadFile.
  ///
  /// In en, this message translates to:
  /// **'Load File'**
  String get jsonLoadFile;

  /// No description provided for @jsonImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get jsonImport;

  /// No description provided for @themeSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get themeSave;

  /// No description provided for @themeUseTheme.
  ///
  /// In en, this message translates to:
  /// **'Use Theme'**
  String get themeUseTheme;

  /// No description provided for @themeUseStyle.
  ///
  /// In en, this message translates to:
  /// **'Use Style'**
  String get themeUseStyle;

  /// No description provided for @themeSaveAndUse.
  ///
  /// In en, this message translates to:
  /// **'Save & Use'**
  String get themeSaveAndUse;

  /// No description provided for @dialogAppDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'App Details'**
  String get dialogAppDetailsTitle;

  /// No description provided for @dialogInstalledAppDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Installed App Details'**
  String get dialogInstalledAppDetailsTitle;

  /// No description provided for @dialogManageColorThemesTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage Interface Color Themes'**
  String get dialogManageColorThemesTitle;

  /// No description provided for @dialogManageStyleThemesTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage Interface Style Themes'**
  String get dialogManageStyleThemesTitle;

  /// No description provided for @tabDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get tabDetails;

  /// No description provided for @tabPermissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get tabPermissions;

  /// No description provided for @tabStatistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get tabStatistics;

  /// No description provided for @tabScreenshots.
  ///
  /// In en, this message translates to:
  /// **'Screenshots'**
  String get tabScreenshots;

  /// No description provided for @tabOnlineData.
  ///
  /// In en, this message translates to:
  /// **'Online Data'**
  String get tabOnlineData;

  /// No description provided for @tabBasePalette.
  ///
  /// In en, this message translates to:
  /// **'Base Palette & Text'**
  String get tabBasePalette;

  /// No description provided for @tabRegionOverrides.
  ///
  /// In en, this message translates to:
  /// **'Region Overrides'**
  String get tabRegionOverrides;

  /// No description provided for @tabGlobalFrame.
  ///
  /// In en, this message translates to:
  /// **'Global & Frame'**
  String get tabGlobalFrame;

  /// No description provided for @tabControlsPopups.
  ///
  /// In en, this message translates to:
  /// **'Controls & Popups'**
  String get tabControlsPopups;

  /// No description provided for @tabRegionSurface.
  ///
  /// In en, this message translates to:
  /// **'Region Surface & Border'**
  String get tabRegionSurface;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About FlatBag'**
  String get aboutTitle;

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'A graphical interface for managing Flatpak applications on Linux.'**
  String get aboutDescription;

  /// No description provided for @aboutDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Disclaimer: The author takes no responsibility for any harm, data loss, or failures. Use at your own risk.'**
  String get aboutDisclaimer;

  /// No description provided for @aboutLicense.
  ///
  /// In en, this message translates to:
  /// **'License: MIT'**
  String get aboutLicense;

  /// No description provided for @permResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Permissions to Defaults'**
  String get permResetTitle;

  /// No description provided for @permResetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get permResetConfirm;

  /// No description provided for @permUnableToLoad.
  ///
  /// In en, this message translates to:
  /// **'Unable to load sandbox permissions'**
  String get permUnableToLoad;

  /// No description provided for @permResetDefaults.
  ///
  /// In en, this message translates to:
  /// **'Reset to Defaults'**
  String get permResetDefaults;

  /// No description provided for @permDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get permDiscard;

  /// No description provided for @permApplyAnyway.
  ///
  /// In en, this message translates to:
  /// **'Apply Anyway'**
  String get permApplyAnyway;

  /// No description provided for @permSectionShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get permSectionShare;

  /// No description provided for @permSectionSockets.
  ///
  /// In en, this message translates to:
  /// **'Sockets'**
  String get permSectionSockets;

  /// No description provided for @permSectionDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get permSectionDevices;

  /// No description provided for @permSectionFsSystem.
  ///
  /// In en, this message translates to:
  /// **'Filesystem - System & Home'**
  String get permSectionFsSystem;

  /// No description provided for @permSectionFsXdg.
  ///
  /// In en, this message translates to:
  /// **'Filesystem - User Folders (XDG)'**
  String get permSectionFsXdg;

  /// No description provided for @permSectionFsCustom.
  ///
  /// In en, this message translates to:
  /// **'Filesystem - Custom Paths'**
  String get permSectionFsCustom;

  /// No description provided for @permSectionEnv.
  ///
  /// In en, this message translates to:
  /// **'Environment Variables'**
  String get permSectionEnv;

  /// No description provided for @permSet.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get permSet;

  /// No description provided for @statsLocalTitle.
  ///
  /// In en, this message translates to:
  /// **'FlatBag Launch History'**
  String get statsLocalTitle;

  /// No description provided for @statsClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear History'**
  String get statsClearHistory;

  /// No description provided for @statsLastLaunched.
  ///
  /// In en, this message translates to:
  /// **'Last Launched'**
  String get statsLastLaunched;

  /// No description provided for @statsLaunches30d.
  ///
  /// In en, this message translates to:
  /// **'Launches (30 Days)'**
  String get statsLaunches30d;

  /// No description provided for @statsTrackedTime.
  ///
  /// In en, this message translates to:
  /// **'Tracked Time'**
  String get statsTrackedTime;

  /// No description provided for @statsRecentLaunches.
  ///
  /// In en, this message translates to:
  /// **'Recent FlatBag Launches'**
  String get statsRecentLaunches;

  /// No description provided for @statsSystemTitle.
  ///
  /// In en, this message translates to:
  /// **'System Launch History (systemd journal)'**
  String get statsSystemTitle;

  /// No description provided for @statsLast7d.
  ///
  /// In en, this message translates to:
  /// **'Last 7 Days'**
  String get statsLast7d;

  /// No description provided for @statsLast30d.
  ///
  /// In en, this message translates to:
  /// **'Last 30 Days'**
  String get statsLast30d;

  /// No description provided for @statsLast90d.
  ///
  /// In en, this message translates to:
  /// **'Last 90 Days'**
  String get statsLast90d;

  /// No description provided for @statsLastSystemRun.
  ///
  /// In en, this message translates to:
  /// **'Last System Run'**
  String get statsLastSystemRun;

  /// No description provided for @statsTotalWallTime.
  ///
  /// In en, this message translates to:
  /// **'Total Wall-Clock Time'**
  String get statsTotalWallTime;

  /// No description provided for @statsRecentSystemSessions.
  ///
  /// In en, this message translates to:
  /// **'Recent System Journal Sessions'**
  String get statsRecentSystemSessions;

  /// No description provided for @statsRemoteLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading Flathub statistics...'**
  String get statsRemoteLoading;

  /// No description provided for @statsRemoteError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load Flathub statistics'**
  String get statsRemoteError;

  /// No description provided for @statsRemoteEmpty.
  ///
  /// In en, this message translates to:
  /// **'No Flathub statistics available for this application yet.'**
  String get statsRemoteEmpty;

  /// No description provided for @statsRemoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Flathub Download Statistics'**
  String get statsRemoteTitle;

  /// No description provided for @statsTotalInstalls.
  ///
  /// In en, this message translates to:
  /// **'Total Installs'**
  String get statsTotalInstalls;

  /// No description provided for @safetyTitle.
  ///
  /// In en, this message translates to:
  /// **'Safety & Development'**
  String get safetyTitle;

  /// No description provided for @safetyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Safety details not available.'**
  String get safetyUnavailable;

  /// No description provided for @safetyVerifiedTitle.
  ///
  /// In en, this message translates to:
  /// **'Software developer is verified'**
  String get safetyVerifiedTitle;

  /// No description provided for @safetyVerifiedDesc.
  ///
  /// In en, this message translates to:
  /// **'The software developer has verified their identity, which makes the app more likely to be safe.'**
  String get safetyVerifiedDesc;

  /// No description provided for @safetyCommunityTitle.
  ///
  /// In en, this message translates to:
  /// **'Community Built'**
  String get safetyCommunityTitle;

  /// No description provided for @safetyCommunityDesc.
  ///
  /// In en, this message translates to:
  /// **'This app is packaged and maintained by the Flathub community.'**
  String get safetyCommunityDesc;

  /// No description provided for @safetyOpenSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Open Source'**
  String get safetyOpenSourceTitle;

  /// No description provided for @safetyOpenSourceDesc.
  ///
  /// In en, this message translates to:
  /// **'The source code is public and can be independently audited.'**
  String get safetyOpenSourceDesc;

  /// No description provided for @safetyProprietaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Proprietary code'**
  String get safetyProprietaryTitle;

  /// No description provided for @safetyProprietaryDesc.
  ///
  /// In en, this message translates to:
  /// **'The source code is not public, so it cannot be independently audited and might be unsafe.'**
  String get safetyProprietaryDesc;

  /// No description provided for @safetyNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Network access'**
  String get safetyNetworkTitle;

  /// No description provided for @safetyNetworkDesc.
  ///
  /// In en, this message translates to:
  /// **'Has network access'**
  String get safetyNetworkDesc;

  /// No description provided for @safetyNoNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'No network access'**
  String get safetyNoNetworkTitle;

  /// No description provided for @safetyNoNetworkDesc.
  ///
  /// In en, this message translates to:
  /// **'This app runs entirely offline.'**
  String get safetyNoNetworkDesc;

  /// No description provided for @safetyAudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Microphone access and audio playback'**
  String get safetyAudioTitle;

  /// No description provided for @safetyAudioDesc.
  ///
  /// In en, this message translates to:
  /// **'Can listen using microphones and play audio without asking permission'**
  String get safetyAudioDesc;

  /// No description provided for @safetyDevicesTitle.
  ///
  /// In en, this message translates to:
  /// **'User device access'**
  String get safetyDevicesTitle;

  /// No description provided for @safetyDevicesDesc.
  ///
  /// In en, this message translates to:
  /// **'Can access webcams or gaming controllers'**
  String get safetyDevicesDesc;

  /// No description provided for @safetyNoDevicesTitle.
  ///
  /// In en, this message translates to:
  /// **'No user device access'**
  String get safetyNoDevicesTitle;

  /// No description provided for @safetyNoDevicesDesc.
  ///
  /// In en, this message translates to:
  /// **'The app cannot access any user devices such as webcams or gaming controllers'**
  String get safetyNoDevicesDesc;

  /// No description provided for @safetyX11Title.
  ///
  /// In en, this message translates to:
  /// **'Legacy Windowing (X11)'**
  String get safetyX11Title;

  /// No description provided for @safetyX11Desc.
  ///
  /// In en, this message translates to:
  /// **'This app uses a legacy windowing system which cannot isolate it from reading other active windows.'**
  String get safetyX11Desc;

  /// No description provided for @safetyWaylandTitle.
  ///
  /// In en, this message translates to:
  /// **'Modern Windowing (Wayland)'**
  String get safetyWaylandTitle;

  /// No description provided for @safetyWaylandDesc.
  ///
  /// In en, this message translates to:
  /// **'This app uses modern display protocols with strong visual isolation.'**
  String get safetyWaylandDesc;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ar',
    'de',
    'en',
    'es',
    'fr',
    'he',
    'it',
    'ja',
    'pt',
    'ru',
    'uk',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'he':
      return AppLocalizationsHe();
    case 'it':
      return AppLocalizationsIt();
    case 'ja':
      return AppLocalizationsJa();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
    case 'uk':
      return AppLocalizationsUk();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
