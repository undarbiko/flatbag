// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'FlatBag';

  @override
  String get navInstalled => '已安装';

  @override
  String get navRemote => '应用商店';

  @override
  String get navUpdates => '更新';

  @override
  String get navProcesses => '进程';

  @override
  String get navSettings => '设置';

  @override
  String get navLogs => '日志';

  @override
  String get btnRetry => '重试';

  @override
  String get btnGoOnline => '联机';

  @override
  String get btnCancel => '取消';

  @override
  String get btnClose => '关闭';

  @override
  String get btnApply => '应用';

  @override
  String get btnRestoreDefaults => '恢复默认';

  @override
  String get btnAbout => '关于';

  @override
  String get btnCopy => '复制';

  @override
  String get btnExecute => '运行';

  @override
  String get btnDetails => '详情';

  @override
  String get btnUninstall => '卸载';

  @override
  String get btnInstall => '安装';

  @override
  String get btnDelete => '删除';

  @override
  String get btnRefresh => '刷新';

  @override
  String get btnClear => '清除';

  @override
  String get btnDismiss => '忽略';

  @override
  String get statusReady => '就绪';

  @override
  String get statusOfflineMode => '离线模式';

  @override
  String get statusOfflineRetry => '离线 — 重试';

  @override
  String get offlineBannerPrefix => '离线：正在显示缓存的 Flathub 目录。';

  @override
  String get offlineWarningTitle => '当前似乎处于离线状态';

  @override
  String get offlineProceedAnyway => '仍然继续';

  @override
  String get offlineInstallAnyway => '仍然安装';

  @override
  String get toolbarSearch => '搜索';

  @override
  String get toolbarSearchFlathub => '搜索 Flathub';

  @override
  String get toolbarFindApp => '查找应用...';

  @override
  String get toolbarFindUpdate => '查找更新...';

  @override
  String get toolbarCategory => '分类';

  @override
  String get toolbarSortBy => '排序方式';

  @override
  String get toolbarViewList => '列表';

  @override
  String get toolbarViewGrid => '网格卡片';

  @override
  String get toolbarViewIcons => '图标';

  @override
  String get toolbarCategoryAll => '全部';

  @override
  String get toolbarSortAlphabet => '名称';

  @override
  String get toolbarSortDate => '日期';

  @override
  String get toolbarSortSize => '大小';

  @override
  String get toolbarSortCategory => '分类';

  @override
  String get settingsTitle => '应用设置';

  @override
  String get settingsHeaderTitle => '设置';

  @override
  String get settingsHeaderSubtitle => '配置应用行为';

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsLanguageDesc => '选择界面显示语言。';

  @override
  String get settingsLanguageSystem => '系统默认';

  @override
  String get settingsPersistWindowSize => '退出时保存窗口大小';

  @override
  String get settingsPersistWindowSizeDesc => '启动时恢复上次使用的窗口大小。';

  @override
  String get settingsAutoCheckUpdates => '自动检查更新';

  @override
  String get settingsAutoCheckUpdatesDesc => '启动时在后台获取远程应用数据。';

  @override
  String get settingsOfflineMode => '离线模式';

  @override
  String get settingsOfflineModeDesc => '跳过 Flathub 后台同步和网络元数据获取。已安装应用仍可正常管理。';

  @override
  String get settingsDoubleClickAction => '双击执行主操作';

  @override
  String get settingsDoubleClickActionDesc => '双击项目时运行已安装应用或安装远程应用。';

  @override
  String get settingsAnimateScroll => '平滑滚动到选中应用';

  @override
  String get settingsAnimateScrollDesc => '点击标题栏中应用名称时使用平滑动画滚动。';

  @override
  String get settingsDefaultInstallScope => '默认安装范围';

  @override
  String get settingsDefaultInstallScopeDesc => '选择安装新应用时的默认范围。';

  @override
  String get settingsScopeAsk => '每次询问';

  @override
  String get settingsScopeUser => '当前用户';

  @override
  String get settingsScopeSystem => '系统范围';

  @override
  String get settingsDefaultInstalledView => '已安装应用默认视图';

  @override
  String get settingsDefaultInstalledViewDesc => '选择已安装应用的默认显示方式。';

  @override
  String get settingsDefaultRemoteView => '远程应用默认视图';

  @override
  String get settingsDefaultRemoteViewDesc => '选择远程应用的默认显示方式。';

  @override
  String get settingsViewRememberLast => '记住上次选择';

  @override
  String get settingsSectionAiSearch => 'AI / 网页搜索';

  @override
  String get settingsSectionAppearance => '外观';

  @override
  String get settingsSectionScrollbar => '滚动条';

  @override
  String get settingsSectionIconView => '图标视图';

  @override
  String get settingsSectionGridView => '网格视图';

  @override
  String get settingsSectionListView => '列表视图';

  @override
  String get settingsSectionRepositories => '软件源与备份';

  @override
  String get updatesChecking => '正在检查更新...';

  @override
  String get updatesNoneAvailable => '暂无可用更新';

  @override
  String get updatesCheckAgain => '重新检查';

  @override
  String get updatesProcessSelected => '处理所选';

  @override
  String get updatesProcessAll => '全部处理';

  @override
  String get updatesNoneSelected => '未选择更新';

  @override
  String get updatesUnableToCheck => '无法检查更新';

  @override
  String get processesCancelQueued => '取消';

  @override
  String get processesOutputTitle => '任务输出';

  @override
  String get processesNoOutput => '暂无捕获的输出。';

  @override
  String get logsCopyAll => '复制日志';

  @override
  String get remoteUnableToLoad => '无法加载 Flathub 目录';

  @override
  String get actionNoAppSelected => '未选择应用';

  @override
  String get actionSelectAppPrompt => '请从列表中选择一个应用';

  @override
  String get actionNoTaskSelected => '未选择任务';

  @override
  String get actionSelectTaskPrompt => '请从列表中选择一个任务';

  @override
  String get processesShowLog => '显示日志';

  @override
  String get processesRemoveEntry => '移除条目';

  @override
  String get processesEmptySession => '本次会话未运行任何后台任务。';

  @override
  String get processesCompleted => '已完成';

  @override
  String get processesRunning => '运行中';

  @override
  String get processesQueued => '排队中';

  @override
  String get detailsTechnicalTitle => '技术详情';

  @override
  String get detailsKeywordsTitle => '关键词';

  @override
  String get detailsPermissionsTitle => '沙箱权限';

  @override
  String get detailsDescriptionTitle => '描述';

  @override
  String get detailsAppId => '应用 ID';

  @override
  String get detailsVersion => '版本';

  @override
  String get detailsBranch => '分支';

  @override
  String get detailsArchitecture => '架构';

  @override
  String get detailsRuntime => '运行时';

  @override
  String get detailsOrigin => '来源';

  @override
  String get detailsInstallation => '安装范围';

  @override
  String get detailsSize => '大小';

  @override
  String get detailsDownloadSize => '下载大小';

  @override
  String get detailsReleaseDate => '发布日期';

  @override
  String get detailsInstalledDate => '安装日期';

  @override
  String get detailsDeveloper => '开发者';

  @override
  String get detailsLicense => '许可证';

  @override
  String get detailsNoScreenshots => '暂无截图。';

  @override
  String get remoteManageTitle => '管理 Flatpak 远程仓库';

  @override
  String get remoteAddTitle => '添加远程仓库';

  @override
  String get remotePrefillBeta => '填入 Flathub Beta';

  @override
  String get remoteScopeUser => '用户';

  @override
  String get remoteScopeSystem => '系统';

  @override
  String get remoteAddButton => '添加';

  @override
  String get remoteRemoveTitle => '移除远程仓库';

  @override
  String get remoteRemoveButton => '移除';

  @override
  String get jsonSaveFile => '保存文件';

  @override
  String get jsonCopyJson => '复制 JSON';

  @override
  String get jsonLoadFile => '加载文件';

  @override
  String get jsonImport => '导入';

  @override
  String get themeSave => '保存';

  @override
  String get themeUseTheme => '使用主题';

  @override
  String get themeUseStyle => '使用样式';

  @override
  String get themeSaveAndUse => '保存并使用';

  @override
  String get dialogAppDetailsTitle => '应用详情';

  @override
  String get dialogInstalledAppDetailsTitle => '已安装应用详情';

  @override
  String get dialogManageColorThemesTitle => '管理界面配色主题';

  @override
  String get dialogManageStyleThemesTitle => '管理界面样式主题';

  @override
  String get tabDetails => '详情';

  @override
  String get tabPermissions => '权限';

  @override
  String get tabStatistics => '统计';

  @override
  String get tabScreenshots => '截图';

  @override
  String get tabOnlineData => '在线数据';

  @override
  String get tabBasePalette => '基础配色与文字';

  @override
  String get tabRegionOverrides => '区域覆盖';

  @override
  String get tabGlobalFrame => '全局与边框';

  @override
  String get tabControlsPopups => '控件与弹窗';

  @override
  String get tabRegionSurface => '区域表面与边框';

  @override
  String get aboutTitle => '关于 FlatBag';

  @override
  String get aboutDescription => '用于管理 Linux 上 Flatpak 应用的图形界面。';

  @override
  String get aboutDisclaimer => '免责声明：作者对任何损害、数据丢失或故障不承担责任。请自行承担使用风险。';

  @override
  String get aboutLicense => '许可证：MIT';

  @override
  String get permResetTitle => '重置权限为默认值';

  @override
  String get permResetConfirm => '重置';

  @override
  String get permUnableToLoad => '无法加载沙箱权限';

  @override
  String get permResetDefaults => '恢复默认';

  @override
  String get permDiscard => '放弃';

  @override
  String get permApplyAnyway => '仍然应用';

  @override
  String get permSectionShare => '共享';

  @override
  String get permSectionSockets => '套接字';

  @override
  String get permSectionDevices => '设备';

  @override
  String get permSectionFsSystem => '文件系统 - 系统与主目录';

  @override
  String get permSectionFsXdg => '文件系统 - 用户目录 (XDG)';

  @override
  String get permSectionFsCustom => '文件系统 - 自定义路径';

  @override
  String get permSectionEnv => '环境变量';

  @override
  String get permSet => '设置';

  @override
  String get statsLocalTitle => 'FlatBag 启动历史';

  @override
  String get statsClearHistory => '清除历史';

  @override
  String get statsLastLaunched => '上次启动';

  @override
  String get statsLaunches30d => '启动次数（30天）';

  @override
  String get statsTrackedTime => '记录时长';

  @override
  String get statsRecentLaunches => '近期启动记录';

  @override
  String get statsSystemTitle => '系统历史（systemd journal）';

  @override
  String get statsLast7d => '最近 7 天';

  @override
  String get statsLast30d => '最近 30 天';

  @override
  String get statsLast90d => '最近 90 天';

  @override
  String get statsLastSystemRun => '上次系统运行';

  @override
  String get statsTotalWallTime => '总时长';

  @override
  String get statsRecentSystemSessions => '近期日志会话';

  @override
  String get statsRemoteLoading => '正在加载 Flathub 统计...';

  @override
  String get statsRemoteError => '无法加载 Flathub 统计';

  @override
  String get statsRemoteEmpty => '此应用暂无 Flathub 统计数据。';

  @override
  String get statsRemoteTitle => 'Flathub 下载统计';

  @override
  String get statsTotalInstalls => '总安装量';

  @override
  String get safetyTitle => '安全性与开发';

  @override
  String get safetyUnavailable => '安全信息不可用。';

  @override
  String get safetyVerifiedTitle => '开发者已验证';

  @override
  String get safetyVerifiedDesc => '开发者已验证身份，应用更值得信赖。';

  @override
  String get safetyCommunityTitle => '社区构建';

  @override
  String get safetyCommunityDesc => '由 Flathub 社区打包和维护。';

  @override
  String get safetyOpenSourceTitle => '开源';

  @override
  String get safetyOpenSourceDesc => '源代码公开，可独立审计。';

  @override
  String get safetyProprietaryTitle => '闭源专有';

  @override
  String get safetyProprietaryDesc => '源代码未公开，无法独立审计。';

  @override
  String get safetyNetworkTitle => '网络访问';

  @override
  String get safetyNetworkDesc => '具有网络访问权限';

  @override
  String get safetyNoNetworkTitle => '无网络访问';

  @override
  String get safetyNoNetworkDesc => '完全离线运行。';

  @override
  String get safetyAudioTitle => '麦克风与音频播放';

  @override
  String get safetyAudioDesc => '可未经询问使用麦克风和播放音频';

  @override
  String get safetyDevicesTitle => '设备访问';

  @override
  String get safetyDevicesDesc => '可访问摄像头或游戏手柄';

  @override
  String get safetyNoDevicesTitle => '无设备访问';

  @override
  String get safetyNoDevicesDesc => '无法访问摄像头或游戏手柄';

  @override
  String get safetyX11Title => '旧式窗口系统 (X11)';

  @override
  String get safetyX11Desc => 'X11 无法完全隔离应用以防读取其他窗口。';

  @override
  String get safetyWaylandTitle => '现代窗口系统 (Wayland)';

  @override
  String get safetyWaylandDesc => '使用具有强视觉隔离的现代显示协议。';
}
